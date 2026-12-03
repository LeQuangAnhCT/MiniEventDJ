use std::{fs::File, io::{BufWriter, Write}, path::Path};
use mp3lame_encoder::{Bitrate, Builder, FlushGap, InterleavedPcm, MonoPcm, Quality};
use symphonia::core::{audio::SampleBuffer, codecs::{DecoderOptions, CODEC_TYPE_AAC}, errors::Error, formats::FormatOptions, io::MediaSourceStream, meta::MetadataOptions, probe::Hint};

// Decode incrementally so long mixes do not need to be loaded into RAM.
pub fn convert_aac_segment(source: &Path, output: &Path, start: f64, end: f64) -> Result<(), String> {
    let file = File::open(source).map_err(|e| e.to_string())?;
    let mut hint = Hint::new(); hint.with_extension("m4a");
    let stream = MediaSourceStream::new(Box::new(file), Default::default());
    let mut format = symphonia::default::get_probe().format(&hint, stream, &FormatOptions::default(), &MetadataOptions::default()).map_err(|e| format!("Không đọc được file AAC/MP4: {e}"))?.format;
    let track = format.default_track().ok_or("Không tìm thấy luồng âm thanh")?;
    if track.codec_params.codec != CODEC_TYPE_AAC { return Err("File không phải MP3 hay AAC được hỗ trợ".into()); }
    let id = track.id;
    let mut decoder = symphonia::default::get_codecs().make(&track.codec_params, &DecoderOptions::default()).map_err(|e| e.to_string())?;
    let mut encoder = None;
    let mut file = BufWriter::new(File::create(output).map_err(|e| e.to_string())?);
    let mut encoded = Vec::<u8>::new();
    let mut frames_seen = 0_u64;
    let mut frames_written = 0_u64;
    loop {
        let packet = match format.next_packet() {
            Ok(p) => p,
            Err(Error::IoError(e)) if e.kind() == std::io::ErrorKind::UnexpectedEof => break,
            Err(e) => return Err(format!("Không đọc được dữ liệu âm thanh: {e}")),
        };
        if packet.track_id() != id { continue; }
        let decoded = match decoder.decode(&packet) {
            Ok(d) => d,
            Err(Error::DecodeError(_)) => continue,
            Err(e) => return Err(format!("Không giải mã được AAC: {e}")),
        };
        let spec = *decoded.spec(); let channels = spec.channels.count(); let rate = spec.rate;
        if !(channels == 1 || channels == 2) || rate == 0 { return Err("Chỉ hỗ trợ âm thanh mono hoặc stereo".into()); }
        if encoder.is_none() {
            encoder = Some(Builder::new().ok_or("Không khởi tạo được bộ mã hóa MP3")?
                .with_num_channels(channels as u8).map_err(|e| format!("{e:?}"))?
                .with_sample_rate(rate).map_err(|e| format!("{e:?}"))?
                .with_brate(Bitrate::Kbps192).map_err(|e| format!("{e:?}"))?
                .with_quality(Quality::NearBest).map_err(|e| format!("{e:?}"))?
                .with_to_write_vbr_tag(false).map_err(|e| format!("{e:?}"))?
                .build().map_err(|e| format!("Không khởi tạo được MP3: {e:?}"))?);
        }
        let mut samples = SampleBuffer::<f32>::new(decoded.capacity() as u64, spec);
        samples.copy_interleaved_ref(decoded);
        let count = samples.samples().len() / channels;
        let start_frame = (start * rate as f64).round() as u64;
        let end_frame = (end * rate as f64).round() as u64;
        let left = start_frame.saturating_sub(frames_seen).min(count as u64) as usize;
        let right = end_frame.saturating_sub(frames_seen).min(count as u64) as usize;
        if right > left {
            let slice = &samples.samples()[left * channels..right * channels];
            encoded.clear(); encoded.reserve(mp3lame_encoder::max_required_buffer_size(right - left));
            let enc = encoder.as_mut().unwrap();
            if channels == 1 { enc.encode_to_vec(MonoPcm(slice), &mut encoded) } else { enc.encode_to_vec(InterleavedPcm(slice), &mut encoded) }.map_err(|e| format!("Không mã hóa được MP3: {e:?}"))?;
            file.write_all(&encoded).map_err(|e| e.to_string())?;
            frames_written += (right - left) as u64;
        }
        frames_seen += count as u64;
        if frames_seen >= end_frame { break; }
    }
    if frames_written == 0 { return Err("Không có âm thanh trong khoảng cắt".into()); }
    encoded.clear(); encoded.reserve(7200);
    encoder.as_mut().unwrap().flush_to_vec::<FlushGap>(&mut encoded).map_err(|e| format!("Không hoàn tất MP3: {e:?}"))?;
    file.write_all(&encoded).map_err(|e| e.to_string())?;
    file.flush().map_err(|e| e.to_string())?;
    Ok(())
}
