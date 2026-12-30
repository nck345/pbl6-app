# BlindNav Mobile App

Ứng dụng Flutter điều khiển và giám sát thiết bị dẫn đường người khiếm thị BlindNav trên Android. Ứng dụng giao tiếp trực tiếp qua Internet với backend FastAPI của repo `blind-navigation` thông qua Cloudflare Tunnel `https://web.nguyendanh.dpdns.org`, không cần chung mạng LAN hay nối dây USB.

## Cách chạy thử
- Trên Raspberry Pi 4, chạy `./run.sh` trong thư mục `blind-navigation/3_web_dashboard`.
- Mở ứng dụng `BlindNav` trên điện thoại.
- Đăng nhập bằng tài khoản `Người thân` hoặc `Admin` trực tiếp trên màn hình đăng nhập.

## Build APK trên Windows
Nếu thư mục chứa dự án có ký tự tiếng Việt, gắn ổ đĩa ảo ASCII tạm trước khi chạy Gradle để tránh lỗi `GradleWrapperMain`:

```powershell
subst P: "<duong-dan-cha-chua-pbl6-app>"
cd P:\pbl6-app
flutter build apk --release --target-platform android-arm64
subst P: /D
```
