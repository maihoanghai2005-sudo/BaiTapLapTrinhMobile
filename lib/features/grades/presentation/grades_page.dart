import 'dart:math' as math;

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
      // ApiClient / Firestore xử lý tập trung.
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
    final allCourses = _semesters.expand((s) => s.courses).toList();

    return Container(
      decoration: AppTheme.pageBackground(context),
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          title: const Text('Xem điểm thi'),
          actions: [
            Padding(
              padding: const EdgeInsets.only(right: 10),
              child: IconButton.filledTonal(
                key: const Key('publish_demo_grade_btn'),
                tooltip: 'Giả lập công bố điểm thi mới',
                onPressed: _isPublishingDemo ? null : _simulatePublishGrade,
                icon: _isPublishingDemo
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.notification_add_outlined, size: 20),
              ),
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
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                      children: [
                        // Biểu đồ Performance Chart phong cách Soft Pastel từ mẫu
                        _PerformanceChartCard(
                          courses: allCourses,
                          gpa4: cumulative.gpa4,
                          rank: cumulative.rank,
                        ),
                        const SizedBox(height: 14),
                        // Thẻ Student Progress với thanh tiến độ bo tròn mềm
                        _StudentProgressCard(
                          avg10: cumulative.avg10,
                          gpa4: cumulative.gpa4,
                          credits: cumulative.credits,
                        ),
                        const SizedBox(height: 16),
                        if (_semesters.isNotEmpty) ...[
                          SingleChildScrollView(
                            scrollDirection: Axis.horizontal,
                            child: Row(
                              children: List.generate(_semesters.length, (i) {
                                final selected = _selectedSemesterIndex == i;
                                return Padding(
                                  padding: const EdgeInsets.only(right: 8),
                                  child: ChoiceChip(
                                    label: Text(_semesters[i].semesterName),
                                    selected: selected,
                                    onSelected: (_) {
                                      setState(
                                          () => _selectedSemesterIndex = i);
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
      ),
    );
  }
}

/// Biểu đồ Performance Chart (sọc đứng pastel xanh/hồng + đường cong mượt + thẻ nổi GPA).
class _PerformanceChartCard extends StatelessWidget {
  const _PerformanceChartCard({
    required this.courses,
    required this.gpa4,
    required this.rank,
  });

  final List<CourseGrade> courses;
  final double gpa4;
  final String rank;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final chartScores = courses.isEmpty
        ? const [7.5, 8.2, 8.0, 8.8, 9.1]
        : courses.reversed.map((c) => c.totalScore).toList();
    final chartLabels = courses.isEmpty
        ? const ['M1', 'M2', 'M3', 'M4', 'M5']
        : courses.reversed.map((c) => c.courseCode).toList();

    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Biểu đồ học tập',
                        style: theme.textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.4,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Theo dõi điểm số và tiến độ tích lũy.',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 9,
                  ),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: isDark
                          ? const [Color(0xFF3A2433), Color(0xFF2C1D28)]
                          : const [
                              AppTheme.pastelPinkStart,
                              AppTheme.pastelPinkEnd,
                            ],
                    ),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        'GPA ${gpa4.toStringAsFixed(2)}',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          color: isDark ? Colors.white : AppTheme.matteBlack,
                        ),
                      ),
                      Text(
                        'Xếp loại: $rank',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: isDark
                              ? Colors.white70
                              : AppTheme.matteBlack.withValues(alpha: 0.72),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            const Row(
              children: [
                _LegendDot(color: AppTheme.pastelBlueBar, label: 'Quá trình'),
                SizedBox(width: 14),
                _LegendDot(color: AppTheme.pastelPinkBar, label: 'Tổng kết'),
              ],
            ),
            const SizedBox(height: 14),
            SizedBox(
              height: 140,
              width: double.infinity,
              child: CustomPaint(
                painter: _PastelWaveChartPainter(
                  scores: chartScores,
                  isDark: isDark,
                ),
              ),
            ),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: chartLabels
                  .take(5)
                  .map(
                    (code) => Text(
                      code,
                      style: TextStyle(
                        fontSize: 10.5,
                        color: theme.colorScheme.onSurfaceVariant,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  )
                  .toList(),
            ),
          ],
        ),
      ),
    );
  }
}

class _LegendDot extends StatelessWidget {
  const _LegendDot({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 9,
          height: 9,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(3),
          ),
        ),
        const SizedBox(width: 5),
        Text(
          label,
          style: TextStyle(
            fontSize: 12,
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}

class _PastelWaveChartPainter extends CustomPainter {
  const _PastelWaveChartPainter({
    required this.scores,
    required this.isDark,
  });

  final List<double> scores;
  final bool isDark;

  @override
  void paint(Canvas canvas, Size size) {
    if (scores.isEmpty) return;

    final values = scores.length == 1 ? [scores.first, scores.first] : scores;
    final count = values.length;
    final points = <Offset>[];

    for (var i = 0; i < count; i++) {
      final x = (size.width / (count - 1)) * i;
      final norm = (values[i].clamp(0.0, 10.0)) / 10.0;
      final y = size.height - (norm * (size.height - 20)) - 10;
      points.add(Offset(x, y));
    }

    // Sọc đứng pastel xanh / hồng giống Performance Chart mẫu
    const stripes = 36;
    final stripePaint = Paint()
      ..strokeWidth = 2.6
      ..strokeCap = StrokeCap.round;

    for (var i = 0; i <= stripes; i++) {
      final t = i / stripes;
      final x = size.width * t;
      final sampleY = _interpolateY(points, x);
      final isMiddlePink = t >= 0.35 && t <= 0.85;
      stripePaint.color = (isMiddlePink
              ? AppTheme.pastelPinkBar
              : AppTheme.pastelBlueBar)
          .withValues(alpha: isDark ? 0.55 : 0.75);
      canvas.drawLine(
        Offset(x, size.height),
        Offset(x, math.max(sampleY + 4, 8)),
        stripePaint,
      );
    }

    // Đường cong mượt nối các điểm số
    final linePath = Path()..moveTo(points.first.dx, points.first.dy);
    for (var i = 0; i < points.length - 1; i++) {
      final p0 = points[i];
      final p1 = points[i + 1];
      final cx = (p0.dx + p1.dx) / 2;
      linePath.cubicTo(cx, p0.dy, cx, p1.dy, p1.dx, p1.dy);
    }

    final curvePaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.4
      ..color = const Color(0xFFF472B6);
    canvas.drawPath(linePath, curvePaint);

    // Chấm nổi bật tại điểm cao nhất
    var maxIdx = 0;
    for (var i = 1; i < values.length; i++) {
      if (values[i] > values[maxIdx]) maxIdx = i;
    }
    final peak = points[maxIdx];
    canvas.drawCircle(
      peak,
      5.5,
      Paint()..color = Colors.white,
    );
    canvas.drawCircle(
      peak,
      3.5,
      Paint()..color = const Color(0xFFEC4899),
    );
  }

  double _interpolateY(List<Offset> points, double x) {
    for (var i = 0; i < points.length - 1; i++) {
      final p0 = points[i];
      final p1 = points[i + 1];
      if (x >= p0.dx && x <= p1.dx) {
        final ratio = (p1.dx - p0.dx) == 0 ? 0.0 : (x - p0.dx) / (p1.dx - p0.dx);
        return p0.dy + (p1.dy - p0.dy) * ratio;
      }
    }
    return points.last.dy;
  }

  @override
  bool shouldRepaint(covariant _PastelWaveChartPainter oldDelegate) {
    return oldDelegate.scores != scores || oldDelegate.isDark != isDark;
  }
}

/// Thẻ Student Progress với thanh tiến độ bo tròn mềm (giống màn hình 1 của mẫu).
class _StudentProgressCard extends StatelessWidget {
  const _StudentProgressCard({
    required this.avg10,
    required this.gpa4,
    required this.credits,
  });

  final double avg10;
  final double gpa4;
  final int credits;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final avgProgress = (avg10 / 10.0).clamp(0.0, 1.0);
    final creditProgress = (credits / 130.0).clamp(0.08, 1.0);

    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Tiến độ học tập',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 14),
            _SoftProgressBar(
              label: 'Điểm trung bình (Hệ 10)',
              valueLabel: '${avg10.toStringAsFixed(2)}/10',
              progress: avgProgress,
              barColor: AppTheme.pastelBlueBar,
              trackColor: isDark
                  ? Colors.white.withValues(alpha: 0.08)
                  : const Color(0xFFF0F2FA),
            ),
            const SizedBox(height: 14),
            _SoftProgressBar(
              label: 'Tín chỉ tích lũy',
              valueLabel: '$credits/130 TC',
              progress: creditProgress,
              barColor: AppTheme.pastelPinkBar,
              trackColor: isDark
                  ? Colors.white.withValues(alpha: 0.08)
                  : const Color(0xFFFDF2F6),
            ),
          ],
        ),
      ),
    );
  }
}

class _SoftProgressBar extends StatelessWidget {
  const _SoftProgressBar({
    required this.label,
    required this.valueLabel,
    required this.progress,
    required this.barColor,
    required this.trackColor,
  });

  final String label;
  final String valueLabel;
  final double progress;
  final Color barColor;
  final Color trackColor;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Row(
          children: [
            Text(
              label,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
            const Spacer(),
            Text(
              valueLabel,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        ClipRRect(
          borderRadius: BorderRadius.circular(14),
          child: SizedBox(
            height: 22,
            width: double.infinity,
            child: Stack(
              children: [
                Container(color: trackColor),
                FractionallySizedBox(
                  widthFactor: progress,
                  child: Container(
                    decoration: BoxDecoration(
                      color: barColor,
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                ),
              ],
            ),
          ),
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
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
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
    final isDark = theme.brightness == Brightness.dark;
    final badgeBg = course.totalScore >= 8.5
        ? AppTheme.pastelMintStart
        : course.totalScore >= 7.5
            ? AppTheme.pastelBlueStart
            : AppTheme.pastelPinkStart;

    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            Container(
              width: 46,
              height: 46,
              decoration: BoxDecoration(
                color: isDark ? Colors.white.withValues(alpha: 0.12) : badgeBg,
                borderRadius: BorderRadius.circular(14),
              ),
              alignment: Alignment.center,
              child: Text(
                course.letterGrade,
                style: TextStyle(
                  color: isDark ? Colors.white : AppTheme.matteBlack,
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
                            horizontal: 8,
                            vertical: 2.5,
                          ),
                          decoration: BoxDecoration(
                            color: AppTheme.matteBlack,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: const Text(
                            'Mới',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 10.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 3),
                  Text(
                    '${course.courseCode} · ${course.credits} tín chỉ',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    'QT: ${course.processScore.toStringAsFixed(1)} · '
                    'CK: ${course.finalScore.toStringAsFixed(1)} · '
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
