import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';

/// Quản lý khởi tạo Firebase và cung cấp đối tượng Cloud Firestore.
class FirebaseService {
  FirebaseService._();

  static bool _initialized = false;
  static bool _isAvailable = false;
  static String? _projectId;

  static bool get isAvailable => _isAvailable;

  static String? get projectId => _projectId;

  static FirebaseFirestore? get firestore =>
      _isAvailable ? FirebaseFirestore.instance : null;

  /// Khởi tạo Firebase an toàn.
  /// - Khi đã gắn `android/app/google-services.json` (hoặc `GoogleService-Info.plist` trên iOS),
  ///   Firebase tự kết nối và bật chế độ Cloud Firestore.
  /// - Khi chưa gắn file cấu hình, ứng dụng tự động dùng máy chủ API dự phòng mà không bị crash.
  static Future<bool> initialize() async {
    if (_initialized) return _isAvailable;
    _initialized = true;

    try {
      final app = Firebase.apps.isNotEmpty
          ? Firebase.app()
          : await Firebase.initializeApp();

      // Tắt cache tự động của Firestore để chế độ ngoại tuyến hiển thị rõ
      // dữ liệu lưu từ SQLite kèm nhãn "Dữ liệu cũ, cập nhật lúc ..." đúng yêu cầu đề bài.
      FirebaseFirestore.instance.settings = const Settings(
        persistenceEnabled: false,
      );

      _projectId = app.options.projectId;
      _isAvailable = true;
    } catch (_) {
      _isAvailable = false;
      _projectId = null;
    }
    return _isAvailable;
  }
}
