# MiniEventDJ 2.2.7 — Tauri 2 + Vue 3 (Windows)

## Chỉnh sửa MP3

Chọn **Chỉnh sửa MP3** trên thanh điều hướng, chọn file, đặt điểm bắt đầu và kết thúc, nghe thử rồi chọn **Lưu file mới**. Có thể thêm bản cắt vào thư viện. File gốc không bị ghi đè; chọn tên khác nếu file đích đã tồn tại. File MP3 được cắt theo frame bằng mp3splt, không mã hóa lại, nên điểm cắt có thể lệch nhẹ. Nếu file mang đuôi MP3 nhưng chứa AAC trong MP4, đoạn được chọn sẽ được mã hóa lại thành MP3 192 kbps và chất lượng có thể giảm. Khi mang bản portable sang máy khác, phải sao chép cả thư mục `release`, gồm `MiniEventDJ.exe` và `mp3splt`. Máy đích cần WebView2 Runtime.

Đây là bản **chuyển mã nguồn từ Electron 37 sang Tauri 2** dựa trên dự án bạn cung cấp. Giao diện và bộ điều khiển Vue 3 gốc được giữ nguyên (Vue 3 bản global đã có trong `src/vendor`). **Không còn Electron, Chromium đóng gói hoặc electron-builder.**

> **Trạng thái kiểm thử:** Bản sửa AAC đã được build trên Windows và thử cắt hai đoạn từ một file AAC mang đuôi MP3; cần tiếp tục kiểm tra thao tác cắt qua giao diện và thử thực tế trước khi phát hành.

## 1. Cài môi trường trên Windows 10/11

1. Node.js LTS + npm.
2. Rust phiên bản stable từ https://rustup.rs/ (chọn toolchain **x86_64-pc-windows-msvc**).
3. **Visual Studio Build Tools 2022** với workload **Desktop development with C++**, Windows SDK và MSVC C++ compiler.
4. Microsoft Edge **WebView2 Runtime** (thường có sẵn trong Windows 11; Tauri installer có thể bootstrap khi thiếu).

Tài liệu Tauri 2: https://v2.tauri.app/start/prerequisites/

## 2. Chạy thử và build

Mở PowerShell/Terminal trong thư mục `MiniEventDJ-Tauri2`:

```powershell
npm install
npm run dev
```

Đóng gói bộ cài Windows NSIS:

```powershell
npm run build
```

File installer được sinh ra trong `src-tauri\target\release\bundle\nsis\`.

Để build **chỉ file EXE** (không có installer):

```powershell
npm run portable
```

File thực thi nằm trong `src-tauri\target\release\minieventdj_tauri.exe`. Đây là executable, **không phải portable package độc lập**: máy chạy vẫn cần WebView2 Runtime.

Chạy unit test cũ:

```powershell
npm test
```

## 3. Các phần đã chuyển

| Electron trước đây | Tauri 2 |
|---|---|
| `BrowserWindow` | 3 webview windows: `main`, `splash`, `quick` |
| `dialog.showOpenDialog` | Native dialog Rust `tauri-plugin-dialog` |
| `ipcMain` + `contextBridge` | Rust `#[tauri::command]` + `window.__TAURI__.core.invoke` |
| `fs` lấy thư viện nhạc | `std::fs`, cho phép asset URL theo từng bài |
| `file:///C:/...` | `convertFileSrc(path)` + asset protocol scope |
| `fs.readFile` để phân tích BPM/waveform | Rust raw IPC `Response` (tránh JSON array hàng MB) |
| `app.getPath('userData')` | Tauri `app_data_dir()/library.json` |
| Electron single instance | `tauri-plugin-single-instance` |
| `electron-builder` | Tauri bundler, NSIS |

* **Thư viện cũ:** nếu chưa có `library.json` mới, Rust sẽ thử đọc ở `%APPDATA%\minieventdj-electron\library.json`, `%APPDATA%\MiniEventDJ\library.json`, `%APPDATA%\minieventdj\library.json`. Thư viện được lưu lại ở vị trí mới sau lần chỉnh sửa đầu tiên.
* **Bài hát sau khởi động lại:** khi đọc thư viện đã lưu, app đăng ký lại scope của file còn tồn tại trước khi phát; các file bị xóa/di chuyển phải được thêm lại.
* **Tiết kiệm RAM:** giữ playback qua URL để stream file, không nạp toàn bộ file nhạc khi phát. Phân tích waveform/BPM chỉ chạy tự động cho file tối đa 24 MB và 300 giây, thay cho 64 MB và 300 giây; bài dài vẫn phát nhưng không tự tạo waveform/BPM chi tiết.
* **Định dạng:** .mp3, .wav, .m4a, .aac, .wma, .ogg, .flac. Khả năng *giải mã thực tế* tùy codec WebView2 trên Windows; cần kiểm tra đặc biệt WMA/FLAC.
* **Cửa sổ quick:** Tauri dùng window events để hiện thanh điều khiển khi thu nhỏ; cần thử trên Windows đặc biệt chế độ multi-monitor và phát nhạc khi minimized.

## 4. Cấu trúc

- `src/index.html` — giao diện Vue 3 chính.
- `src/renderer.js` — logic audio, BPM, queue, waveform, cài đặt giữ từ app gốc.
- `src/tauri-bridge.js` — API tương thích `window.dj`, `window.quickControl`, `window.splash`.
- `src/splash.html`, `src/quick-control.html` — hai cửa sổ phụ.
- `src-tauri/src/main.rs` — Rust commands, quản lý Windows, quyền đọc file nhạc.
- `src-tauri/tauri.conf.json` — build, Windows NSIS, asset protocol và CSP.
- `src-tauri/capabilities/` — quyền IPC cho cửa sổ.
- `test/` — test logic gốc.

## 5. Lưu ý bảo mật và khác biệt với Electron

Vue gốc là bản runtime *kèm compiler* biên dịch template ngay trên client, do đó CSP tạm dùng `'unsafe-eval'` và `'unsafe-inline'` để giữ nguyên UI. Không nạp nội dung web không đáng tin vào các cửa sổ này. Ở giai đoạn cải tiến tiếp theo, có thể đổi Vue sang `.vue` single-file components + Vite để build sẵn template và siết CSP.

Tauri/WebView2 dùng engine và codec hệ thống, không hoàn toàn giống Chromium/FFmpeg trong Electron. Hãy test thực tế: mở file/folder, phát liên tục, tua và crossfade, TRIM, BPM/waveform, thanh điều khiển khi minimize, thư viện sau restart, các định dạng âm thanh, Windows 10/11, và RAM thực đo. Kích thước cài đặt/RAM *không thể cam kết con số* trước khi chạy benchmark Windows.

## Event Dashboard (tùy chọn)

Trong Cài đặt → Giao diện, chọn Classic (mặc định) hoặc Event Dashboard. Mỗi nhóm có 16 cue từ hàng chờ. Cả hai bố cục dùng chung engine phát chính/crossfade; không phát đồng thời 16 bài độc lập. Meter dùng thang RMS hiển thị của app, không phải dBFS. Cần kiểm thử thực tế trên Windows.
