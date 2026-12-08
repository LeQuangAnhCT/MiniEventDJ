const assert = require('node:assert/strict');
const audioLogic = require('../src/audio-control-logic.js');

const analysedTrack = { manualCue: false, cuePosition: null };
assert.equal(audioLogic.cuePosition(analysedTrack, { audibleStart: 2.4 }, true), 2.4, 'TRIM ON must skip detected leading silence');
assert.equal(audioLogic.cuePosition(analysedTrack, { audibleStart: 2.4 }, false), 0, 'TRIM OFF must begin from the original start');
assert.equal(audioLogic.cuePosition({ manualCue: true, cuePosition: 6.8 }, { audibleStart: 2.4 }, false), 6.8, 'manual cue must take precedence');
assert.equal(audioLogic.trimEnd({ audibleEnd: 178 }, 180, true), 178, 'TRIM ON must skip detected trailing silence');
assert.equal(audioLogic.trimEnd({ audibleEnd: 178 }, 180, false), 180, 'TRIM OFF must preserve the full track duration');

const sampleRate = 1000;
const samples = new Float32Array(sampleRate * 4);
for (let index = sampleRate; index < sampleRate * 3; index++) samples[index] = .25 * Math.sin(index / 9);
const detected = audioLogic.detectSilenceBounds(samples, sampleRate);
assert.ok(detected.audibleStart >= .95 && detected.audibleStart <= 1.1, 'TRIM must find the real audio start after leading silence');
assert.ok(detected.audibleEnd >= 2.9 && detected.audibleEnd <= 3.1, 'TRIM must find the real audio end before trailing silence');

const longLeadIn = new Float32Array(sampleRate * 75);
for (let index = sampleRate * 60; index < longLeadIn.length; index += 1) longLeadIn[index] = .25 * Math.sin(index / 9);
const longLeadInBounds = audioLogic.detectSilenceBounds(longLeadIn, sampleRate);
assert.ok(longLeadInBounds.audibleStart >= 59.9 && longLeadInBounds.audibleStart <= 60.1, 'TRIM must scan beyond 15 seconds of leading silence');

const toneOn = audioLogic.toneProfile(true);
const toneOff = audioLogic.toneProfile(false);
assert.deepEqual(toneOff, { low: 0, presence: 0, high: 0 }, 'TONE OFF must be flat');
assert.ok(toneOn.low > 0 && toneOn.low <= 1.5 && toneOn.high > 0 && toneOn.high <= 1, 'TONE ON must use a gentle EQ profile with clipping headroom');

console.log('audio-control-logic: OK');

// Khoảng lặng giữa bài: 1s tiếng, 3s lặng, 1s tiếng, 1s lặng ngắn, 1s tiếng
{
  const rate = 1000, buffer = new Float32Array(rate * 8);
  const tone = (from, to) => { for (let i = rate * from; i < rate * to; i++) buffer[i] = .3 * Math.sin(i / 7); };
  tone(0, 1); tone(4, 5); tone(6, 7); tone(7.2, 8);
  const gaps = audioLogic.detectSilenceGaps(buffer, rate, 0, 8, 2.5);
  assert.equal(gaps.length, 1, 'chỉ khoảng lặng >= 2,5 giây được bỏ qua');
  assert.ok(gaps[0][0] >= 0.9 && gaps[0][0] <= 1.2 && gaps[0][1] >= 3.9 && gaps[0][1] <= 4.1, 'khoảng lặng nằm trong 1s-4s');
  assert.deepEqual(audioLogic.detectSilenceGaps(new Float32Array(0), rate, 0, 0), []);
  console.log('silence-gaps: OK');
}
