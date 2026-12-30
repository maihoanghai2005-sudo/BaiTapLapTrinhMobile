import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';

import '../../core/network/api_client.dart';
import '../../core/storage/secure_token_storage.dart';
import '../../core/utils/date_formatter.dart';
import '../models/attendance_record.dart';
import '../models/exam_schedule.dart';
import '../models/grade_record.dart';
import '../models/news_article.dart';
import '../models/schedule_item.dart';
import '../models/student.dart';
import 'firestore_seed_data.dart';

/// Tầng truy cập dữ liệu trực tiếp trên **Firebase Cloud Firestore**.
/// Quản lý 7 collections trên Firebase Console:
/// - `students`: hồ sơ sinh viên
/// - `sessions`: phiên token đăng nhập (hỗ trợ kiểm tra & thu hồi 401)
/// - `news`: danh sách tin tức phân trang (24 tin mẫu)
/// - `schedules`: thời khóa biểu 3 tuần
/// - `exams`: lịch thi
/// - `attendance`: lịch sử điểm danh QR (ghi realtime khi sinh viên quét QR)
/// - `grades`: bảng điểm theo học kỳ
class FirestoreDataSource {
  FirestoreDataSource({
    required this._firestore,
    required this._tokenStorage,
    this.onUnauthorized,
  });

  final FirebaseFirestore _firestore;
  final TokenStorage _tokenStorage;
  void Function(String message)? onUnauthorized;

  final Random _random = Random.secure();
  bool _seededOnce = false;
  int _liveNewsCounter = 1;
  int _liveGradeCounter = 1;

  static const _studentsCol = 'students';
  static const _sessionsCol = 'sessions';
  static const _newsCol = 'news';
  static const _schedulesCol = 'schedules';
  static const _examsCol = 'exams';
  static const _attendanceCol = 'attendance';
  static const _gradesCol = 'grades';

  Future<T> _guardFirestore<T>(Future<T> Function() action) async {
    try {
      return await action().timeout(const Duration(seconds: 10));
    } on UnauthorizedException {
      rethrow;
    } on ApiException {
      rethrow;
    } on TimeoutException {
      throw const NetworkException('Hết thời gian kết nối tới Firebase.');
    } on FirebaseException catch (e) {
      if (e.code == 'unavailable' || e.code == 'deadline-exceeded') {
        throw const NetworkException('Không có kết nối mạng tới Firebase.');
      }
      if (e.code == 'permission-denied') {
        throw const ApiException(
          'Firebase từ chối quyền truy cập. Hãy bật chế độ Test mode trong Firestore Rules.',
        );
      }
      throw ApiException('Lỗi Firebase (${e.code}): ${e.message ?? e.code}');
    }
  }

  /// Tự động khởi tạo dữ liệu mẫu lên Cloud Firestore nếu các collection còn trống.
  Future<void> ensureSeeded({bool force = false}) async {
    if (_seededOnce && !force) return;

    await _guardFirestore(() async {
      final studentsSnap =
          await _firestore.collection(_studentsCol).limit(1).get();
      if (studentsSnap.docs.isEmpty || force) {
        final batch = _firestore.batch();
        for (final student in FirestoreSeedData.buildStudents()) {
          batch.set(
            _firestore.collection(_studentsCol).doc(student['studentId'] as String),
            student,
          );
        }
        await batch.commit();
      }

      final newsSnap = await _firestore.collection(_newsCol).limit(1).get();
      if (newsSnap.docs.isEmpty || force) {
        final batch = _firestore.batch();
        for (final item in FirestoreSeedData.buildNews()) {
          batch.set(
            _firestore.collection(_newsCol).doc(item['id'] as String),
            item,
          );
        }
        await batch.commit();
      }

      final schedulesSnap =
          await _firestore.collection(_schedulesCol).limit(1).get();
      if (schedulesSnap.docs.isEmpty || force) {
        final batch = _firestore.batch();
        for (final item in FirestoreSeedData.buildThreeWeekSchedules()) {
          batch.set(
            _firestore.collection(_schedulesCol).doc(item['id'] as String),
            item,
          );
        }
        await batch.commit();
      }

      final examsSnap = await _firestore.collection(_examsCol).limit(1).get();
      if (examsSnap.docs.isEmpty || force) {
        final batch = _firestore.batch();
        for (final item in FirestoreSeedData.buildExams()) {
          batch.set(
            _firestore.collection(_examsCol).doc(item['id'] as String),
            item,
          );
        }
        await batch.commit();
      }

      final gradesSnap = await _firestore.collection(_gradesCol).limit(1).get();
      if (gradesSnap.docs.isEmpty || force) {
        final batch = _firestore.batch();
        for (final student in FirestoreSeedData.buildStudents()) {
          final sid = student['studentId'] as String;
          for (final g in FirestoreSeedData.buildInitialGrades(sid)) {
            batch.set(
              _firestore.collection(_gradesCol).doc(g['id'] as String),
              g,
            );
          }
        }
        await batch.commit();
      }

      final attSnap =
          await _firestore.collection(_attendanceCol).limit(1).get();
      if (attSnap.docs.isEmpty || force) {
        final batch = _firestore.batch();
        for (final student in FirestoreSeedData.buildStudents()) {
          final sid = student['studentId'] as String;
          for (final a in FirestoreSeedData.buildInitialAttendance(sid)) {
            batch.set(
              _firestore.collection(_attendanceCol).doc(a['id'] as String),
              a,
            );
          }
        }
        await batch.commit();
      }
    });

    _seededOnce = true;
  }

  /// Kiểm tra token phiên lưu trong `flutter_secure_storage` với collection `sessions`.
  /// Nếu hết hạn hoặc đã bị thu hồi -> tự động xử lý 401 tập trung.
  Future<String> _requireActiveStudentId() async {
    final token = await _tokenStorage.readToken();
    if (token == null || token.isEmpty) {
      await _triggerUnauthorized();
    }

    final doc = await _guardFirestore(
      () => _firestore.collection(_sessionsCol).doc(token).get(),
    );
    if (!doc.exists) {
      await _triggerUnauthorized();
    }

    final data = doc.data()!;
    final expiresAt = DateTime.tryParse((data['expiresAt'] ?? '').toString());
    if (expiresAt != null && DateTime.now().isAfter(expiresAt)) {
      await _firestore.collection(_sessionsCol).doc(token).delete();
      await _triggerUnauthorized();
    }

    return (data['studentId'] ?? '').toString();
  }

  Future<Never> _triggerUnauthorized() async {
    const expiredMsg = 'Phiên đăng nhập đã hết hạn, vui lòng đăng nhập lại';
    await _tokenStorage.clearSession();
    onUnauthorized?.call(expiredMsg);
    throw const UnauthorizedException(expiredMsg);
  }

  // ==================== AUTH ====================

  Future<({String token, Student student})> login({
    required String studentId,
    required String password,
  }) async {
    await ensureSeeded();

    return _guardFirestore(() async {
      final doc = await _firestore
          .collection(_studentsCol)
          .doc(studentId.trim())
          .get();

      if (!doc.exists) {
        throw const ApiException(
          'Mã số sinh viên hoặc mật khẩu không chính xác.',
          statusCode: 401,
        );
      }

      final data = doc.data()!;
      if ((data['password'] ?? '').toString() != password) {
        throw const ApiException(
          'Mã số sinh viên hoặc mật khẩu không chính xác.',
          statusCode: 401,
        );
      }

      final bytes = List<int>.generate(24, (_) => _random.nextInt(256));
      final token = 'fb_${base64UrlEncode(bytes)}';
      final student = Student.fromJson(data);

      await _firestore.collection(_sessionsCol).doc(token).set({
        'token': token,
        'studentId': student.studentId,
        'createdAt': DateTime.now().toIso8601String(),
        'expiresAt':
            DateTime.now().add(const Duration(hours: 24)).toIso8601String(),
      });

      return (token: token, student: student);
    });
  }

  Future<Student> fetchProfile() async {
    final studentId = await _requireActiveStudentId();
    return _guardFirestore(() async {
      final doc =
          await _firestore.collection(_studentsCol).doc(studentId).get();
      if (!doc.exists) {
        await _triggerUnauthorized();
      }
      return Student.fromJson(doc.data()!);
    });
  }

  Future<void> logout() async {
    final token = await _tokenStorage.readToken();
    if (token == null || token.isEmpty) return;
    try {
      await _firestore.collection(_sessionsCol).doc(token).delete();
    } catch (_) {
      // Bỏ qua khi ngoại tuyến.
    }
  }

  Future<void> expireCurrentToken() async {
    final token = await _tokenStorage.readToken();
    if (token == null || token.isEmpty) return;
    await _guardFirestore(
      () => _firestore.collection(_sessionsCol).doc(token).delete(),
    );
  }

  // ==================== NEWS ====================

  Future<NewsPageResult> fetchNewsPage({
    required int page,
    required int limit,
  }) async {
    await _requireActiveStudentId();
    await ensureSeeded();

    return _guardFirestore(() async {
      final snapshot = await _firestore
          .collection(_newsCol)
          .orderBy('publishedEpochMs', descending: true)
          .get();

      final all = snapshot.docs
          .map((doc) => NewsArticle.fromJson(doc.data()))
          .toList();

      final start = (page - 1) * limit;
      final pageItems = start >= all.length
          ? <NewsArticle>[]
          : all.sublist(start, min(start + limit, all.length));

      return NewsPageResult(
        items: pageItems,
        page: page,
        hasMore: start + limit < all.length,
        isFromCache: false,
      );
    });
  }

  Future<NewsArticle> publishDemoNews() async {
    await _requireActiveStudentId();
    return _guardFirestore(() async {
      final now = DateTime.now();
      final n = _liveNewsCounter++;
      final id = 'news_fb_${now.millisecondsSinceEpoch}';
      final payload = <String, dynamic>{
        'id': id,
        'title':
            'Tin mới Firebase #$n: Cập nhật lịch thi và điểm danh QR trên Cloud Firestore',
        'summary': 'Tin tức vừa được phát hành trực tiếp lên Cloud Firestore.',
        'category': 'Thông báo mới',
        'imageUrl': 'https://picsum.photos/seed/hutech_fb_$n/800/450',
        'articleUrl': 'https://daotao.hutech.edu.vn/',
        'publishedAt': now.toIso8601String(),
        'publishedEpochMs': now.millisecondsSinceEpoch,
      };
      await _firestore.collection(_newsCol).doc(id).set(payload);
      return NewsArticle.fromJson(payload);
    });
  }

  // ==================== SCHEDULE ====================

  Future<List<ScheduleItem>> fetchWeekSchedule(DateTime weekStart) async {
    await _requireActiveStudentId();
    await ensureSeeded();

    final monday = AppDateFormatter.startOfWeek(weekStart);
    final sunday = monday.add(const Duration(days: 6));
    final startIso = AppDateFormatter.formatDateOnlyIso(monday);
    final endIso = AppDateFormatter.formatDateOnlyIso(sunday);

    return _guardFirestore(() async {
      final snapshot = await _firestore
          .collection(_schedulesCol)
          .where('date', isGreaterThanOrEqualTo: startIso)
          .where('date', isLessThanOrEqualTo: endIso)
          .get();

      final items = snapshot.docs
          .map((doc) => ScheduleItem.fromJson(doc.data()))
          .toList()
        ..sort((a, b) {
          final dateDiff = a.date.compareTo(b.date);
          if (dateDiff != 0) return dateDiff;
          return a.startPeriod.compareTo(b.startPeriod);
        });
      return items;
    });
  }

  // ==================== EXAMS ====================

  Future<List<ExamSchedule>> fetchExams() async {
    await _requireActiveStudentId();
    await ensureSeeded();

    return _guardFirestore(() async {
      final snapshot = await _firestore.collection(_examsCol).get();
      final exams = snapshot.docs
          .map((doc) => ExamSchedule.fromJson(doc.data()))
          .toList()
        ..sort((a, b) => a.examDate.compareTo(b.examDate));
      return exams;
    });
  }

  // ==================== QR ATTENDANCE ====================

  Future<AttendanceOverview> fetchAttendanceOverview() async {
    final studentId = await _requireActiveStudentId();
    await ensureSeeded();

    return _guardFirestore(() async {
      final snapshot = await _firestore
          .collection(_attendanceCol)
          .where('studentId', isEqualTo: studentId)
          .get();

      final records = snapshot.docs
          .map((doc) => AttendanceRecord.fromJson(doc.data()))
          .toList()
        ..sort((a, b) => b.checkedInAt.compareTo(a.checkedInAt));

      final todayStr = AppDateFormatter.formatDateOnlyIso(DateTime.now());
      final samples = [
        SampleQrCode(
          label: 'Lập trình di động (Hợp lệ)',
          qrCode:
              'EHUTECH|CMP3025|Lập trình trên thiết bị di động|E3-02.01|$todayStr|VALID',
          isValid: true,
        ),
        SampleQrCode(
          label: 'Phân tích thiết kế HT (Hợp lệ)',
          qrCode:
              'EHUTECH|CMP3081|Phân tích thiết kế hệ thống|E1-05.04|$todayStr|VALID',
          isValid: true,
        ),
        SampleQrCode(
          label: 'Cơ sở dữ liệu (Mã hết hạn)',
          qrCode: 'EHUTECH|CMP1074|Cơ sở dữ liệu|A2-04.03|$todayStr|EXPIRED',
          isValid: false,
        ),
      ];

      return AttendanceOverview(records: records, sampleQrCodes: samples);
    });
  }

  Future<AttendanceCheckInResult> checkInAttendance(String rawCode) async {
    final studentId = await _requireActiveStudentId();
    final qrCode = rawCode.trim();

    if (qrCode.isEmpty || !qrCode.startsWith('EHUTECH|')) {
      return const AttendanceCheckInResult(
        success: false,
        message: 'Mã QR không hợp lệ hoặc không thuộc hệ thống điểm danh E-Hutech.',
      );
    }

    final parts = qrCode.split('|');
    if (parts.length < 5) {
      return const AttendanceCheckInResult(
        success: false,
        message: 'Cấu trúc mã QR điểm danh không đúng định dạng.',
      );
    }

    final courseCode = parts[1];
    final courseName = parts.length >= 6 ? parts[2] : 'Môn học $courseCode';
    final room = parts.length >= 6 ? parts[3] : parts[2];
    final stateFlag = parts.last.toUpperCase();

    if (stateFlag == 'EXPIRED') {
      return AttendanceCheckInResult(
        success: false,
        message: 'Điểm danh thất bại: Mã QR môn $courseName đã hết hiệu lực.',
      );
    }

    return _guardFirestore(() async {
      final todayStr = AppDateFormatter.formatDateOnlyIso(DateTime.now());
      final existingSnap = await _firestore
          .collection(_attendanceCol)
          .where('studentId', isEqualTo: studentId)
          .where('courseCode', isEqualTo: courseCode)
          .get();

      final alreadyToday = existingSnap.docs.any((doc) {
        final ts = (doc.data()['checkedInAt'] ?? '').toString();
        return ts.startsWith(todayStr);
      });

      if (alreadyToday) {
        return AttendanceCheckInResult(
          success: false,
          message: 'Bạn đã điểm danh môn $courseName trong hôm nay rồi.',
        );
      }

      final id = 'att_${studentId}_${DateTime.now().millisecondsSinceEpoch}';
      final payload = <String, dynamic>{
        'id': id,
        'studentId': studentId,
        'courseCode': courseCode,
        'courseName': courseName,
        'room': room,
        'checkedInAt': DateTime.now().toIso8601String(),
        'status': 'Có mặt',
        'qrCode': qrCode,
      };

      await _firestore.collection(_attendanceCol).doc(id).set(payload);

      return AttendanceCheckInResult(
        success: true,
        message: 'Điểm danh thành công môn $courseName (Phòng $room) · Đã lưu Firebase.',
        record: AttendanceRecord.fromJson(payload),
      );
    });
  }

  // ==================== GRADES ====================

  Future<List<SemesterGrades>> fetchGrades() async {
    final studentId = await _requireActiveStudentId();
    await ensureSeeded();

    return _guardFirestore(() async {
      final snapshot = await _firestore
          .collection(_gradesCol)
          .where('studentId', isEqualTo: studentId)
          .get();

      final grouped = <String, ({String name, List<CourseGrade> courses})>{};
      for (final doc in snapshot.docs) {
        final data = doc.data();
        final semId = (data['semesterId'] ?? '2026_1').toString();
        final semName =
            (data['semesterName'] ?? 'Học kỳ 1 · 2026 – 2027').toString();
        final grade = CourseGrade.fromJson(data);
        final entry = grouped.putIfAbsent(
          semId,
          () => (name: semName, courses: <CourseGrade>[]),
        );
        entry.courses.add(grade);
      }

      final sortedKeys = grouped.keys.toList()..sort((a, b) => b.compareTo(a));
      return sortedKeys.map((key) {
        final entry = grouped[key]!;
        entry.courses.sort((a, b) => b.publishedAt.compareTo(a.publishedAt));
        return SemesterGrades(
          semesterId: key,
          semesterName: entry.name,
          courses: entry.courses,
        );
      }).toList();
    });
  }

  Future<CourseGrade> publishDemoGrade() async {
    final studentId = await _requireActiveStudentId();
    return _guardFirestore(() async {
      final now = DateTime.now();
      final idx = _liveGradeCounter++;
      final id = 'gr_${studentId}_live_${now.millisecondsSinceEpoch}';
      final payload = <String, dynamic>{
        'id': id,
        'studentId': studentId,
        'semesterId': '2026_1',
        'semesterName': 'Học kỳ 1 · 2026 – 2027',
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
      await _firestore.collection(_gradesCol).doc(id).set(payload);
      return CourseGrade.fromJson(payload);
    });
  }
}
