# MS MP3

App nghe nhạc đa nền tảng (hiện tại: **Android + Windows**) với kho nhạc offline,
phát nền, import file local và (bản cá nhân) tải/convert link từ YouTube, TikTok,
Facebook, Instagram thành MP3.

Một codebase Flutter, biên dịch native AOT → mở app là phát được, phát nền dùng
`just_audio` + `audio_service`.

## Kiến trúc

```
Flutter app (lib/)
 ├─ UI: kho nhạc, player, queue, cài đặt
 ├─ just_audio        phát file/stream, queue, gapless
 │   └─ just_audio_windows (WinRT MediaPlayer) → phát thật trên Windows
 ├─ audio_service     foreground service Android, notification, lock screen, tai nghe
 ├─ audio_session     ưu tiên audio, nhường khi có cuộc gọi
 └─ JSON + file       lưu kho nhạc trong thư mục riêng của app

Backend (server/) — self-host, tách riêng
 └─ FastAPI + yt-dlp + ffmpeg → nhận link, convert MP3, trả URL tải/stream
```

Tách backend vì: yt-dlp là Python, hay phải cập nhật, và Google Play/App Store
từ chối app nhúng trình tải nội dung từ mạng xã hội.

## Yêu cầu

- Flutter 3.47+ / Dart 3.13+ (đã kiểm tra với 3.47.5)
- Python 3.10+ (đã kiểm tra 3.14.7)
- **ffmpeg** phải có trong `PATH` để convert sang MP3
- Android SDK / Visual Studio (để build Windows)

## Chạy backend

Chạy từ thư mục gốc của dự án:

```powershell
python -m venv .venv
.\.venv\Scripts\Activate.ps1
pip install -r server\requirements.txt
uvicorn server.app.main:app --host 0.0.0.0 --port 8000
```

Kiểm tra: `http://127.0.0.1:8000/api/health` → `{"ok":"true","mode":"personal"}`.

Biến môi trường tuỳ chọn:

| Biến | Ý nghĩa |
|---|---|
| `API_TOKEN` | Nếu đặt, app phải gửi header `X-API-Token` (điền trong app → Cài đặt) |
| `ENABLE_LINK_IMPORT=false` | Tắt hẳn endpoint `/api/resolve` (chế độ store) |
| `STORAGE_DIR` | Thư mục chứa MP3 đã convert (mặc định `./storage`) |
| `YTDLP_COOKIES` | File `cookies.txt` để tải Facebook/Instagram |

## Chạy app

Luôn truyền `--dart-define` khớp với flavor để bật/tắt tính năng dán link
(Flutter không tự động đọc flavor thành dart-define).

```powershell
# Windows – bản cá nhân
flutter run -d windows --dart-define=FLAVOR=personal

# Windows – bản store (ẩn hoàn toàn tính năng dán link)
flutter run -d windows --dart-define=FLAVOR=store

# Android emulator – bản cá nhân
flutter run -d android --flavor personal --dart-define=FLAVOR=personal

# Android emulator – bản store
flutter run -d android --flavor store --dart-define=FLAVOR=store
```

Hai flavor Android có `applicationId` khác nhau (`.personal`, `.store`) nên cài
cùng lúc được, tên app cũng khác nhau. Với máy thật, mở **Cài đặt** trong app và
đổi địa chỉ API thành IP LAN của máy chạy backend, ví dụ `http://192.168.1.7:8000`.

Build release:

```powershell
flutter build windows --release --dart-define=FLAVOR=store
flutter build apk --release --flavor personal --dart-define=FLAVOR=personal
```

> Đường dẫn dự án có dấu tiếng Việt làm `flutter analyze` crashes trên một số
> phiên bản Dart (lỗi parse LSP). Dùng `flutter build ... --debug` để kiểm tra
> lỗi biên dịch, hoặc chuyển dự án sang đường dẫn ASCII nếu muốn dùng analyze.

## Chức năng

- Kho nhạc: tìm kiếm, lọc Tất cả / Yêu thích / Nghe gần đây, xoá bài, xoá cả file.
- Phát nhạc: queue, shuffle, repeat, seek, tốc độ thông qua API handler, mini player,
  full player, danh sách phát.
- Phát nền Android: foreground service + notification + nút điều khiển +
  headphone/Bluetooth + Android Auto (thông qua `audio_service`).
- Import file: chọn nhiều file audio hoặc quét cả thư mục (Windows).
- Dán link (bản cá nhân): **Nghe ngay** (stream qua backend) hoặc
  **Tải vào kho** (tải MP3 về sandbox → nghe offline).
- Hai chế độ build từ cùng một source: `personal` và `store`.

## Giới hạn cần biết

- YouTube ổn định nhất. Facebook/Instagram hay đổi extractor và thường cần
  cookies đăng nhập; TikTok đôi khi chỉ có audio trong video → cần ffmpeg.
- Backend tự host là phần dễ hỏng nhất khi các trang đổi cấu trúc. Cân nhắc thay
  bằng [Cobalt](https://github.com/wukko/cobalt) self-host nếu muốn ổn định hơn
  cho TikTok/IG/FB.
- Chỉ tải nội dung bạn có quyền. Bản store nên dùng nguồn hợp pháp
  (SoundCloud API, Jamendo, Free Music Archive, file của người dùng).

## Cấu trúc thư mục

```
lib/
  core/        cấu hình flavor, theme, tiện ích
  data/        model Track, repository kho nhạc
  audio/       audio handler + controller
  services/    gọi API backend, tải file
  features/    màn hình thư viện, player, import, link, cài đặt
  widgets/     album art placeholder
server/
  app/main.py        FastAPI endpoints
  app/downloader.py  yt-dlp + ffmpeg
android/ windows/     native project (đã cấu hình flavor Android)
```
