# E-Hutech — Cổng thông tin sinh viên (Flutter / Dart)

Ứng dụng di động cổng thông tin sinh viên **E-Hutech** xây dựng bằng **Flutter (Dart)** kèm máy chủ **REST API mẫu** (`api/server.dart`).

## Tính năng chính

1. **Đăng nhập, Token & xử lý 401 tập trung**
   - Gọi API đăng nhập bằng Mã số sinh viên & mật khẩu.
   - Lưu token an toàn bằng `flutter_secure_storage` (không dùng `SharedPreferences`).
   - `ApiClient` tự động gắn header `Authorization: Bearer <token>` cho mọi yêu cầu có xác thực và xử lý lỗi `401` tập trung tại một nơi (xóa token & điều hướng về màn hình Đăng nhập kèm thông báo hết hạn phiên).
2. **Trang chủ (Tin tức)**
   - Banner 3 tin mới nhất tự chuyển (`PageView` + `Timer.periodic`).
   - Danh sách tin phân trang vô hạn (`page`, `limit`), chống trùng tin theo `id`.
   - Kéo xuống để tải lại (`RefreshIndicator`).
   - Ảnh có khung chờ (`loadingBuilder`) và ảnh lỗi (`errorBuilder`).
   - Chạm vào tin mở bài viết trong trình duyệt (`url_launcher`).
3. **Cache ngoại tuyến (SQLite)**
   - Lưu trang đầu danh sách tin tức xuống SQLite (`sqflite`).
   - Khi mất mạng, hiển thị lại danh sách đã lưu kèm nhãn `"Dữ liệu cũ, cập nhật lúc ..."`.
4. **Thời khóa biểu theo tuần**
   - Đổi tuần (nút trước `<`, sau `>`, chạm tiêu đề tuần để chọn ngày bằng `DatePicker`).
   - Nhóm môn học theo thứ & ngày; ngày trống ghi rõ (vd: `"Thứ Tư: không có lịch"`).
   - Hai chế độ lọc: `"Tuần này"` và `"Hôm nay"`.
   - Quy đổi tiết học (1–15) sang giờ bằng bảng cấu hình riêng (`lib/core/config/period_schedule_config.dart`).
   - Tự động làm nổi bật môn đang học kèm nhãn `"Đang học"` và chạm vào môn xem màn hình chi tiết đầy đủ (phòng, cơ sở, giảng viên, tiết, giờ học, ghi chú).
5. **Điều hướng & Cá nhân**
   - Điều hướng 3 tab bằng `NavigationBar` + `IndexedStack` giữ nguyên trạng thái từng tab.
   - Hiển thị thông tin sinh viên (họ tên, MSSV, lớp, khoa, email), cổng tiện ích sinh viên HUTECH kết nối trực tiếp Đào tạo, Học phí, Thư viện số, CTSV, Việc làm, Đoàn - Hội.
   - Nút **Đăng xuất** xóa sạch token trong `flutter_secure_storage` và toàn bộ dữ liệu cache trong SQLite.
6. **Tính năng mở rộng (Học tập & Thông báo)**
   - **Xem lịch thi**: đếm ngược ngày thi, SBD, phòng thi, hình thức thi, lọc Sắp thi/Đã thi, mở bản đồ cơ sở.
   - **Điểm danh bằng quét mã QR**: quét camera thật (`mobile_scanner`), chế độ nhập/quét mã QR mẫu (hợp lệ / hết hạn) trên máy ảo và lịch sử điểm danh.
   - **Xem điểm thi**: GPA hệ 4, TB hệ 10, tín chỉ tích lũy, xếp loại học lực và bảng điểm chi tiết theo học kỳ.
   - **Hệ thống Thông báo**: thông báo cục bộ Android (`flutter_local_notifications`) + Trung tâm thông báo có badge chưa đọc cho tin tức mới, lịch thi sắp tới, điểm danh thành công/thất bại và điểm thi mới.

## Cấu trúc thư mục

```text
api/
  server.dart                           # Backend REST API (24 tin tức, lịch học 3 tuần)
lib/
  main.dart                             # Điểm khởi chạy
  app.dart                              # Root app & xử lý 401 tập trung
  core/
    config/
      api_config.dart                   # Cấu hình URL API (Emulator/Simulator/LAN)
      period_schedule_config.dart       # Bảng cấu hình quy đổi tiết học -> giờ
    database/
      news_cache_database.dart          # SQLite cache cho tin tức ngoại tuyến
    network/
      api_client.dart                   # ApiClient gắn Bearer token & xử lý 401
    storage/
      secure_token_storage.dart         # Lưu token bằng flutter_secure_storage
    theme/
      app_theme.dart                    # Giao diện Material 3 phong cách E-Hutech
      theme_controller.dart             # Chuyển đổi Sáng / Tối / Hệ thống
    utils/
      date_formatter.dart               # Tiện ích định dạng ngày giờ tiếng Việt
  data/
    models/                             # Student, NewsArticle, ScheduleItem
    repositories/                       # AuthRepository, NewsRepository, ScheduleRepository
  features/
    auth/presentation/                  # LoginPage
    news/presentation/                  # NewsPage, NewsBannerCarousel, NewsImage
    schedule/presentation/              # SchedulePage, CourseDetailPage
    profile/presentation/               # ProfilePage
  shared/widgets/
    main_shell.dart                     # NavigationBar + IndexedStack
test/
  widget_test.dart                      # Kiểm thử tự động toàn bộ luồng chính
```

## Kết nối Firebase Cloud Firestore

Ứng dụng đã tích hợp sẵn `firebase_core` và `cloud_firestore`, hỗ trợ lưu toàn bộ dữ liệu trên web Firebase gồm 7 collections: `students`, `sessions`, `news` (24 tin), `schedules` (3 tuần), `exams`, `attendance` và `grades`.

1. Truy cập https://console.firebase.google.com/ → **Add project** (ví dụ `e-hutech-app`).
2. Vào **Build → Firestore Database → Create database** → chọn **Start in test mode** → chọn vùng `asia-southeast1 (Singapore)`.
3. Tại **Project Overview**, bấm biểu tượng **Android** → nhập **Android package name** chính xác là: `com.example.appmobile`.
4. Tải file `google-services.json` và chép vào đúng đường dẫn: `android/app/google-services.json`.
5. Chạy `flutter run` hoặc `flutter build apk --release` → đăng nhập `2280600001` / `123456`, ứng dụng sẽ **tự động nạp toàn bộ dữ liệu mẫu lên Cloud Firestore** và hiển thị trực tiếp trên web Firebase Console!

## Hướng dẫn chạy

### 1. Khởi động máy chủ API mẫu
```powershell
dart run api/server.dart
```
Máy chủ chạy mặc định tại cổng `8080` (`http://localhost:8080`).

**Tài khoản sinh viên mẫu:**
- MSSV: `2280600001` | Mật khẩu: `123456` (Nguyễn Minh Khôi)
- MSSV: `2280600002` | Mật khẩu: `123456` (Trần Thị Ngọc Anh)
- MSSV: `2280600003` | Mật khẩu: `123456` (Lê Hoàng Nam)

### 2. Chạy ứng dụng Flutter
```powershell
flutter pub get
flutter run
```
- **Android Emulator** tự kết nối tới `http://10.0.2.2:8080`.
- **iOS Simulator** tự kết nối tới `http://localhost:8080`.
- **Thiết bị thật**: chạm biểu tượng cấu hình mạng ở góc phải màn hình Đăng nhập và nhập `http://<IP-máy-tính>:8080`.

### 3. Kiểm thử các kịch bản chấm điểm
- **Lỗi 401**: Vào tab **Cá nhân** → chọn **Kiểm thử phiên hết hạn (HTTP 401)** để vô hiệu hóa token trên server và quan sát ứng dụng tự động quay về Đăng nhập với thông báo hết hạn.
- **Ngoại tuyến**: Sau khi tải xong Trang chủ, tắt máy chủ API (hoặc bật chế độ máy bay) rồi kéo xuống để tải lại → hiển thị tin đã lưu từ SQLite kèm thanh `"Dữ liệu cũ, cập nhật lúc ..."`.
- **Trước khi nộp bài**: Chạy `flutter clean` để xóa thư mục `build/`.
