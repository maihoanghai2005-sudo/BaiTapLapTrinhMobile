import 'package:material_ui/material_ui.dart';

import '../../../core/network/api_client.dart';
import '../../../core/notifications/app_notification_service.dart';
import '../../../core/theme/app_theme.dart';
import '../../../data/models/grade_record.dart';
import '../../../data/repositories/grade_repository.dart';

class GradesPage extends StatefulWidget {
  const GradesPage({
    super.key,
    required this.gradeRepository,
    required this.notificationService,
  });

  final GradeRepository gradeRepository;
  final AppNotificationService notificationService;

  @override
  State<GradesPage> createState() => _GradesPageState();
}

class _GradesPageState extends State<GradesPage> {
  List<SemesterGrades> _semesters = [];
  int _selectedSemesterIndex = 0;
  bool _isLoading = true;
  bool _isPublishingDemo = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _loadGrades();
  }

  Future<void> _loadGrades() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final semesters = await widget.gradeRepository.fetchGrades();
      if (!mounted) return;
      setState(() {
        _semesters = semesters;
        if (_selectedSemesterIndex >= semesters.length) {
          _selectedSemesterIndex = 0;
        }
        _isLoading = false;
      });
      await _notifyNewGrades(semesters);
    } on UnauthorizedException {
      // ApiClient xử lý tập trung.
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = e.message;
        _isLoading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _errorMessage = 'Không thể tải bảng điểm. Vui lòng thử lại.';
        _isLoading = false;
      });
    }
  }

  Future<void> _notifyNewGrades(List<SemesterGrades> semesters) async {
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
  }

  Future<void> _simulatePublishGrade() async {
    if (_isPublishingDemo) return;
    setState(() => _isPublishingDemo = true);
    try {
      final grade = await widget.gradeRepository.publishDemoGrade();
      await _loadGrades();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Đã công bố điểm mới: ${grade.courseName} (${grade.totalScore.toStringAsFixed(1)} - ${grade.letterGrade})',
          ),
        ),
      );
    } on UnauthorizedException {
      // ApiClient xử lý tập trung.
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.message)),
      );
    } finally {
      if (mounted) {
        setState(() => _isPublishingDemo = false);
      }
    }
  }

  ({double gpa4, double avg10, int credits, String rank}) _computeCumulative() {
    final allCourses = _semesters.expand((s) => s.courses).toList();
    final totalCredits = allCourses.fold<int>(0, (sum, c) => sum + c.credits);
    if (totalCredits == 0) {
      return (gpa4: 0, avg10: 0, credits: 0, rank: 'Chưa xếp loại');
    }
    final gpa4 = allCourses.fold<double>(
          0,
          (sum, c) => sum + c.gpa4 * c.credits,
        ) /
        totalCredits;
    final avg10 = allCourses.fold<double>(
          0,
          (sum, c) => sum + c.totalScore * c.credits,
        ) /
        totalCredits;

    final rank = switch (gpa4) {
      >= 3.6 => 'Xuất sắc',
      >= 3.2 => 'Giỏi',
      >= 2.5 => 'Khá',
      >= 2.0 => 'Trung bình',
      _ => 'Yếu',
    };
    return (gpa4: gpa4, avg10: avg10, credits: totalCredits, rank: rank);
  }

  @override
  Widget build(BuildContext context) {
    final cumulative = _computeCumulative();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Xem điểm thi'),
        actions: [
          IconButton(
            key: const Key('publish_demo_grade_btn'),
            tooltip: 'Giả lập công bố điểm thi mới',
            onPressed: _isPublishingDemo ? null : _simulatePublishGrade,
            icon: _isPublishingDemo
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : const Icon(Icons.notification_add_outlined),
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _errorMessage != null
              ? Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(_errorMessage!),
                      const SizedBox(height: 12),
                      FilledButton.icon(
                        onPressed: _loadGrades,
                        icon: const Icon(Icons.refresh),
                        label: const Text('Thử lại'),
                      ),
                    ],
                  ),
                )
              : RefreshIndicator(
                  onRefresh: _loadGrades,
                  child: ListView(
                    padding: const EdgeInsets.all(16),
                    children: [
                      Container(
                        padding: const EdgeInsets.all(18),
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [
                              AppTheme.hutechBlueDark,
                              AppTheme.hutechBlue,
                            ],
                          ),
                          borderRadius: BorderRadius.circular(18),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                const Text(
                                  'Kết quả học tập tích lũy',
                                  style: TextStyle(
                                    color: Colors.white70,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                                const Spacer(),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 3,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Colors.white.withValues(alpha: 0.2),
                                    borderRadius: BorderRadius.circular(20),
                                  ),
                                  child: Text(
                                    'Xếp loại: ${cumulative.rank}',
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 14),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                _SummaryMetric(
                                  label: 'GPA (Hệ 4)',
                                  value: cumulative.gpa4.toStringAsFixed(2),
                                ),
                                _SummaryMetric(
                                  label: 'Điểm TB (Hệ 10)',
                                  value: cumulative.avg10.toStringAsFixed(2),
                                ),
                                _SummaryMetric(
                                  label: 'Tín chỉ tích lũy',
                                  value: '${cumulative.credits}',
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                      if (_semesters.isNotEmpty) ...[
                        SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: Row(
                            children: List.generate(_semesters.length, (i) {
                              return Padding(
                                padding: const EdgeInsets.only(right: 8),
                                child: ChoiceChip(
                                  label: Text(_semesters[i].semesterName),
                                  selected: _selectedSemesterIndex == i,
                                  onSelected: (_) {
                                    setState(() => _selectedSemesterIndex = i);
                                  },
                                ),
                              );
                            }),
                          ),
                        ),
                        const SizedBox(height: 12),
                        _SemesterSummaryRow(
                          semester: _semesters[_selectedSemesterIndex],
                        ),
                        const SizedBox(height: 12),
                        ..._semesters[_selectedSemesterIndex].courses.map(
                              (course) => Padding(
                                padding: const EdgeInsets.only(bottom: 10),
                                child: _GradeCourseCard(course: course),
                              ),
                            ),
                      ],
                    ],
                  ),
                ),
    );
  }
}

class _SummaryMetric extends StatelessWidget {
  const _SummaryMetric({
    required this.label,
    required this.value,
  });

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          value,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 22,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: const TextStyle(color: Colors.white70, fontSize: 12),
        ),
      ],
    );
  }
}

class _SemesterSummaryRow extends StatelessWidget {
  const _SemesterSummaryRow({required this.semester});

  final SemesterGrades semester;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'GPA học kỳ: ${semester.gpa4.toStringAsFixed(2)}',
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
            Text(
              'TB hệ 10: ${semester.average10.toStringAsFixed(2)} · ${semester.totalCredits} TC',
              style: TextStyle(
                fontSize: 13,
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _GradeCourseCard extends StatelessWidget {
  const _GradeCourseCard({required this.course});

  final CourseGrade course;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final gradeColor = course.totalScore >= 8.5
        ? AppTheme.ongoingGreen
        : course.totalScore >= 7.0
            ? AppTheme.hutechBlue
            : const Color(0xFFD97706);

    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            CircleAvatar(
              radius: 22,
              backgroundColor: gradeColor.withValues(alpha: 0.14),
              child: Text(
                course.letterGrade,
                style: TextStyle(
                  color: gradeColor,
                  fontWeight: FontWeight.w800,
                  fontSize: 16,
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          course.courseName,
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      if (course.isNew)
                        Container(
                          margin: const EdgeInsets.only(left: 6),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFDCFCE7),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Text(
                            'Mới',
                            style: TextStyle(
                              color: AppTheme.ongoingGreen,
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${course.courseCode} · ${course.credits} tín chỉ',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Quá trình: ${course.processScore.toStringAsFixed(1)} · '
                    'Cuối kỳ: ${course.finalScore.toStringAsFixed(1)} · '
                    'Tổng kết: ${course.totalScore.toStringAsFixed(1)}',
                    style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
