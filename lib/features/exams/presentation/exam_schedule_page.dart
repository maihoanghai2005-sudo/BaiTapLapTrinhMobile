import 'package:material_ui/material_ui.dart';

import '../../../core/config/hutech_links.dart';
import '../../../core/network/api_client.dart';
import '../../../core/notifications/app_notification_service.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/date_formatter.dart';
import '../../../data/models/exam_schedule.dart';
import '../../../data/repositories/exam_repository.dart';

enum _ExamFilter { all, upcoming, completed }

class ExamSchedulePage extends StatefulWidget {
  const ExamSchedulePage({
    super.key,
    required this.examRepository,
    required this.notificationService,
    this.nowProvider,
  });

  final ExamRepository examRepository;
  final AppNotificationService notificationService;
  final DateTime Function()? nowProvider;

  @override
  State<ExamSchedulePage> createState() => _ExamSchedulePageState();
}

class _ExamSchedulePageState extends State<ExamSchedulePage> {
  List<ExamSchedule> _exams = [];
  _ExamFilter _filter = _ExamFilter.all;
  bool _isLoading = true;
  String? _errorMessage;

  DateTime get _now => widget.nowProvider?.call() ?? DateTime.now();

  @override
  void initState() {
    super.initState();
    _loadExams();
  }

  Future<void> _loadExams() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final exams = await widget.examRepository.fetchExams();
      if (!mounted) return;
      setState(() {
        _exams = exams;
        _isLoading = false;
      });
      await _notifyUpcomingExams(exams);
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
        _errorMessage = 'Không thể tải lịch thi. Vui lòng thử lại.';
        _isLoading = false;
      });
    }
  }

  Future<void> _notifyUpcomingExams(List<ExamSchedule> exams) async {
    final now = _now;
    for (final exam in exams) {
      final daysLeft = exam.daysUntil(now);
      if (daysLeft >= 0 && daysLeft <= 3) {
        final when = daysLeft == 0 ? 'hôm nay' : 'còn $daysLeft ngày';
        await widget.notificationService.notify(
          type: AppNotificationType.exam,
          title: 'Lịch thi sắp tới ($when)',
          body:
              '${exam.courseName} · ${AppDateFormatter.formatFullDate(exam.examDate)} lúc ${exam.startTime} · Phòng ${exam.room} (SBD ${exam.seatNumber})',
          dedupeKey: 'exam_upcoming_${exam.id}_${AppDateFormatter.formatDateOnlyIso(exam.examDate)}',
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final now = _now;
    final filtered = _exams.where((exam) {
      return switch (_filter) {
        _ExamFilter.all => true,
        _ExamFilter.upcoming => exam.isUpcoming(now),
        _ExamFilter.completed => !exam.isUpcoming(now),
      };
    }).toList();

    return Container(
      decoration: AppTheme.pageBackground(context),
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          title: const Text('Lịch thi'),
          actions: [
            IconButton(
              tooltip: 'Cổng Đào tạo HUTECH',
              icon: const Icon(Icons.open_in_new),
              onPressed: () => HutechLinks.openUrl(HutechLinks.academicPortal),
            ),
          ],
        ),
        body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: Row(
              children: [
                _FilterPill(
                  label: 'Tất cả (${_exams.length})',
                  selected: _filter == _ExamFilter.all,
                  onTap: () => setState(() => _filter = _ExamFilter.all),
                ),
                const SizedBox(width: 8),
                _FilterPill(
                  label: 'Sắp thi',
                  selected: _filter == _ExamFilter.upcoming,
                  onTap: () => setState(() => _filter = _ExamFilter.upcoming),
                ),
                const SizedBox(width: 8),
                _FilterPill(
                  label: 'Đã thi',
                  selected: _filter == _ExamFilter.completed,
                  onTap: () => setState(() => _filter = _ExamFilter.completed),
                ),
              ],
            ),
          ),
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : _errorMessage != null
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(_errorMessage!, textAlign: TextAlign.center),
                              const SizedBox(height: 12),
                              FilledButton.icon(
                                onPressed: _loadExams,
                                icon: const Icon(Icons.refresh),
                                label: const Text('Thử lại'),
                              ),
                            ],
                          ),
                        ),
                      )
                    : RefreshIndicator(
                        onRefresh: _loadExams,
                        child: filtered.isEmpty
                            ? ListView(
                                physics: const AlwaysScrollableScrollPhysics(),
                                children: const [
                                  SizedBox(height: 80),
                                  Center(
                                    child: Text('Không có lịch thi trong mục này.'),
                                  ),
                                ],
                              )
                            : ListView.separated(
                                padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
                                itemCount: filtered.length,
                                separatorBuilder: (_, _) =>
                                    const SizedBox(height: 12),
                                itemBuilder: (context, index) {
                                  final exam = filtered[index];
                                  return _ExamCard(
                                    exam: exam,
                                    daysLeft: exam.daysUntil(now),
                                    onOpenMap: () => HutechLinks.openUrl(
                                      HutechLinks.campusMapUrl(exam.campus),
                                    ),
                                  );
                                },
                              ),
                      ),
          ),
        ],
      ),
    ),
    );
  }
}

class _FilterPill extends StatelessWidget {
  const _FilterPill({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      onSelected: (_) => onTap(),
    );
  }
}

class _ExamCard extends StatelessWidget {
  const _ExamCard({
    required this.exam,
    required this.daysLeft,
    required this.onOpenMap,
  });

  final ExamSchedule exam;
  final int daysLeft;
  final VoidCallback onOpenMap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final (badgeText, badgeBg, badgeFg) = switch (daysLeft) {
      < 0 => ('Đã thi', const Color(0xFFF1F5F9), const Color(0xFF475569)),
      0 => ('Thi hôm nay', const Color(0xFFFEE2E2), const Color(0xFFDC2626)),
      <= 3 => ('Còn $daysLeft ngày', const Color(0xFFFFF4E5), const Color(0xFFC2410C)),
      _ => ('Còn $daysLeft ngày', const Color(0xFFE0F2FE), AppTheme.hutechBlue),
    };

    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: AppTheme.hutechBlue.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    exam.courseCode,
                    style: const TextStyle(
                      color: AppTheme.hutechBlue,
                      fontWeight: FontWeight.w700,
                      fontSize: 12,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.surfaceContainerHighest,
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    'SBD: ${exam.seatNumber}',
                    style: const TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 12,
                    ),
                  ),
                ),
                const Spacer(),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                  decoration: BoxDecoration(
                    color: badgeBg,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    badgeText,
                    style: TextStyle(
                      color: badgeFg,
                      fontWeight: FontWeight.w700,
                      fontSize: 11.5,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              exam.courseName,
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            _ExamMetaRow(
              icon: Icons.event_outlined,
              text:
                  '${AppDateFormatter.weekdayNameVi(exam.examDate.weekday)}, ${AppDateFormatter.formatFullDate(exam.examDate)} · ${exam.startTime} (${exam.durationMinutes} phút)',
            ),
            const SizedBox(height: 4),
            _ExamMetaRow(
              icon: Icons.meeting_room_outlined,
              text: 'Phòng ${exam.room} · ${exam.examType}',
            ),
            const SizedBox(height: 4),
            InkWell(
              onTap: onOpenMap,
              borderRadius: BorderRadius.circular(6),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 2),
                child: Row(
                  children: [
                    const Icon(
                      Icons.location_on_outlined,
                      size: 16,
                      color: AppTheme.hutechBlue,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        exam.campus,
                        style: const TextStyle(
                          fontSize: 13,
                          color: AppTheme.hutechBlue,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    const Icon(
                      Icons.map_outlined,
                      size: 15,
                      color: AppTheme.hutechBlue,
                    ),
                  ],
                ),
              ),
            ),
            if (exam.notes.isNotEmpty) ...[
              const SizedBox(height: 8),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: theme.colorScheme.surfaceContainerHighest
                      .withValues(alpha: 0.55),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  exam.notes,
                  style: theme.textTheme.bodySmall,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _ExamMetaRow extends StatelessWidget {
  const _ExamMetaRow({
    required this.icon,
    required this.text,
  });

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme.onSurfaceVariant;
    return Row(
      children: [
        Icon(icon, size: 16, color: color),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            text,
            style: TextStyle(fontSize: 13, color: color),
          ),
        ),
      ],
    );
  }
}
