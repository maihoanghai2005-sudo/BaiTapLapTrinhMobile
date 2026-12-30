import 'package:url_launcher/url_launcher.dart';

/// Danh sách đường dẫn chính thức của hệ thống HUTECH (đã kiểm tra HTTP 200).
class HutechLinks {
  const HutechLinks._();

  static const String homepage = 'https://www.hutech.edu.vn/';
  static const String newsGeneral =
      'https://www.hutech.edu.vn/homepage/tin-tuc/tin-hutech';
  static const String studentActivities =
      'https://www.hutech.edu.vn/homepage/tin-tuc/hoat-dong-sinh-vien';
  static const String studentPortal = 'https://sinhvien.hutech.edu.vn/';
  static const String academicPortal = 'https://daotao.hutech.edu.vn/';
  static const String academicDepartment = 'https://www.hutech.edu.vn/daotao';
  static const String facultyIt = 'https://www.hutech.edu.vn/khoacntt';
  static const String studentAffairs = 'https://www.hutech.edu.vn/phongctsv';
  static const String scholarship =
      'https://www.hutech.edu.vn/tuyensinh/thong-tin-tuyen-sinh/chinh-sach-hoc-bong';
  static const String careerAndBusiness = 'https://www.hutech.edu.vn/qhdn';
  static const String internationalInstitute = 'https://www.hutech.edu.vn/viendtqt';
  static const String financeDepartment = 'https://www.hutech.edu.vn/taichinh';
  static const String tuitionPortal = 'https://hocphi.hutech.edu.vn/';
  static const String library = 'https://lib.hutech.edu.vn/';
  static const String youthUnion = 'https://doanhoihutech.vn/';
  static const String facilities =
      'https://www.hutech.edu.vn/homepage/gioi-thieu/co-so-vat-chat';

  // Bản đồ Google Maps cho từng cơ sở học HUTECH
  static const String mapSaigonCampus =
      'https://www.google.com/maps/search/?api=1&query=HUTECH+475A+Dien+Bien+Phu+Binh+Thanh+TP+HCM';
  static const String mapThuDucCampus =
      'https://www.google.com/maps/search/?api=1&query=HUTECH+Thu+Duc+Campus+Khu+Cong+Nghe+Cao+TP+Thu+Duc';

  static String campusMapUrl(String campus) {
    final normalized = campus.toLowerCase();
    if (normalized.contains('thu duc') ||
        normalized.contains('thủ đức') ||
        normalized.contains('khu e')) {
      return mapThuDucCampus;
    }
    return mapSaigonCampus;
  }

  /// Mở đường dẫn bằng trình duyệt ngoài (có fallback sang platformDefault).
  static Future<bool> openUrl(String rawUrl) async {
    final uri = Uri.tryParse(rawUrl);
    if (uri == null) return false;
    try {
      final launchedExternal = await launchUrl(
        uri,
        mode: LaunchMode.externalApplication,
      );
      if (launchedExternal) return true;
    } catch (_) {
      // Thử fallback bên dưới.
    }
    try {
      return await launchUrl(uri, mode: LaunchMode.platformDefault);
    } catch (_) {
      return false;
    }
  }
}
