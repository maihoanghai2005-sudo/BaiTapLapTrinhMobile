import 'dart:convert';
import 'dart:io';
import 'dart:math';

/// Máy chủ REST API mẫu cho ứng dụng E-Hutech (Cổng thông tin sinh viên).
/// Chạy bằng lệnh: `dart run api/server.dart`
Future<void> main(List<String> args) async {
  final port = int.tryParse(Platform.environment['PORT'] ?? '') ?? 8080;
  final server = await HttpServer.bind(InternetAddress.anyIPv4, port);
  final store = _MockDatabase();

  stdout.writeln('=======================================================');
  stdout.writeln(' E-Hutech API Server dang chay tai http://0.0.0.0:$port');
  stdout.writeln(' Tai khoan demo: 2280600001 / 123456');
  stdout.writeln('=======================================================');

  await for (final request in server) {
    _addCorsHeaders(request.response);

    if (request.method == 'OPTIONS') {
      request.response.statusCode = HttpStatus.noContent;
      await request.response.close();
      continue;
    }

    try {
      await _handleRequest(request, store);
    } catch (error, stackTrace) {
      stderr.writeln('Loi xu ly yeu cau: $error\n$stackTrace');
      await _sendJson(
        request.response,
        HttpStatus.internalServerError,
        {'message': 'Lỗi hệ thống máy chủ API'},
      );
    }
  }
}

Future<void> _handleRequest(HttpRequest request, _MockDatabase store) async {
  final path = request.uri.path;
  final method = request.method;

  if (method == 'GET' && path == '/api/health') {
    await _sendJson(request.response, HttpStatus.ok, {
      'status': 'ok',
      'service': 'e-hutech-api',
      'timestamp': DateTime.now().toIso8601String(),
    });
    return;
  }

  if (method == 'POST' && path == '/api/auth/login') {
    final body = await _readJsonBody(request);
    final studentId = (body['studentId'] ?? '').toString().trim();
    final password = (body['password'] ?? '').toString();

    final student = store.authenticate(studentId, password);
    if (student == null) {
      await _sendJson(request.response, HttpStatus.unauthorized, {
        'message': 'Mã số sinh viên hoặc mật khẩu không chính xác.',
      });
      return;
    }

    final session = store.createSession(student);
    await _sendJson(request.response, HttpStatus.ok, {
      'token': session.token,
      'expiresAt': session.expiresAt.toIso8601String(),
      'student': student.toJson(),
    });
    return;
  }

  // Các endpoint phía dưới đều yêu cầu header Authorization: Bearer <token>
  final token = _extractBearerToken(request);
  final session = token != null ? store.validateToken(token) : null;
  if (session == null) {
    await _sendJson(request.response, HttpStatus.unauthorized, {
      'message': 'Phiên đăng nhập đã hết hạn, vui lòng đăng nhập lại.',
    });
    return;
  }

  if (method == 'POST' && path == '/api/auth/logout') {
    store.revokeToken(token!);
    await _sendJson(request.response, HttpStatus.ok, {
      'message': 'Đăng xuất thành công.',
    });
    return;
  }

  if (method == 'POST' && path == '/api/auth/expire-token') {
    store.revokeToken(token!);
    await _sendJson(request.response, HttpStatus.ok, {
      'message': 'Token đã bị vô hiệu hóa để kiểm thử lỗi 401.',
    });
    return;
  }

  if (method == 'GET' && path == '/api/student/profile') {
    await _sendJson(request.response, HttpStatus.ok, {
      'student': session.student.toJson(),
    });
    return;
  }

  if (method == 'GET' && path == '/api/news') {
    final page = max(1, int.tryParse(request.uri.queryParameters['page'] ?? '1') ?? 1);
    final limit = (int.tryParse(request.uri.queryParameters['limit'] ?? '8') ?? 8).clamp(1, 50);

    final allNews = store.news;
    final total = allNews.length;
    final totalPages = (total / limit).ceil();
    final start = (page - 1) * limit;
    final items = start >= total
        ? <Map<String, dynamic>>[]
        : allNews.sublist(start, min(start + limit, total));

    await _sendJson(request.response, HttpStatus.ok, {
      'page': page,
      'limit': limit,
      'total': total,
      'totalPages': totalPages,
      'hasMore': page < totalPages,
      'fetchedAt': DateTime.now().toIso8601String(),
      'items': items,
    });
    return;
  }

  if (method == 'POST' && path == '/api/news/publish-demo') {
    final created = store.publishDemoNews();
    await _sendJson(request.response, HttpStatus.created, {
      'message': 'Đã phát hành tin tức mới.',
      'article': created,
    });
    return;
  }

  if (method == 'GET' && path == '/api/exams') {
    await _sendJson(request.response, HttpStatus.ok, {
      'items': store.getExams(),
    });
    return;
  }

  if (method == 'GET' && path == '/api/attendance') {
    await _sendJson(request.response, HttpStatus.ok, {
      'records': store.getAttendanceRecords(session.student.studentId),
      'activeQrSamples': store.getSampleQrCodes(),
    });
    return;
  }

  if (method == 'POST' && path == '/api/attendance/checkin') {
    final body = await _readJsonBody(request);
    final qrCode = (body['qrCode'] ?? '').toString().trim();
    final result = store.checkInAttendance(session.student.studentId, qrCode);
    await _sendJson(request.response, result.statusCode, result.body);
    return;
  }

  if (method == 'GET' && path == '/api/grades') {
    await _sendJson(request.response, HttpStatus.ok, {
      'semesters': store.getGrades(session.student.studentId),
    });
    return;
  }

  if (method == 'POST' && path == '/api/grades/publish-demo') {
    final published = store.publishDemoGrade(session.student.studentId);
    await _sendJson(request.response, HttpStatus.created, {
      'message': 'Đã công bố điểm môn mới.',
      'grade': published,
    });
    return;
  }

  if (method == 'GET' && path == '/api/schedule') {
    final weekStartParam = request.uri.queryParameters['weekStart'];
    final targetDate = _parseDateOnly(weekStartParam) ?? DateTime.now();
    final monday = _startOfWeek(targetDate);
    final sunday = monday.add(const Duration(days: 6));
    final items = store.getScheduleForWeek(monday);

    await _sendJson(request.response, HttpStatus.ok, {
      'weekStart': _formatDateOnly(monday),
      'weekEnd': _formatDateOnly(sunday),
      'weekNumber': _isoWeekNumber(monday),
      'items': items,
    });
    return;
  }

  await _sendJson(request.response, HttpStatus.notFound, {
    'message': 'Không tìm thấy endpoint $method $path',
  });
}

void _addCorsHeaders(HttpResponse response) {
  response.headers.set('Access-Control-Allow-Origin', '*');
  response.headers.set('Access-Control-Allow-Methods', 'GET, POST, PUT, DELETE, OPTIONS');
  response.headers.set('Access-Control-Allow-Headers', 'Origin, Content-Type, Authorization');
}

String? _extractBearerToken(HttpRequest request) {
  final header = request.headers.value(HttpHeaders.authorizationHeader);
  if (header == null || !header.startsWith('Bearer ')) {
    return null;
  }
  final token = header.substring(7).trim();
  return token.isEmpty ? null : token;
}

Future<Map<String, dynamic>> _readJsonBody(HttpRequest request) async {
  final raw = await utf8.decoder.bind(request).join();
  if (raw.trim().isEmpty) return <String, dynamic>{};
  final decoded = jsonDecode(raw);
  if (decoded is Map<String, dynamic>) return decoded;
  return <String, dynamic>{};
}

Future<void> _sendJson(
  HttpResponse response,
  int statusCode,
  Map<String, dynamic> body,
) async {
  response.statusCode = statusCode;
  response.headers.contentType = ContentType.json;
  response.write(jsonEncode(body));
  await response.close();
}

DateTime _startOfWeek(DateTime date) {
  final normalized = DateTime(date.year, date.month, date.day);
  return normalized.subtract(Duration(days: normalized.weekday - DateTime.monday));
}

DateTime? _parseDateOnly(String? raw) {
  if (raw == null || raw.isEmpty) return null;
  final parts = raw.split('-');
  if (parts.length != 3) return null;
  final year = int.tryParse(parts[0]);
  final month = int.tryParse(parts[1]);
  final day = int.tryParse(parts[2]);
  if (year == null || month == null || day == null) return null;
  return DateTime(year, month, day);
}

String _formatDateOnly(DateTime date) {
  final y = date.year.toString().padLeft(4, '0');
  final m = date.month.toString().padLeft(2, '0');
  final d = date.day.toString().padLeft(2, '0');
  return '$y-$m-$d';
}

int _isoWeekNumber(DateTime date) {
  final thursday = date.add(Duration(days: 4 - date.weekday));
  final firstJan = DateTime(thursday.year, 1, 1);
  return ((thursday.difference(firstJan).inDays) ~/ 7) + 1;
}

class _StudentRecord {
  const _StudentRecord({
    required this.studentId,
    required this.password,
    required this.fullName,
    required this.className,
    required this.faculty,
    required this.email,
    required this.academicYear,
  });

  final String studentId;
  final String password;
  final String fullName;
  final String className;
  final String faculty;
  final String email;
  final String academicYear;

  Map<String, dynamic> toJson() => {
        'studentId': studentId,
        'fullName': fullName,
        'className': className,
        'faculty': faculty,
        'email': email,
        'academicYear': academicYear,
      };
}

class _Session {
  const _Session({
    required this.token,
    required this.student,
    required this.expiresAt,
  });

  final String token;
  final _StudentRecord student;
  final DateTime expiresAt;
}

class _MockDatabase {
  _MockDatabase() : news = _buildSeedNews();

  final Random _random = Random.secure();
  final Map<String, _Session> _sessions = {};
  final List<Map<String, dynamic>> news;
  final Map<String, List<Map<String, dynamic>>> _attendanceByStudent = {};
  final Map<String, List<Map<String, dynamic>>> _extraGradesByStudent = {};
  int _demoNewsCounter = 1;
  int _demoGradeCounter = 1;

  static const List<_StudentRecord> _students = [
    _StudentRecord(
      studentId: '2280600001',
      password: '123456',
      fullName: 'Nguyễn Minh Khôi',
      className: '22DTHA1',
      faculty: 'Khoa Công nghệ Thông tin',
      email: '2280600001@hutech.edu.vn',
      academicYear: '2022 – 2026',
    ),
    _StudentRecord(
      studentId: '2280600002',
      password: '123456',
      fullName: 'Trần Thị Ngọc Anh',
      className: '22DTHA2',
      faculty: 'Khoa Công nghệ Thông tin',
      email: '2280600002@hutech.edu.vn',
      academicYear: '2022 – 2026',
    ),
    _StudentRecord(
      studentId: '2280600003',
      password: '123456',
      fullName: 'Lê Hoàng Nam',
      className: '22DTHB1',
      faculty: 'Khoa Công nghệ Thông tin',
      email: '2280600003@hutech.edu.vn',
      academicYear: '2022 – 2026',
    ),
  ];

  _StudentRecord? authenticate(String studentId, String password) {
    for (final student in _students) {
      if (student.studentId == studentId && student.password == password) {
        return student;
      }
    }
    return null;
  }

  _Session createSession(_StudentRecord student) {
    final bytes = List<int>.generate(24, (_) => _random.nextInt(256));
    final token = 'ehutech_${base64UrlEncode(bytes)}';
    final session = _Session(
      token: token,
      student: student,
      expiresAt: DateTime.now().add(const Duration(hours: 4)),
    );
    _sessions[token] = session;
    return session;
  }

  _Session? validateToken(String token) {
    final session = _sessions[token];
    if (session == null) return null;
    if (DateTime.now().isAfter(session.expiresAt)) {
      _sessions.remove(token);
      return null;
    }
    return session;
  }

  void revokeToken(String token) {
    _sessions.remove(token);
  }

  Map<String, dynamic> publishDemoNews() {
    final now = DateTime.now();
    final id = 'news_live_${now.millisecondsSinceEpoch}';
    final n = _demoNewsCounter++;
    final item = <String, dynamic>{
      'id': id,
      'title': 'Thông báo mới #$n: Cập nhật lịch thi cuối kỳ và điểm danh QR toàn trường',
      'summary':
          'Phòng Đào tạo vừa cập nhật thông báo mới dành cho sinh viên. Chạm để xem chi tiết trên cổng thông tin.',
      'category': 'Thông báo mới',
      'imageUrl': 'https://picsum.photos/seed/hutech_live_$n/800/450',
      'articleUrl': 'https://daotao.hutech.edu.vn/',
      'publishedAt': now.toIso8601String(),
    };
    news.insert(0, item);
    return item;
  }

  /// Danh sách lịch thi mẫu (có môn thi trong 1-3 ngày tới để kích hoạt nhắc lịch thi).
  List<Map<String, dynamic>> getExams() {
    final today = DateTime.now();
    final base = DateTime(today.year, today.month, today.day);
    return [
      {
        'id': 'exam_01',
        'courseCode': 'CMP3025',
        'courseName': 'Lập trình trên thiết bị di động',
        'examDate': _formatDateOnly(base.add(const Duration(days: 1))),
        'startTime': '07:30',
        'durationMinutes': 90,
        'room': 'E3-04.02',
        'campus': 'Thu Duc Campus (Khu E)',
        'seatNumber': '18',
        'examType': 'Thực hành / Vấn đáp',
        'notes': 'Sinh viên mang theo thẻ sinh viên và laptop đã cài sẵn dự án.',
      },
      {
        'id': 'exam_02',
        'courseCode': 'CMP1074',
        'courseName': 'Cơ sở dữ liệu',
        'examDate': _formatDateOnly(base.add(const Duration(days: 3))),
        'startTime': '13:30',
        'durationMinutes': 75,
        'room': 'A2-05.01',
        'campus': 'Saigon Campus (Khu A)',
        'seatNumber': '24',
        'examType': 'Trắc nghiệm máy tính',
        'notes': 'Có mặt trước giờ thi 15 phút để làm thủ tục vào phòng máy.',
      },
      {
        'id': 'exam_03',
        'courseCode': 'ENG2012',
        'courseName': 'Tiếng Anh chuyên ngành CNTT',
        'examDate': _formatDateOnly(base.add(const Duration(days: 6))),
        'startTime': '09:30',
        'durationMinutes': 60,
        'room': 'B1-03.05',
        'campus': 'Saigon Campus (Khu B)',
        'seatNumber': '12',
        'examType': 'Tự luận & Đọc hiểu',
        'notes': 'Không được sử dụng tài liệu và thiết bị điện tử.',
      },
      {
        'id': 'exam_04',
        'courseCode': 'CMP3081',
        'courseName': 'Phân tích thiết kế hệ thống',
        'examDate': _formatDateOnly(base.add(const Duration(days: 10))),
        'startTime': '15:15',
        'durationMinutes': 90,
        'room': 'E1-02.04',
        'campus': 'Thu Duc Campus (Khu E)',
        'seatNumber': '09',
        'examType': 'Tự luận (được dùng tài liệu giấy)',
        'notes': 'Mang theo giấy vẽ sơ đồ UML và bút chì/thước kẻ.',
      },
      {
        'id': 'exam_05',
        'courseCode': 'CMP4012',
        'courseName': 'Kiểm thử phần mềm',
        'examDate': _formatDateOnly(base.subtract(const Duration(days: 4))),
        'startTime': '07:30',
        'durationMinutes': 75,
        'room': 'E2-01.03',
        'campus': 'Thu Duc Campus (Khu E)',
        'seatNumber': '31',
        'examType': 'Thực hành',
        'notes': 'Đã hoàn thành kỳ thi kết thúc học phần.',
      },
    ];
  }

  List<Map<String, dynamic>> getSampleQrCodes() {
    final todayStr = _formatDateOnly(DateTime.now());
    return [
      {
        'label': 'Lập trình di động (Hợp lệ)',
        'qrCode': 'EHUTECH|CMP3025|Lập trình trên thiết bị di động|E3-02.01|$todayStr|VALID',
        'isValid': true,
      },
      {
        'label': 'Phân tích thiết kế HT (Hợp lệ)',
        'qrCode': 'EHUTECH|CMP3081|Phân tích thiết kế hệ thống|E1-05.04|$todayStr|VALID',
        'isValid': true,
      },
      {
        'label': 'Cơ sở dữ liệu (Mã hết hạn)',
        'qrCode': 'EHUTECH|CMP1074|Cơ sở dữ liệu|A2-04.03|$todayStr|EXPIRED',
        'isValid': false,
      },
    ];
  }

  List<Map<String, dynamic>> getAttendanceRecords(String studentId) {
    final existing = _attendanceByStudent[studentId];
    if (existing != null) return List<Map<String, dynamic>>.from(existing);

    final now = DateTime.now();
    final seeded = <Map<String, dynamic>>[
      {
        'id': 'att_seed_1',
        'courseCode': 'CMP1074',
        'courseName': 'Cơ sở dữ liệu',
        'room': 'A2-04.03',
        'checkedInAt': now.subtract(const Duration(days: 2, hours: 3)).toIso8601String(),
        'status': 'Có mặt',
        'qrCode': 'EHUTECH|CMP1074|A2-04.03|VALID',
      },
      {
        'id': 'att_seed_2',
        'courseCode': 'ENG2012',
        'courseName': 'Tiếng Anh chuyên ngành',
        'room': 'B1-02.01',
        'checkedInAt': now.subtract(const Duration(days: 5, hours: 1)).toIso8601String(),
        'status': 'Có mặt',
        'qrCode': 'EHUTECH|ENG2012|B1-02.01|VALID',
      },
    ];
    _attendanceByStudent[studentId] = seeded;
    return List<Map<String, dynamic>>.from(seeded);
  }

  ({int statusCode, Map<String, dynamic> body}) checkInAttendance(
    String studentId,
    String qrCode,
  ) {
    if (qrCode.isEmpty || !qrCode.startsWith('EHUTECH|')) {
      return (
        statusCode: HttpStatus.badRequest,
        body: {
          'success': false,
          'message': 'Mã QR không hợp lệ hoặc không thuộc hệ thống điểm danh E-Hutech.',
        },
      );
    }

    final parts = qrCode.split('|');
    if (parts.length < 5) {
      return (
        statusCode: HttpStatus.badRequest,
        body: {
          'success': false,
          'message': 'Cấu trúc mã QR điểm danh không đúng định dạng.',
        },
      );
    }

    final courseCode = parts[1];
    final courseName = parts.length >= 6 ? parts[2] : 'Môn học $courseCode';
    final room = parts.length >= 6 ? parts[3] : parts[2];
    final stateFlag = parts.last.toUpperCase();

    if (stateFlag == 'EXPIRED') {
      return (
        statusCode: HttpStatus.badRequest,
        body: {
          'success': false,
          'message': 'Điểm danh thất bại: Mã QR môn $courseName đã hết hiệu lực.',
        },
      );
    }

    final list = _attendanceByStudent.putIfAbsent(
      studentId,
      () => getAttendanceRecords(studentId),
    );
    final todayStr = _formatDateOnly(DateTime.now());
    final alreadyChecked = list.any((item) {
      final ts = (item['checkedInAt'] ?? '').toString();
      return item['courseCode'] == courseCode && ts.startsWith(todayStr);
    });

    if (alreadyChecked) {
      return (
        statusCode: HttpStatus.conflict,
        body: {
          'success': false,
          'message': 'Bạn đã điểm danh môn $courseName trong hôm nay rồi.',
        },
      );
    }

    final record = <String, dynamic>{
      'id': 'att_${DateTime.now().millisecondsSinceEpoch}',
      'courseCode': courseCode,
      'courseName': courseName,
      'room': room,
      'checkedInAt': DateTime.now().toIso8601String(),
      'status': 'Có mặt',
      'qrCode': qrCode,
    };
    list.insert(0, record);

    return (
      statusCode: HttpStatus.ok,
      body: {
        'success': true,
        'message': 'Điểm danh thành công môn $courseName (Phòng $room).',
        'record': record,
      },
    );
  }

  List<Map<String, dynamic>> getGrades(String studentId) {
    final now = DateTime.now();
    final extras = _extraGradesByStudent[studentId] ?? const <Map<String, dynamic>>[];

    final hk1Courses = <Map<String, dynamic>>[
      ...extras,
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
        'publishedAt': now.subtract(const Duration(hours: 3)).toIso8601String(),
      },
      {
        'id': 'gr_102',
        'courseCode': 'CMP3044',
        'courseName': 'An toàn và Bảo mật ứng dụng',
        'credits': 3,
        'processScore': 8.5,
        'finalScore': 8.0,
        'totalScore': 8.2,
        'gpa4': 3.5,
        'letterGrade': 'B+',
        'isNew': false,
        'publishedAt': now.subtract(const Duration(days: 5)).toIso8601String(),
      },
      {
        'id': 'gr_103',
        'courseCode': 'CMP3090',
        'courseName': 'Thực hành Lập trình di động',
        'credits': 1,
        'processScore': 9.5,
        'finalScore': 9.0,
        'totalScore': 9.3,
        'gpa4': 4.0,
        'letterGrade': 'A',
        'isNew': false,
        'publishedAt': now.subtract(const Duration(days: 8)).toIso8601String(),
      },
    ];

    final hk2PrevCourses = <Map<String, dynamic>>[
      {
        'id': 'gr_201',
        'courseCode': 'CMP2015',
        'courseName': 'Lập trình hướng đối tượng',
        'credits': 3,
        'processScore': 8.5,
        'finalScore': 8.5,
        'totalScore': 8.5,
        'gpa4': 4.0,
        'letterGrade': 'A',
        'isNew': false,
        'publishedAt': now.subtract(const Duration(days: 120)).toIso8601String(),
      },
      {
        'id': 'gr_202',
        'courseCode': 'CMP2020',
        'courseName': 'Cấu trúc dữ liệu và giải thuật',
        'credits': 3,
        'processScore': 8.0,
        'finalScore': 7.5,
        'totalScore': 7.7,
        'gpa4': 3.0,
        'letterGrade': 'B',
        'isNew': false,
        'publishedAt': now.subtract(const Duration(days: 125)).toIso8601String(),
      },
      {
        'id': 'gr_203',
        'courseCode': 'CMP2042',
        'courseName': 'Mạng máy tính',
        'credits': 3,
        'processScore': 8.2,
        'finalScore': 8.0,
        'totalScore': 8.1,
        'gpa4': 3.5,
        'letterGrade': 'B+',
        'isNew': false,
        'publishedAt': now.subtract(const Duration(days: 130)).toIso8601String(),
      },
    ];

    return [
      {
        'semesterId': '2026_1',
        'semesterName': 'Học kỳ 1 · 2026 – 2027',
        'courses': hk1Courses,
      },
      {
        'semesterId': '2025_2',
        'semesterName': 'Học kỳ 2 · 2025 – 2026',
        'courses': hk2PrevCourses,
      },
    ];
  }

  Map<String, dynamic> publishDemoGrade(String studentId) {
    final now = DateTime.now();
    final idx = _demoGradeCounter++;
    final grade = <String, dynamic>{
      'id': 'gr_live_${now.millisecondsSinceEpoch}',
      'courseCode': idx == 1 ? 'CMP3025' : 'CMP30${80 + idx}',
      'courseName': idx == 1
          ? 'Lập trình trên thiết bị di động'
          : 'Chuyên đề Công nghệ phần mềm #$idx',
      'credits': 3,
      'processScore': 9.5,
      'finalScore': 9.0,
      'totalScore': 9.2,
      'gpa4': 4.0,
      'letterGrade': 'A',
      'isNew': true,
      'publishedAt': now.toIso8601String(),
    };
    _extraGradesByStudent.putIfAbsent(studentId, () => []).insert(0, grade);
    return grade;
  }

  /// Sinh 24 tin tức mẫu HUTECH (đảm bảo > 20 tin để kiểm thử phân trang nhiều trang).
  static List<Map<String, dynamic>> _buildSeedNews() {
    final now = DateTime.now();
    const rawItems = [
      (
        title: 'Giải thưởng Kiến trúc Quốc tế AMP: Sinh viên HUTECH ghi dấu ấn',
        category: 'Thành tích',
        summary: 'Đồ án sáng tạo của sinh viên HUTECH được vinh danh tại giải thưởng quốc tế.',
        imageUrl: 'https://picsum.photos/seed/hutech01/800/450',
        articleUrl: 'https://www.hutech.edu.vn/homepage/tin-tuc/tin-hutech',
      ),
      (
        title: 'HUTECH xuất sắc giành giải thưởng quốc tế về đổi mới sáng tạo',
        category: 'Tin nổi bật',
        summary: 'Đội tuyển nghiên cứu khoa học sinh viên đạt giải cao tại diễn đàn công nghệ khu vực.',
        imageUrl: 'https://picsum.photos/seed/hutech02/800/450',
        articleUrl: 'https://www.hutech.edu.vn/homepage/tin-tuc/tin-hutech',
      ),
      (
        title: 'Sinh viên HUTECH nhận học bổng doanh nghiệp học kỳ mới',
        category: 'Học bổng',
        summary: 'Hơn 150 suất học bổng khuyến khích học tập đã được trao tặng cho sinh viên tiêu biểu.',
        imageUrl: 'https://picsum.photos/seed/hutech03/800/450',
        articleUrl: 'https://www.hutech.edu.vn/tuyensinh/thong-tin-tuyen-sinh/chinh-sach-hoc-bong',
      ),
      (
        title: 'Hợp tác với doanh nghiệp Nhật Bản mở rộng cơ hội thực tập CNTT',
        category: 'Hợp tác',
        summary: 'Chương trình thực tập hưởng lương dành cho sinh viên năm 3 và năm 4 khối Công nghệ.',
        imageUrl: 'https://picsum.photos/seed/hutech04/800/450',
        articleUrl: 'https://www.hutech.edu.vn/qhdn',
      ),
      (
        title: 'Thông báo kế hoạch đăng ký học phần học kỳ 2 năm học mới',
        category: 'Đào tạo',
        summary: 'Phòng Đào tạo công bố lịch mở cổng đăng ký môn học theo từng khóa trên hệ thống.',
        // Ảnh cố tình lỗi để minh họa khung ảnh lỗi (errorBuilder) khi kiểm thử
        imageUrl: 'https://invalid.hutech.local/broken-thumbnail-demo.jpg',
        articleUrl: 'https://daotao.hutech.edu.vn/',
      ),
      (
        title: 'HUTECH IT Got Talent: Sân chơi học thuật lớn nhất của Khoa CNTT',
        category: 'Sự kiện',
        summary: 'Vòng chung kết quy tụ hơn 40 sản phẩm ứng dụng di động, AI và IoT của sinh viên.',
        imageUrl: 'https://picsum.photos/seed/hutech06/800/450',
        articleUrl: 'https://www.hutech.edu.vn/khoacntt',
      ),
      (
        title: 'Ngày hội việc làm HUTECH Career Day kết nối hơn 80 doanh nghiệp',
        category: 'Việc làm',
        summary: 'Hàng nghìn vị trí thực tập và nhân sự chính thức chờ đón sinh viên tại cơ sở E.',
        imageUrl: 'https://picsum.photos/seed/hutech07/800/450',
        articleUrl: 'https://www.hutech.edu.vn/qhdn',
      ),
      (
        title: 'Hướng dẫn cập nhật hồ sơ sinh viên và lịch thi cuối kỳ trực tuyến',
        category: 'Thông báo',
        summary: 'Sinh viên kiểm tra thông tin phòng thi và số báo danh trước ngày thi ít nhất 5 ngày.',
        imageUrl: 'https://picsum.photos/seed/hutech08/800/450',
        articleUrl: 'https://sinhvien.hutech.edu.vn/',
      ),
      (
        title: 'Hội thảo chuyên đề Xây dựng ứng dụng di động đa nền tảng với Flutter',
        category: 'Học thuật',
        summary: 'Các chuyên gia chia sẻ kinh nghiệm tối ưu hiệu năng và kiến trúc Clean Architecture.',
        imageUrl: 'https://picsum.photos/seed/hutech09/800/450',
        articleUrl: 'https://www.hutech.edu.vn/khoacntt',
      ),
      (
        title: 'Ra mắt không gian sáng tạo và phòng lab AI mới tại Thu Duc Campus',
        category: 'Cơ sở vật chất',
        summary: 'Hệ thống phòng thực hành hiện đại phục vụ nghiên cứu trí tuệ nhân tạo và dữ liệu lớn.',
        imageUrl: 'https://picsum.photos/seed/hutech10/800/450',
        articleUrl: 'https://www.hutech.edu.vn/homepage/gioi-thieu/co-so-vat-chat',
      ),
      (
        title: 'Lịch nghỉ lễ và kế hoạch học bù các học phần lý thuyết',
        category: 'Đào tạo',
        summary: 'Các lớp học phần trùng ngày nghỉ lễ sẽ được sắp xếp học bù theo thông báo giảng viên.',
        imageUrl: 'https://picsum.photos/seed/hutech11/800/450',
        articleUrl: 'https://www.hutech.edu.vn/daotao',
      ),
      (
        title: 'Cuộc thi An toàn thông tin sinh viên: Đội HUTECH lọt vào top đầu',
        category: 'Thành tích',
        summary: 'Nhóm sinh viên chuyên ngành An ninh mạng xuất sắc vượt qua vòng loại quốc gia.',
        imageUrl: 'https://picsum.photos/seed/hutech12/800/450',
        articleUrl: 'https://www.hutech.edu.vn/khoacntt',
      ),
      (
        title: 'Thông báo nộp học phí trực tuyến qua cổng thanh toán ngân hàng',
        category: 'Tài chính',
        summary: 'Hướng dẫn tra cứu công nợ và xác nhận biên lai điện tử ngay trên cổng sinh viên.',
        imageUrl: 'https://picsum.photos/seed/hutech13/800/450',
        articleUrl: 'https://hocphi.hutech.edu.vn/',
      ),
      (
        title: 'Chiến dịch Mùa hè xanh HUTECH lan tỏa năng lượng tích cực cộng đồng',
        category: 'Đoàn - Hội',
        summary: 'Hơn 500 chiến sĩ tình nguyện tham gia các công trình số hóa và hỗ trợ địa phương.',
        imageUrl: 'https://picsum.photos/seed/hutech14/800/450',
        articleUrl: 'https://doanhoihutech.vn/',
      ),
      (
        title: 'Workshop Kỹ năng viết CV công nghệ và phỏng vấn thực chiến',
        category: 'Kỹ năng',
        summary: 'Chuyên gia tuyển dụng góp ý trực tiếp hồ sơ và mô phỏng phỏng vấn kỹ thuật.',
        imageUrl: 'https://picsum.photos/seed/hutech15/800/450',
        articleUrl: 'https://www.hutech.edu.vn/qhdn',
      ),
      (
        title: 'Thư viện HUTECH bổ sung hơn 2.000 đầu sách số chuyên ngành CNTT',
        category: 'Thư viện',
        summary: 'Sinh viên có thể truy cập kho tài liệu học thuật miễn phí bằng tài khoản trường.',
        imageUrl: 'https://picsum.photos/seed/hutech16/800/450',
        articleUrl: 'https://lib.hutech.edu.vn/',
      ),
      (
        title: 'Đăng ký xét danh hiệu Sinh viên 5 tốt cấp Trường năm học mới',
        category: 'Đoàn - Hội',
        summary: 'Cổng nộp hồ sơ trực tuyến mở đến hết cuối tháng dành cho toàn thể sinh viên.',
        imageUrl: 'https://picsum.photos/seed/hutech17/800/450',
        articleUrl: 'https://doanhoihutech.vn/',
      ),
      (
        title: 'Chương trình trao đổi sinh viên quốc tế tại Hàn Quốc và Đài Loan',
        category: 'Quốc tế',
        summary: 'Cơ hội trải nghiệm một học kỳ quốc tế với nhiều chính sách hỗ trợ học phí.',
        imageUrl: 'https://picsum.photos/seed/hutech18/800/450',
        articleUrl: 'https://www.hutech.edu.vn/viendtqt',
      ),
      (
        title: 'Hướng dẫn đăng ký làm đồ án chuyên ngành và khóa luận tốt nghiệp',
        category: 'Đào tạo',
        summary: 'Sinh viên cần hoàn tất đăng ký đề tài và giảng viên hướng dẫn đúng thời hạn quy định.',
        imageUrl: 'https://picsum.photos/seed/hutech19/800/450',
        articleUrl: 'https://www.hutech.edu.vn/daotao',
      ),
      (
        title: 'Giải thể thao sinh viên HUTECH Games khởi tranh sôi động',
        category: 'Hoạt động',
        summary: 'Hơn 12 bộ môn thi đấu thu hút đông đảo vận động viên đến từ các Khoa, Viện.',
        imageUrl: 'https://picsum.photos/seed/hutech20/800/450',
        articleUrl: 'https://www.hutech.edu.vn/homepage/tin-tuc/hoat-dong-sinh-vien',
      ),
      (
        title: 'Cập nhật lịch kiểm tra chuẩn đầu ra Tiếng Anh định kỳ tháng này',
        category: 'Khảo thí',
        summary: 'Sinh viên đăng ký dự thi trực tuyến và mang theo thẻ sinh viên khi vào phòng thi.',
        imageUrl: 'https://picsum.photos/seed/hutech21/800/450',
        articleUrl: 'https://daotao.hutech.edu.vn/',
      ),
      (
        title: 'Câu lạc bộ Lập trình HUTECH mở đợt tuyển thành viên học kỳ mới',
        category: 'Câu lạc bộ',
        summary: 'Môi trường rèn luyện thuật toán, Mobile, Web và tham gia các giải Hackathon.',
        imageUrl: 'https://picsum.photos/seed/hutech22/800/450',
        articleUrl: 'https://www.hutech.edu.vn/khoacntt',
      ),
      (
        title: 'Tọa đàm Khởi nghiệp công nghệ từ ý tưởng đồ án môn học',
        category: 'Khởi nghiệp',
        summary: 'Gặp gỡ cựu sinh viên thành công và các quỹ ươm tạo khởi nghiệp trẻ.',
        imageUrl: 'https://picsum.photos/seed/hutech23/800/450',
        articleUrl: 'https://www.hutech.edu.vn/homepage/tin-tuc/hoat-dong-sinh-vien',
      ),
      (
        title: 'Thông báo lịch cấp phát thẻ bảo hiểm y tế sinh viên năm học mới',
        category: 'Công tác SV',
        summary: 'Sinh viên xem hướng dẫn tích hợp thẻ BHYT trên ứng dụng VssID và nhận hỗ trợ tại phòng CTSV.',
        imageUrl: 'https://picsum.photos/seed/hutech24/800/450',
        articleUrl: 'https://www.hutech.edu.vn/phongctsv',
      ),
    ];

    return List<Map<String, dynamic>>.generate(rawItems.length, (index) {
      final item = rawItems[index];
      final publishedDate = now.subtract(Duration(days: index, hours: index * 2));
      return {
        'id': 'news_${(index + 1).toString().padLeft(3, '0')}',
        'title': item.title,
        'summary': item.summary,
        'category': item.category,
        'imageUrl': item.imageUrl,
        'articleUrl': item.articleUrl,
        'publishedAt': publishedDate.toIso8601String(),
      };
    });
  }

  /// Trả về thời khóa biểu mẫu cho 3 tuần (tuần trước, tuần hiện tại, tuần sau).
  List<Map<String, dynamic>> getScheduleForWeek(DateTime monday) {
    final currentMonday = _startOfWeek(DateTime.now());
    final weekOffset = monday.difference(currentMonday).inDays ~/ 7;

    // Chỉ có dữ liệu lịch học cho 3 tuần: tuần trước (-1), tuần này (0), tuần sau (+1)
    if (weekOffset < -1 || weekOffset > 1) {
      return [];
    }

    // Luôn giữ Thứ Tư trống lịch để dễ thấy nhãn "Thứ Tư: không có lịch",
    // trừ trường hợp hôm nay đúng là Thứ Tư thì để Thứ Năm trống lịch để tab "Hôm nay" vẫn có môn học.
    final todayWeekday = DateTime.now().weekday;
    final emptyWeekday = todayWeekday == DateTime.wednesday ? DateTime.thursday : DateTime.wednesday;

    List<_CourseTemplate> templatesForOffset(int offset) {
      if (offset == -1) {
        return const [
          _CourseTemplate(
            weekday: DateTime.monday,
            code: 'CMP3025',
            name: 'Lập trình trên thiết bị di động',
            room: 'E3-02.01',
            campus: 'Thu Duc Campus (Khu E)',
            lecturer: 'Nguyễn Huy Cường',
            startPeriod: 1,
            endPeriod: 3,
            credits: 3,
            classGroup: '22DTHA1',
            notes: 'Ôn tập kiến trúc Flutter Widget và quản lý State.',
          ),
          _CourseTemplate(
            weekday: DateTime.tuesday,
            code: 'CMP1074',
            name: 'Cơ sở dữ liệu nâng cao',
            room: 'A2-04.03',
            campus: 'Saigon Campus (Khu A)',
            lecturer: 'Trần Văn Hùng',
            startPeriod: 7,
            endPeriod: 9,
            credits: 3,
            classGroup: '22DTHA1',
            notes: 'Thực hành tối ưu câu truy vấn SQL và chỉ mục.',
          ),
          _CourseTemplate(
            weekday: DateTime.thursday,
            code: 'ENG2012',
            name: 'Tiếng Anh chuyên ngành CNTT',
            room: 'B1-02.01',
            campus: 'Saigon Campus (Khu B)',
            lecturer: 'Lê Thị Thu Hà',
            startPeriod: 10,
            endPeriod: 12,
            credits: 3,
            classGroup: '22DTHA1',
            notes: 'Thuyết trình nhóm chủ đề Mobile Architecture.',
          ),
          _CourseTemplate(
            weekday: DateTime.friday,
            code: 'CMP3081',
            name: 'Phân tích thiết kế hệ thống',
            room: 'E1-05.04',
            campus: 'Thu Duc Campus (Khu E)',
            lecturer: 'Phạm Quốc Bảo',
            startPeriod: 4,
            endPeriod: 6,
            credits: 3,
            classGroup: '22DTHA1',
            notes: 'Vẽ biểu đồ Sequence và Use Case chi tiết.',
          ),
          _CourseTemplate(
            weekday: DateTime.saturday,
            code: 'CMP3090',
            name: 'Thực hành Phát triển ứng dụng di động',
            room: 'E2-03.05',
            campus: 'Thu Duc Campus (Khu E)',
            lecturer: 'Nguyễn Huy Cường',
            startPeriod: 7,
            endPeriod: 9,
            credits: 1,
            classGroup: '22DTHA1-N1',
            notes: 'Thực hành kết nối REST API và xác thực Token.',
          ),
        ];
      }

      if (offset == 1) {
        return const [
          _CourseTemplate(
            weekday: DateTime.monday,
            code: 'CMP3025',
            name: 'Lập trình trên thiết bị di động',
            room: 'E3-02.01',
            campus: 'Thu Duc Campus (Khu E)',
            lecturer: 'Nguyễn Huy Cường',
            startPeriod: 1,
            endPeriod: 3,
            credits: 3,
            classGroup: '22DTHA1',
            notes: 'Báo cáo đồ án E-Hutech và kiểm thử ngoại tuyến.',
          ),
          _CourseTemplate(
            weekday: DateTime.tuesday,
            code: 'CMP1074',
            name: 'Cơ sở dữ liệu',
            room: 'A2-04.03',
            campus: 'Saigon Campus (Khu A)',
            lecturer: 'Trần Văn Hùng',
            startPeriod: 7,
            endPeriod: 9,
            credits: 3,
            classGroup: '22DTHA1',
            notes: 'Kiểm tra giữa kỳ tại phòng máy.',
          ),
          _CourseTemplate(
            weekday: DateTime.thursday,
            code: 'CMP4012',
            name: 'Kiểm thử phần mềm',
            room: 'E1-04.02',
            campus: 'Thu Duc Campus (Khu E)',
            lecturer: 'Đỗ Minh Tuấn',
            startPeriod: 1,
            endPeriod: 3,
            credits: 3,
            classGroup: '22DTHA1',
            notes: 'Viết Unit Test và Widget Test cho ứng dụng Flutter.',
          ),
          _CourseTemplate(
            weekday: DateTime.friday,
            code: 'CMP3081',
            name: 'Phân tích thiết kế hệ thống',
            room: 'E1-05.04',
            campus: 'Thu Duc Campus (Khu E)',
            lecturer: 'Phạm Quốc Bảo',
            startPeriod: 7,
            endPeriod: 9,
            credits: 3,
            classGroup: '22DTHA1',
            notes: 'Thiết kế kiến trúc phân lớp và đặc tả API.',
          ),
          _CourseTemplate(
            weekday: DateTime.saturday,
            code: 'ENG2012',
            name: 'Tiếng Anh chuyên ngành',
            room: 'B1-02.01',
            campus: 'Saigon Campus (Khu B)',
            lecturer: 'Lê Thị Thu Hà',
            startPeriod: 4,
            endPeriod: 6,
            credits: 3,
            classGroup: '22DTHA1',
            notes: 'Đọc hiểu tài liệu kỹ thuật và viết báo cáo.',
          ),
        ];
      }

      // Tuần hiện tại (offset == 0): bố trí nhiều khung tiết trong ngày để dễ quan sát trạng thái "Đang học"
      final activeDay1 = DateTime.monday;
      final activeDay2 = DateTime.tuesday;
      final activeDay3 = emptyWeekday == DateTime.wednesday ? DateTime.thursday : DateTime.wednesday;

      return [
        _CourseTemplate(
          weekday: activeDay1,
          code: 'CMP3025',
          name: 'Lập trình trên thiết bị di động',
          room: 'E3-02.01',
          campus: 'Thu Duc Campus (Khu E)',
          lecturer: 'Nguyễn Huy Cường',
          startPeriod: 1,
          endPeriod: 3,
          credits: 3,
          classGroup: '22DTHA1',
          notes: 'Thực hành REST API, Token Authentication và SQLite Cache.',
        ),
        _CourseTemplate(
          weekday: activeDay1,
          code: 'CMP3090',
          name: 'Thực hành Lập trình di động',
          room: 'E2-03.05',
          campus: 'Thu Duc Campus (Khu E)',
          lecturer: 'Nguyễn Huy Cường',
          startPeriod: 7,
          endPeriod: 9,
          credits: 1,
          classGroup: '22DTHA1-N1',
          notes: 'Xây dựng màn hình Thời khóa biểu và làm nổi bật môn đang học.',
        ),
        _CourseTemplate(
          weekday: activeDay2,
          code: 'CMP1074',
          name: 'Cơ sở dữ liệu',
          room: 'A2-04.03',
          campus: 'Saigon Campus (Khu A)',
          lecturer: 'Trần Văn Hùng',
          startPeriod: 7,
          endPeriod: 9,
          credits: 3,
          classGroup: '22DTHA1',
          notes: 'Thiết kế lược đồ quan hệ và chuẩn hóa dữ liệu 3NF.',
        ),
        _CourseTemplate(
          weekday: activeDay2,
          code: 'ENG2012',
          name: 'Tiếng Anh chuyên ngành',
          room: 'B1-02.01',
          campus: 'Saigon Campus (Khu B)',
          lecturer: 'Lê Thị Thu Hà',
          startPeriod: 10,
          endPeriod: 12,
          credits: 3,
          classGroup: '22DTHA1',
          notes: 'Từ vựng và kỹ năng đọc hiểu tài liệu công nghệ.',
        ),
        _CourseTemplate(
          weekday: activeDay3,
          code: 'CMP3081',
          name: 'Phân tích thiết kế hệ thống',
          room: 'E1-05.04',
          campus: 'Thu Duc Campus (Khu E)',
          lecturer: 'Phạm Quốc Bảo',
          startPeriod: 4,
          endPeriod: 6,
          credits: 3,
          classGroup: '22DTHA1',
          notes: 'Kiến trúc đa tầng và mô hình Repository.',
        ),
        const _CourseTemplate(
          weekday: DateTime.friday,
          code: 'CMP4012',
          name: 'Kiểm thử phần mềm',
          room: 'E1-04.02',
          campus: 'Thu Duc Campus (Khu E)',
          lecturer: 'Đỗ Minh Tuấn',
          startPeriod: 1,
          endPeriod: 3,
          credits: 3,
          classGroup: '22DTHA1',
          notes: 'Kiểm thử tự động trên thiết bị di động.',
        ),
        const _CourseTemplate(
          weekday: DateTime.friday,
          code: 'CMP3025',
          name: 'Lập trình trên thiết bị di động (Chuyên đề)',
          room: 'E3-02.01',
          campus: 'Thu Duc Campus (Khu E)',
          lecturer: 'Nguyễn Huy Cường',
          startPeriod: 13,
          endPeriod: 15,
          credits: 3,
          classGroup: '22DTHA1',
          notes: 'Hỏi đáp bài tập E-Hutech và tối ưu UI/UX.',
        ),
        const _CourseTemplate(
          weekday: DateTime.saturday,
          code: 'CMP3044',
          name: 'An toàn và Bảo mật ứng dụng',
          room: 'A1-03.02',
          campus: 'Saigon Campus (Khu A)',
          lecturer: 'Võ Thành Trung',
          startPeriod: 7,
          endPeriod: 9,
          credits: 3,
          classGroup: '22DTHA1',
          notes: 'Lưu trữ token an toàn với Keychain / Keystore.',
        ),
      ];
    }

    final templates = templatesForOffset(weekOffset);
    final result = <Map<String, dynamic>>[];

    for (var i = 0; i < templates.length; i++) {
      final t = templates[i];
      if (t.weekday == emptyWeekday) continue;
      final courseDate = monday.add(Duration(days: t.weekday - DateTime.monday));
      result.add({
        'id': 'sch_${weekOffset + 2}_${t.weekday}_${t.startPeriod}_$i',
        'courseCode': t.code,
        'courseName': t.name,
        'room': t.room,
        'campus': t.campus,
        'lecturer': t.lecturer,
        'date': _formatDateOnly(courseDate),
        'startPeriod': t.startPeriod,
        'endPeriod': t.endPeriod,
        'credits': t.credits,
        'classGroup': t.classGroup,
        'notes': t.notes,
      });
    }

    // Nếu hôm nay nằm trong tuần hiện tại (thứ 2..7) và chưa có môn nào rơi vào khung giờ hiện tại,
    // đảm bảo ngày hôm nay có ít nhất 1 buổi học phù hợp giờ học để demo trực quan.
    if (weekOffset == 0 && todayWeekday != DateTime.sunday && todayWeekday != emptyWeekday) {
      final todayStr = _formatDateOnly(DateTime.now());
      final hasToday = result.any((e) => e['date'] == todayStr);
      if (!hasToday) {
        result.add({
          'id': 'sch_today_extra',
          'courseCode': 'CMP3025',
          'courseName': 'Lập trình trên thiết bị di động',
          'room': 'E3-02.01',
          'campus': 'Thu Duc Campus (Khu E)',
          'lecturer': 'Nguyễn Huy Cường',
          'date': todayStr,
          'startPeriod': 7,
          'endPeriod': 9,
          'credits': 3,
          'classGroup': '22DTHA1',
          'notes': 'Thực hành bài tập E-Hutech: Cổng thông tin sinh viên.',
        });
      }
    }

    result.sort((a, b) {
      final dateCompare = (a['date'] as String).compareTo(b['date'] as String);
      if (dateCompare != 0) return dateCompare;
      return (a['startPeriod'] as int).compareTo(b['startPeriod'] as int);
    });
    return result;
  }
}

class _CourseTemplate {
  const _CourseTemplate({
    required this.weekday,
    required this.code,
    required this.name,
    required this.room,
    required this.campus,
    required this.lecturer,
    required this.startPeriod,
    required this.endPeriod,
    required this.credits,
    required this.classGroup,
    required this.notes,
  });

  final int weekday;
  final String code;
  final String name;
  final String room;
  final String campus;
  final String lecturer;
  final int startPeriod;
  final int endPeriod;
  final int credits;
  final String classGroup;
  final String notes;
}
