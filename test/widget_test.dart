import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:appmobile/app.dart';
import 'package:appmobile/core/config/period_schedule_config.dart';
import 'package:appmobile/core/database/news_cache_database.dart';
import 'package:appmobile/core/network/api_client.dart';
import 'package:appmobile/core/notifications/app_notification_service.dart';
import 'package:appmobile/core/storage/secure_token_storage.dart';
import 'package:appmobile/data/repositories/news_repository.dart';

class InMemoryTokenStorage implements TokenStorage {
  String? _token;
  bool _rememberMe = true;
  String? _profileJson;
  String? _baseUrl;

  @override
  Future<void> saveToken(String token) async => _token = token;

  @override
  Future<String?> readToken() async => _token;

  @override
  Future<void> deleteToken() async => _token = null;

  @override
  Future<void> saveRememberMe(bool remember) async => _rememberMe = remember;

  @override
  Future<bool> readRememberMe() async => _rememberMe;

  @override
  Future<void> saveStudentProfileJson(String json) async => _profileJson = json;

  @override
  Future<String?> readStudentProfileJson() async => _profileJson;

  @override
  Future<void> saveBaseUrl(String baseUrl) async => _baseUrl = baseUrl;

  @override
  Future<String?> readBaseUrl() async => _baseUrl;

  @override
  Future<void> clearSession() async {
    _token = null;
    _profileJson = null;
  }
}

class InMemoryNewsCacheStore implements NewsCacheStore {
  List<Map<String, dynamic>> _items = [];
  DateTime? _updatedAt;

  @override
  Future<void> saveFirstPageNews(
    List<Map<String, dynamic>> items,
    DateTime updatedAt,
  ) async {
    _items = List<Map<String, dynamic>>.from(items);
    _updatedAt = updatedAt;
  }

  @override
  Future<CachedNewsSnapshot> loadCachedNews() async {
    return CachedNewsSnapshot(items: _items, updatedAt: _updatedAt);
  }

  @override
  Future<void> clearAll() async {
    _items = [];
    _updatedAt = null;
  }

  @override
  Future<void> close() async {}
}

void main() {
  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  group('PeriodScheduleConfig', () {
    test('quy đổi tiết học sang khung giờ và xác định trạng thái Đang học chính xác', () {
      expect(PeriodScheduleConfig.formatTimeRange(1, 3), '06:45 – 09:00');
      expect(PeriodScheduleConfig.formatTimeRange(7, 9), '12:30 – 14:45');
      expect(PeriodScheduleConfig.formatTimeRange(13, 15), '18:00 – 20:15');

      final monday = DateTime(2026, 12, 28);
      expect(
        PeriodScheduleConfig.getSessionStatus(
          courseDate: monday,
          startPeriod: 1,
          endPeriod: 3,
          now: DateTime(2026, 12, 28, 7, 30),
        ),
        CourseSessionStatus.ongoing,
      );
      expect(
        PeriodScheduleConfig.getSessionStatus(
          courseDate: monday,
          startPeriod: 7,
          endPeriod: 9,
          now: DateTime(2026, 12, 28, 7, 30),
        ),
        CourseSessionStatus.upcoming,
      );
      expect(
        PeriodScheduleConfig.getSessionStatus(
          courseDate: monday,
          startPeriod: 1,
          endPeriod: 3,
          now: DateTime(2026, 12, 28, 10, 0),
        ),
        CourseSessionStatus.completed,
      );
    });
  });

  group('ApiClient & Offline SQLite Cache', () {
    test('tự động gắn header Authorization và xử lý HTTP 401 tập trung', () async {
      final storage = InMemoryTokenStorage();
      await storage.saveToken('token_abc_123');

      String? capturedAuthHeader;
      String? unauthorizedMessage;
      var force401 = false;

      final client = ApiClient(
        tokenStorage: storage,
        baseUrl: 'http://localhost:8080',
        httpClient: MockClient((request) async {
          capturedAuthHeader = request.headers[HttpHeaders.authorizationHeader];
          if (force401) {
            return http.Response(
              jsonEncode({'message': 'Expired'}),
              401,
              headers: {'content-type': 'application/json; charset=utf-8'},
            );
          }
          return http.Response(
            jsonEncode({'ok': true}),
            200,
            headers: {'content-type': 'application/json; charset=utf-8'},
          );
        }),
      );
      client.setUnauthorizedHandler((msg) => unauthorizedMessage = msg);

      final okRes = await client.get('/api/student/profile');
      expect(okRes['ok'], true);
      expect(capturedAuthHeader, 'Bearer token_abc_123');

      force401 = true;
      await expectLater(
        () => client.get('/api/student/profile'),
        throwsA(isA<UnauthorizedException>()),
      );
      expect(await storage.readToken(), isNull);
      expect(
        unauthorizedMessage,
        'Phiên đăng nhập đã hết hạn, vui lòng đăng nhập lại',
      );
    });

    test('NewsRepository lưu trang 1 vào SQLite và trả cache khi mất mạng', () async {
      final storage = InMemoryTokenStorage();
      await storage.saveToken('valid_token');
      final db = NewsCacheDatabase(databasePathOverride: inMemoryDatabasePath);

      var offline = false;
      final apiClient = ApiClient(
        tokenStorage: storage,
        baseUrl: 'http://localhost:8080',
        httpClient: MockClient((request) async {
          if (offline) {
            throw const SocketException('No internet');
          }
          return http.Response(
            jsonEncode({
              'page': 1,
              'limit': 8,
              'hasMore': true,
              'fetchedAt': '2026-12-28T09:12:00.000',
              'items': [
                {
                  'id': 'n1',
                  'title': 'Tin cached số 1',
                  'summary': 'Mô tả ngắn',
                  'category': 'Thông báo',
                  'imageUrl': '',
                  'articleUrl': 'https://www.hutech.edu.vn',
                  'publishedAt': '2026-12-28T08:00:00.000',
                },
              ],
            }),
            200,
            headers: {'content-type': 'application/json; charset=utf-8'},
          );
        }),
      );

      final repo = NewsRepository(apiClient: apiClient, cacheDatabase: db);

      // Lần 1: có mạng -> tải từ API và lưu SQLite
      final onlineResult = await repo.fetchNewsPage(page: 1);
      expect(onlineResult.isFromCache, false);
      expect(onlineResult.items.length, 1);

      // Lần 2: mất mạng -> đọc lại từ SQLite
      offline = true;
      final offlineResult = await repo.fetchNewsPage(page: 1);
      expect(offlineResult.isFromCache, true);
      expect(offlineResult.items.first.title, 'Tin cached số 1');
      expect(offlineResult.cachedAt, isNotNull);

      await db.clearAll();
      final afterClear = await db.loadCachedNews();
      expect(afterClear.hasData, false);
      await db.close();
    });
  });

  group('EHutechApp End-to-End Widget Tests', () {
    testWidgets('Đăng nhập, Trang chủ, Thời khóa biểu, Chi tiết, Cá nhân & Đăng xuất', (
      WidgetTester tester,
    ) async {
      // Cố định thời gian vào Thứ Hai 28/12/2026 lúc 07:30 (đang học Tiết 1-3: 06:45 - 09:00)
      final fixedNow = DateTime(2026, 12, 28, 7, 30);
      final storage = InMemoryTokenStorage();
      final cacheStore = InMemoryNewsCacheStore();
      final openedUrls = <Uri>[];
      var isTokenRevoked = false;

      final mockHttp = MockClient((request) async {
        final path = request.url.path;
        if (path == '/api/auth/login') {
          final body = jsonDecode(request.body) as Map<String, dynamic>;
          if (body['studentId'] == '2280600001' && body['password'] == '123456') {
            isTokenRevoked = false;
            return http.Response(
              jsonEncode({
                'token': 'jwt_demo_token',
                'student': {
                  'studentId': '2280600001',
                  'fullName': 'Nguyễn Minh Khôi',
                  'className': '22DTHA1',
                  'faculty': 'Khoa Công nghệ Thông tin',
                  'email': '2280600001@hutech.edu.vn',
                  'academicYear': '2022 – 2026',
                },
              }),
              200,
              headers: {'content-type': 'application/json; charset=utf-8'},
            );
          }
          return http.Response(
            jsonEncode({'message': 'Sai thông tin đăng nhập'}),
            401,
            headers: {'content-type': 'application/json; charset=utf-8'},
          );
        }

        final auth = request.headers[HttpHeaders.authorizationHeader];
        if (isTokenRevoked || auth != 'Bearer jwt_demo_token') {
          return http.Response(
            jsonEncode({'message': 'Unauthorized'}),
            401,
            headers: {'content-type': 'application/json; charset=utf-8'},
          );
        }

        if (path == '/api/auth/logout') {
          isTokenRevoked = true;
          return http.Response(jsonEncode({'ok': true}), 200);
        }

        if (path == '/api/auth/expire-token') {
          isTokenRevoked = true;
          return http.Response(jsonEncode({'ok': true}), 200);
        }

        if (path == '/api/news') {
          return http.Response(
            jsonEncode({
              'page': 1,
              'limit': 8,
              'hasMore': false,
              'fetchedAt': '2026-12-28T07:25:00.000',
              'items': [
                {
                  'id': 'news_1',
                  'title': 'Giải thưởng Kiến trúc Quốc tế AMP',
                  'summary': 'Tin 1',
                  'category': 'Thành tích',
                  'imageUrl': '',
                  'articleUrl': 'https://www.hutech.edu.vn/tin-1',
                  'publishedAt': '2026-12-28T07:00:00.000',
                },
                {
                  'id': 'news_2',
                  'title': 'Sinh viên HUTECH nhận học bổng',
                  'summary': 'Tin 2',
                  'category': 'Học bổng',
                  'imageUrl': '',
                  'articleUrl': 'https://www.hutech.edu.vn/tin-2',
                  'publishedAt': '2026-12-27T07:00:00.000',
                },
              ],
            }),
            200,
            headers: {'content-type': 'application/json; charset=utf-8'},
          );
        }

        if (path == '/api/exams') {
          return http.Response(
            jsonEncode({
              'items': [
                {
                  'id': 'exam_01',
                  'courseCode': 'CMP3025',
                  'courseName': 'Lập trình trên thiết bị di động',
                  'examDate': '2026-12-29',
                  'startTime': '07:30',
                  'durationMinutes': 90,
                  'room': 'E3-04.02',
                  'campus': 'Thu Duc Campus (Khu E)',
                  'seatNumber': '18',
                  'examType': 'Thực hành',
                  'notes': 'Mang thẻ SV',
                },
              ],
            }),
            200,
            headers: {'content-type': 'application/json; charset=utf-8'},
          );
        }

        if (path == '/api/attendance') {
          return http.Response(
            jsonEncode({
              'records': [],
              'activeQrSamples': [
                {
                  'label': 'Lập trình di động (Hợp lệ)',
                  'qrCode': 'EHUTECH|CMP3025|Lập trình di động|E3-02.01|2026-12-28|VALID',
                  'isValid': true,
                },
                {
                  'label': 'Cơ sở dữ liệu (Mã hết hạn)',
                  'qrCode': 'EHUTECH|CMP1074|Cơ sở dữ liệu|A2-04.03|2026-12-28|EXPIRED',
                  'isValid': false,
                },
              ],
            }),
            200,
            headers: {'content-type': 'application/json; charset=utf-8'},
          );
        }

        if (path == '/api/attendance/checkin') {
          final body = jsonDecode(request.body) as Map<String, dynamic>;
          final qr = (body['qrCode'] ?? '').toString();
          if (qr.endsWith('VALID')) {
            return http.Response(
              jsonEncode({
                'success': true,
                'message': 'Điểm danh thành công môn Lập trình di động.',
                'record': {
                  'id': 'att_1',
                  'courseCode': 'CMP3025',
                  'courseName': 'Lập trình di động',
                  'room': 'E3-02.01',
                  'checkedInAt': '2026-12-28T07:35:00.000',
                  'status': 'Có mặt',
                  'qrCode': qr,
                },
              }),
              200,
              headers: {'content-type': 'application/json; charset=utf-8'},
            );
          }
          return http.Response(
            jsonEncode({
              'success': false,
              'message': 'Điểm danh thất bại: Mã QR đã hết hạn.',
            }),
            400,
            headers: {'content-type': 'application/json; charset=utf-8'},
          );
        }

        if (path == '/api/grades') {
          return http.Response(
            jsonEncode({
              'semesters': [
                {
                  'semesterId': '2026_1',
                  'semesterName': 'Học kỳ 1 · 2026 – 2027',
                  'courses': [
                    {
                      'id': 'gr_101',
                      'courseCode': 'CMP4012',
                      'courseName': 'Kiểm thử phần mềm',
                      'credits': 3,
                      'processScore': 9.0,
                      'finalScore': 8.5,
                      'totalScore': 8.8,
                      'gpa4': 4.0,
                      'letterGrade': 'A',
                      'isNew': true,
                      'publishedAt': '2026-12-28T07:00:00.000',
                    },
                  ],
                },
              ],
            }),
            200,
            headers: {'content-type': 'application/json; charset=utf-8'},
          );
        }

        if (path == '/api/schedule') {
          final weekStart = request.url.queryParameters['weekStart'];
          if (weekStart == '2026-12-28') {
            return http.Response(
              jsonEncode({
                'items': [
                  {
                    'id': 's1',
                    'courseCode': 'CMP3025',
                    'courseName': 'Lập trình trên thiết bị di động',
                    'room': 'E3-02.01',
                    'campus': 'Thu Duc Campus',
                    'lecturer': 'Nguyễn Huy Cường',
                    'date': '2026-12-28',
                    'startPeriod': 1,
                    'endPeriod': 3,
                    'credits': 3,
                    'classGroup': '22DTHA1',
                    'notes': 'Bài tập E-Hutech',
                  },
                  {
                    'id': 's2',
                    'courseCode': 'CMP1074',
                    'courseName': 'Cơ sở dữ liệu',
                    'room': 'A2-04.03',
                    'campus': 'Saigon Campus',
                    'lecturer': 'Trần Văn Hùng',
                    'date': '2026-12-29',
                    'startPeriod': 7,
                    'endPeriod': 9,
                    'credits': 3,
                    'classGroup': '22DTHA1',
                    'notes': '',
                  },
                ],
              }),
              200,
              headers: {'content-type': 'application/json; charset=utf-8'},
            );
          }
          return http.Response(jsonEncode({'items': []}), 200);
        }

        return http.Response(jsonEncode({'message': 'Not found'}), 404);
      });

      final notificationService =
          AppNotificationService(enableSystemNotifications: false);

      await tester.pumpWidget(
        EHutechApp(
          tokenStorage: storage,
          newsCacheDatabase: cacheStore,
          httpClient: mockHttp,
          baseUrl: 'http://localhost:8080',
          nowProvider: () => fixedNow,
          notificationService: notificationService,
          enableQrCamera: false,
          urlLauncher: (uri) async {
            openedUrls.add(uri);
            return true;
          },
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));

      // 1. Màn hình đăng nhập
      expect(find.text('Cổng thông tin sinh viên'), findsOneWidget);
      await tester.enterText(find.byKey(const Key('student_id_field')), '2280600001');
      await tester.enterText(find.byKey(const Key('password_field')), '123456');
      await tester.tap(find.byKey(const Key('login_button')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      // 2. Trang chủ hiển thị lời chào, thông báo khởi động, tiện ích & tin tức
      expect(find.text('Xin chào, Khôi'), findsOneWidget);
      expect(notificationService.unreadCount, greaterThanOrEqualTo(2));

      // Cuộn xuống danh sách tin tức và chạm mở link bài viết
      await tester.drag(find.byType(CustomScrollView).first, const Offset(0, -320));
      await tester.pump();
      expect(find.text('Sinh viên HUTECH nhận học bổng'), findsWidgets);
      await tester.tap(find.text('Sinh viên HUTECH nhận học bổng').last);
      await tester.pump();
      expect(openedUrls, [Uri.parse('https://www.hutech.edu.vn/tin-2')]);
      // Cuộn ngược lên đầu để chạm thanh tiện ích nhanh
      await tester.drag(find.byType(CustomScrollView).first, const Offset(0, 320));
      await tester.pump();

      // 2b. Mở Lịch thi từ tiện ích nhanh
      await tester.tap(find.byKey(const Key('quick_exams_btn')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.text('SBD: 18'), findsOneWidget);
      await tester.pageBack();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pump(const Duration(milliseconds: 400));

      // 2c. Mở Điểm danh QR -> thử mã hợp lệ & hết hạn -> kiểm tra thông báo sinh ra
      await tester.tap(find.byKey(const Key('quick_qr_btn')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      await tester.drag(find.byType(ListView).last, const Offset(0, -350));
      await tester.pump();
      await tester.tap(find.text('Lập trình di động (Hợp lệ)'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(
        notificationService.items.any(
          (n) => n.type == AppNotificationType.attendanceSuccess,
        ),
        true,
      );
      await tester.drag(find.byType(ListView).last, const Offset(0, -150));
      await tester.pump();
      await tester.tap(find.text('Cơ sở dữ liệu (Mã hết hạn)'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(
        notificationService.items.any(
          (n) => n.type == AppNotificationType.attendanceFailure,
        ),
        true,
      );
      await tester.pageBack();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pump(const Duration(milliseconds: 400));

      // 2d. Mở Xem điểm thi (kiểm tra Biểu đồ học tập + cuộn xuống xem điểm môn)
      await tester.tap(find.byKey(const Key('quick_grades_btn')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.text('Xem điểm thi'), findsOneWidget);
      expect(find.text('Biểu đồ học tập'), findsOneWidget);
      await tester.drag(find.byType(ListView).last, const Offset(0, -450));
      await tester.pump();
      expect(find.text('Kiểm thử phần mềm'), findsOneWidget);
      await tester.pageBack();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pump(const Duration(milliseconds: 400));

      // 3. Chuyển sang Thời khóa biểu qua NavigationBar
      await tester.tap(find.text('Thời khóa biểu'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.text('Lập trình trên thiết bị di động'), findsOneWidget);
      expect(find.text('Đang học'), findsOneWidget);
      await tester.drag(find.byType(ListView).last, const Offset(0, -300));
      await tester.pump();
      expect(find.text('Thứ Tư: không có lịch'), findsOneWidget);
      await tester.drag(find.byType(ListView).last, const Offset(0, 300));
      await tester.pump();

      // Lọc chế độ "Hôm nay" -> chỉ còn môn Thứ Hai, ẩn môn Thứ Ba
      await tester.tap(find.byKey(const Key('mode_today_chip')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));
      expect(find.text('Lập trình trên thiết bị di động'), findsOneWidget);
      expect(find.text('Cơ sở dữ liệu'), findsNothing);

      // Chạm vào môn học mở màn hình Chi tiết môn học
      await tester.tap(find.text('Lập trình trên thiết bị di động'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text('Chi tiết môn học'), findsOneWidget);
      expect(find.text('E3-02.01'), findsOneWidget);
      expect(find.text('Nguyễn Huy Cường'), findsOneWidget);
      expect(find.text('Tiết 1–3 (06:45 – 09:00)'), findsOneWidget);

      // Quay lại từ màn hình chi tiết
      await tester.pageBack();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pump(const Duration(milliseconds: 400));

      // 4. Chuyển sang tab Cá nhân -> kiểm tra họ tên, MSSV & Kiểm thử 401
      await tester.tap(find.text('Cá nhân'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('Nguyễn Minh Khôi'), findsWidgets);
      expect(find.text('MSSV: 2280600001'), findsOneWidget);

      // Kiểm thử 401 ngay trên màn hình Cá nhân (cuộn xuống vì ListView dài hơn khung 600px)
      final test401Finder = find.text('Kiểm thử phiên hết hạn (HTTP 401)');
      await tester.scrollUntilVisible(
        test401Finder,
        200,
        scrollable: find.descendant(
          of: find.byType(ListView).last,
          matching: find.byType(Scrollable),
        ),
      );
      await tester.tap(test401Finder);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      // Tự động quay về màn hình Đăng nhập với thông báo hết hạn
      expect(find.text('Cổng thông tin sinh viên'), findsOneWidget);
      expect(
        find.text('Phiên đăng nhập đã hết hạn, vui lòng đăng nhập lại'),
        findsOneWidget,
      );
      expect(await storage.readToken(), isNull);

      await cacheStore.close();
      notificationService.dispose();
    });
  });
}
