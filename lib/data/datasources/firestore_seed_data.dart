import '../../core/utils/date_formatter.dart';

/// Dữ liệu mẫu chuẩn để tự động khởi tạo lên Firebase Cloud Firestore
/// (3 sinh viên, 24 tin tức, thời khóa biểu 3 tuần, 5 lịch thi, lịch sử điểm danh, 2 học kỳ điểm thi).
class FirestoreSeedData {
  const FirestoreSeedData._();

  static List<Map<String, dynamic>> buildStudents() => const [
        {
          'studentId': '2280600001',
          'password': r'123456',
          'fullName': 'Nguyễn Minh Khôi',
          'className': '22DTHA1',
          'faculty': 'Khoa Công nghệ Thông tin',
          'email': '2280600001@hutech.edu.vn',
          'academicYear': '2022 – 2026',
        },
        {
          'studentId': '2280600002',
          'password': r'123456',
          'fullName': 'Trần Thị Ngọc Anh',
          'className': '22DTHA2',
          'faculty': 'Khoa Công nghệ Thông tin',
          'email': '2280600002@hutech.edu.vn',
          'academicYear': '2022 – 2026',
        },
        {
          'studentId': '2280600003',
          'password': r'123456',
          'fullName': 'Lê Hoàng Nam',
          'className': '22DTHB1',
          'faculty': 'Khoa Công nghệ Thông tin',
          'email': '2280600003@hutech.edu.vn',
          'academicYear': '2022 – 2026',
        },
      ];

  static List<Map<String, dynamic>> buildNews() {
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
        'publishedEpochMs': publishedDate.millisecondsSinceEpoch,
      };
    });
  }

  static List<Map<String, dynamic>> buildThreeWeekSchedules() {
    final now = DateTime.now();
    final currentMonday = AppDateFormatter.startOfWeek(now);
    final emptyWeekday =
        now.weekday == DateTime.wednesday ? DateTime.thursday : DateTime.wednesday;

    final result = <Map<String, dynamic>>[];

    for (final offset in [-1, 0, 1]) {
      final monday = currentMonday.add(Duration(days: offset * 7));
      final weekKey = AppDateFormatter.formatDateOnlyIso(monday);
      final courses = _templatesForWeek(offset, emptyWeekday);

      for (var i = 0; i < courses.length; i++) {
        final c = courses[i];
        if (c.weekday == emptyWeekday) continue;
        final courseDate = monday.add(Duration(days: c.weekday - DateTime.monday));
        result.add({
          'id': 'sch_${offset + 2}_${c.weekday}_${c.startPeriod}_$i',
          'weekStart': weekKey,
          'courseCode': c.code,
          'courseName': c.name,
          'room': c.room,
          'campus': c.campus,
          'lecturer': c.lecturer,
          'date': AppDateFormatter.formatDateOnlyIso(courseDate),
          'startPeriod': c.startPeriod,
          'endPeriod': c.endPeriod,
          'credits': c.credits,
          'classGroup': c.classGroup,
          'notes': c.notes,
        });
      }
    }
    return result;
  }

  static List<Map<String, dynamic>> buildExams() {
    final today = AppDateFormatter.dateOnly(DateTime.now());
    return [
      {
        'id': 'exam_01',
        'courseCode': 'CMP3025',
        'courseName': 'Lập trình trên thiết bị di động',
        'examDate': AppDateFormatter.formatDateOnlyIso(today.add(const Duration(days: 1))),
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
        'examDate': AppDateFormatter.formatDateOnlyIso(today.add(const Duration(days: 3))),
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
        'examDate': AppDateFormatter.formatDateOnlyIso(today.add(const Duration(days: 6))),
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
        'examDate': AppDateFormatter.formatDateOnlyIso(today.add(const Duration(days: 10))),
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
        'examDate': AppDateFormatter.formatDateOnlyIso(today.subtract(const Duration(days: 4))),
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

  static List<Map<String, dynamic>> buildInitialGrades(String studentId) {
    final now = DateTime.now();
    return [
      {
        'id': 'gr_${studentId}_101',
        'studentId': studentId,
        'semesterId': '2026_1',
        'semesterName': 'Học kỳ 1 · 2026 – 2027',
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
        'id': 'gr_${studentId}_102',
        'studentId': studentId,
        'semesterId': '2026_1',
        'semesterName': 'Học kỳ 1 · 2026 – 2027',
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
        'id': 'gr_${studentId}_103',
        'studentId': studentId,
        'semesterId': '2026_1',
        'semesterName': 'Học kỳ 1 · 2026 – 2027',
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
      {
        'id': 'gr_${studentId}_201',
        'studentId': studentId,
        'semesterId': '2025_2',
        'semesterName': 'Học kỳ 2 · 2025 – 2026',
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
        'id': 'gr_${studentId}_202',
        'studentId': studentId,
        'semesterId': '2025_2',
        'semesterName': 'Học kỳ 2 · 2025 – 2026',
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
        'id': 'gr_${studentId}_203',
        'studentId': studentId,
        'semesterId': '2025_2',
        'semesterName': 'Học kỳ 2 · 2025 – 2026',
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
  }

  static List<Map<String, dynamic>> buildInitialAttendance(String studentId) {
    final now = DateTime.now();
    return [
      {
        'id': 'att_${studentId}_seed_1',
        'studentId': studentId,
        'courseCode': 'CMP1074',
        'courseName': 'Cơ sở dữ liệu',
        'room': 'A2-04.03',
        'checkedInAt': now.subtract(const Duration(days: 2, hours: 3)).toIso8601String(),
        'status': 'Có mặt',
        'qrCode': 'EHUTECH|CMP1074|Cơ sở dữ liệu|A2-04.03|VALID',
      },
      {
        'id': 'att_${studentId}_seed_2',
        'studentId': studentId,
        'courseCode': 'ENG2012',
        'courseName': 'Tiếng Anh chuyên ngành',
        'room': 'B1-02.01',
        'checkedInAt': now.subtract(const Duration(days: 5, hours: 1)).toIso8601String(),
        'status': 'Có mặt',
        'qrCode': 'EHUTECH|ENG2012|Tiếng Anh chuyên ngành|B1-02.01|VALID',
      },
    ];
  }

  static List<_SeedCourse> _templatesForWeek(int offset, int emptyWeekday) {
    final activeDay3 =
        emptyWeekday == DateTime.wednesday ? DateTime.thursday : DateTime.wednesday;

    if (offset == -1) {
      return const [
        _SeedCourse(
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
        _SeedCourse(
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
        _SeedCourse(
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
      ];
    }

    if (offset == 1) {
      return const [
        _SeedCourse(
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
          notes: 'Báo cáo đồ án E-Hutech trên Firebase Cloud Firestore.',
        ),
        _SeedCourse(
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
        _SeedCourse(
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
          notes: 'Viết Unit Test và Widget Test cho ứng dụng Flutter.',
        ),
      ];
    }

    return [
      const _SeedCourse(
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
        notes: 'Kết nối Firebase Cloud Firestore, Token Auth và SQLite Cache.',
      ),
      const _SeedCourse(
        weekday: DateTime.monday,
        code: 'CMP3090',
        name: 'Thực hành Lập trình di động',
        room: 'E2-03.05',
        campus: 'Thu Duc Campus (Khu E)',
        lecturer: 'Nguyễn Huy Cường',
        startPeriod: 7,
        endPeriod: 9,
        credits: 1,
        classGroup: '22DTHA1-N1',
        notes: 'Xây dựng Thời khóa biểu, Lịch thi và Điểm danh QR.',
      ),
      const _SeedCourse(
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
        notes: 'Thiết kế lược đồ quan hệ và NoSQL Firestore.',
      ),
      const _SeedCourse(
        weekday: DateTime.tuesday,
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
      _SeedCourse(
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
      const _SeedCourse(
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
      const _SeedCourse(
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
        notes: 'Lưu trữ token an toàn với flutter_secure_storage.',
      ),
    ];
  }
}

class _SeedCourse {
  const _SeedCourse({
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
