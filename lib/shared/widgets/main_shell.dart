import 'package:material_ui/material_ui.dart';

import '../../core/network/api_client.dart';
import '../../core/notifications/app_notification_service.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/theme_controller.dart';
import '../../core/utils/date_formatter.dart';
import '../../data/models/student.dart';
import '../../data/repositories/attendance_repository.dart';
import '../../data/repositories/auth_repository.dart';
import '../../data/repositories/exam_repository.dart';
import '../../data/repositories/grade_repository.dart';
import '../../data/repositories/news_repository.dart';
import '../../data/repositories/schedule_repository.dart';
import '../../features/attendance/presentation/qr_attendance_page.dart';
import '../../features/exams/presentation/exam_schedule_page.dart';
import '../../features/grades/presentation/grades_page.dart';
import '../../features/news/presentation/news_page.dart';
import '../../features/notifications/presentation/notifications_page.dart';
import '../../features/profile/presentation/profile_page.dart';
import '../../features/schedule/presentation/schedule_page.dart';

/// Khung điều hướng chính sử dụng NavigationBar + IndexedStack
/// kèm Top Header phong cách Soft Pastel (Avatar + Tên/Email + Cụm nút tròn QR & Thông báo).
class MainShell extends StatefulWidget {
  const MainShell({
    super.key,
    required this.student,
    required this.apiClient,
    required this.authRepository,
    required this.newsRepository,
    required this.scheduleRepository,
    required this.examRepository,
    required this.attendanceRepository,
    required this.gradeRepository,
    required this.notificationService,
    required this.themeController,
    required this.onLogout,
    this.urlLauncher,
    this.nowProvider,
    this.enableQrCamera = true,
  });

  final Student student;
  final ApiClient apiClient;
  final AuthRepository authRepository;
  final NewsRepository newsRepository;
  final ScheduleRepository scheduleRepository;
  final ExamRepository examRepository;
  final AttendanceRepository attendanceRepository;
  final GradeRepository gradeRepository;
  final AppNotificationService notificationService;
  final ThemeController themeController;
  final Future<void> Function() onLogout;
  final ArticleUrlLauncher? urlLauncher;
  final DateTime Function()? nowProvider;
  final bool enableQrCamera;

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _selectedIndex = 0;

  @override
  void initState() {
    super.initState();
    _initNotificationsAndStartupChecks();
  }

  Future<void> _initNotificationsAndStartupChecks() async {
    await widget.notificationService.init();
    await _checkStartupAlerts();
  }

  Future<void> _checkStartupAlerts() async {
    final now = widget.nowProvider?.call() ?? DateTime.now();

    try {
      final exams = await widget.examRepository.fetchExams();
      for (final exam in exams) {
        final daysLeft = exam.daysUntil(now);
        if (daysLeft >= 0 && daysLeft <= 3) {
          final when = daysLeft == 0 ? 'hôm nay' : 'còn $daysLeft ngày';
          await widget.notificationService.notify(
            type: AppNotificationType.exam,
            title: 'Lịch thi sắp tới ($when)',
            body:
                '${exam.courseName} · ${AppDateFormatter.formatFullDate(exam.examDate)} lúc ${exam.startTime} · Phòng ${exam.room}',
            dedupeKey:
                'exam_upcoming_${exam.id}_${AppDateFormatter.formatDateOnlyIso(exam.examDate)}',
          );
        }
      }
    } catch (_) {}

    try {
      final semesters = await widget.gradeRepository.fetchGrades();
      for (final semester in semesters) {
        for (final course in semester.courses) {
          if (course.isNew) {
            await widget.notificationService.notify(
              type: AppNotificationType.grade,
              title: 'Đã có điểm thi mới',
              body:
                  '${course.courseName} (${course.courseCode}): ${course.totalScore.toStringAsFixed(1)} · Điểm chữ ${course.letterGrade}',
              dedupeKey: 'grade_new_${course.id}',
            );
          }
        }
      }
    } catch (_) {}
  }

  void _openExams() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ExamSchedulePage(
          examRepository: widget.examRepository,
          notificationService: widget.notificationService,
          nowProvider: widget.nowProvider,
        ),
      ),
    );
  }

  void _openQrAttendance() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => QrAttendancePage(
          attendanceRepository: widget.attendanceRepository,
          notificationService: widget.notificationService,
          enableCamera: widget.enableQrCamera,
        ),
      ),
    );
  }

  void _openGrades() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => GradesPage(
          gradeRepository: widget.gradeRepository,
          notificationService: widget.notificationService,
        ),
      ),
    );
  }

  Future<void> _simulateBreakingNews() async {
    try {
      final article = await widget.newsRepository.publishDemoNews();
      await widget.notificationService.notify(
        type: AppNotificationType.news,
        title: 'Tin tức mới từ E-Hutech',
        body: article.title,
        dedupeKey: 'news_${article.id}',
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Tin mới: ${article.title}')),
      );
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.message)),
      );
    }
  }

  void _openNotifications() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (notifContext) => NotificationsPage(
          notificationService: widget.notificationService,
          onSimulateBreakingNews: _simulateBreakingNews,
          onOpenTarget: (type) {
            Navigator.of(notifContext).pop();
            switch (type) {
              case AppNotificationType.news:
                setState(() => _selectedIndex = 0);
              case AppNotificationType.exam:
                _openExams();
              case AppNotificationType.attendanceSuccess:
              case AppNotificationType.attendanceFailure:
                _openQrAttendance();
              case AppNotificationType.grade:
                _openGrades();
            }
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: AppTheme.pageBackground(context),
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: SafeArea(
          bottom: false,
          child: Column(
            children: [
              _PastelTopHeader(
                student: widget.student,
                notificationService: widget.notificationService,
                onTapProfile: () => setState(() => _selectedIndex = 2),
                onTapQuickQr: _openQrAttendance,
                onTapNotifications: _openNotifications,
              ),
              Expanded(
                child: IndexedStack(
                  index: _selectedIndex,
                  children: [
                    NewsPage(
                      studentName: widget.student.fullName,
                      newsRepository: widget.newsRepository,
                      notificationService: widget.notificationService,
                      onOpenExams: _openExams,
                      onOpenQrAttendance: _openQrAttendance,
                      onOpenGrades: _openGrades,
                      onOpenNotifications: _openNotifications,
                      urlLauncher: widget.urlLauncher,
                      nowProvider: widget.nowProvider,
                    ),
                    SchedulePage(
                      scheduleRepository: widget.scheduleRepository,
                      nowProvider: widget.nowProvider,
                    ),
                    ProfilePage(
                      student: widget.student,
                      authRepository: widget.authRepository,
                      apiClient: widget.apiClient,
                      themeController: widget.themeController,
                      onLogout: widget.onLogout,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        bottomNavigationBar: Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(28),
            child: NavigationBar(
              selectedIndex: _selectedIndex,
              onDestinationSelected: (index) {
                setState(() => _selectedIndex = index);
              },
              destinations: const [
                NavigationDestination(
                  icon: Icon(Icons.home_outlined),
                  selectedIcon: Icon(Icons.home_rounded),
                  label: 'Trang chủ',
                ),
                NavigationDestination(
                  icon: Icon(Icons.calendar_today_outlined),
                  selectedIcon: Icon(Icons.calendar_month_rounded),
                  label: 'Thời khóa biểu',
                ),
                NavigationDestination(
                  icon: Icon(Icons.person_outline_rounded),
                  selectedIcon: Icon(Icons.person_rounded),
                  label: 'Cá nhân',
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _PastelTopHeader extends StatelessWidget {
  const _PastelTopHeader({
    required this.student,
    required this.notificationService,
    required this.onTapProfile,
    required this.onTapQuickQr,
    required this.onTapNotifications,
  });

  final Student student;
  final AppNotificationService notificationService;
  final VoidCallback onTapProfile;
  final VoidCallback onTapQuickQr;
  final VoidCallback onTapNotifications;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final initials = student.fullName.trim().isEmpty
        ? 'SV'
        : student.fullName
            .trim()
            .split(RegExp(r'\s+'))
            .last
            .characters
            .first
            .toUpperCase();

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
      child: Row(
        children: [
          Expanded(
            child: InkWell(
              borderRadius: BorderRadius.circular(28),
              onTap: onTapProfile,
              child: Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: const BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          AppTheme.pastelBlueEnd,
                          AppTheme.pastelPinkEnd,
                        ],
                      ),
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      initials,
                      style: const TextStyle(
                        color: AppTheme.matteBlack,
                        fontWeight: FontWeight.w800,
                        fontSize: 17,
                      ),
                    ),
                  ),
                  const SizedBox(width: 11),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          student.fullName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 15.5,
                            fontWeight: FontWeight.w700,
                            letterSpacing: -0.2,
                          ),
                        ),
                        const SizedBox(height: 1),
                        Text(
                          student.email,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 12,
                            color: isDark
                                ? Colors.white60
                                : const Color(0xFF6B7280),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 8),
          // Cụm 2 nút tròn trắng liền kề giống layout mẫu
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 3),
            decoration: BoxDecoration(
              color: isDark
                  ? const Color(0xFF1F2333)
                  : Colors.white.withValues(alpha: 0.88),
              borderRadius: BorderRadius.circular(999),
              boxShadow: [
                if (!isDark)
                  BoxShadow(
                    color: const Color(0xFF6366F1).withValues(alpha: 0.08),
                    blurRadius: 16,
                    offset: const Offset(0, 6),
                  ),
              ],
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  tooltip: 'Quét mã QR điểm danh',
                  visualDensity: VisualDensity.compact,
                  onPressed: onTapQuickQr,
                  icon: const Icon(Icons.qr_code_scanner_rounded, size: 20),
                ),
                ListenableBuilder(
                  listenable: notificationService,
                  builder: (context, _) {
                    final unread = notificationService.unreadCount;
                    return IconButton(
                      key: const Key('notifications_bell_button'),
                      tooltip: 'Thông báo',
                      visualDensity: VisualDensity.compact,
                      onPressed: onTapNotifications,
                      icon: Badge(
                        isLabelVisible: unread > 0,
                        label: Text(unread > 99 ? '99+' : '$unread'),
                        backgroundColor: const Color(0xFFEF4444),
                        child: const Icon(
                          Icons.notifications_none_rounded,
                          size: 21,
                        ),
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
