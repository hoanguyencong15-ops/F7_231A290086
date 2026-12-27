# F7 - Lưu trữ cục bộ trong Flutter: sqflite & shared_preferences

- Sinh viên: Nguyễn Công Hòa - MSSV 231A290086 - Lớp 231A290086
- Môn: Lập trình trên các thiết bị di động (INT4211) - Trường Đại học Văn Hiến
- Công nghệ: Flutter 3.47, Dart 3.13, sqflite, shared_preferences

## Chức năng
- App "Ghi chú": thêm, sửa, xoá, tìm kiếm, vuốt xoá có Hoàn tác, ghim ghi chú lên đầu.
- Lưu ghi chú vào SQLite (`ghi_chu.db`), nâng cấp DB phiên bản 2 bằng ALTER TABLE thêm cột ghim.
- shared_preferences lưu chế độ tối, kiểu sắp xếp và số lần mở app; dữ liệu còn sau khi tắt hẳn app.

## Cách chạy
- `flutter pub get` rồi `flutter run`; kiểm thử `flutter test`.
- APK debug: `build/app/outputs/flutter-apk/app-debug.apk`.
