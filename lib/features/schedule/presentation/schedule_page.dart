import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../../core/network/api_client.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/date_formatter.dart';
import '../../../data/models/schedule_item.dart';
import '../../../data/repositories/schedule_repository.dart';
import 'course_detail_page.dart';

enum ScheduleViewMode { week, today }

class SchedulePage extends StatefulWidget {
  const SchedulePage({
    super.key,
    required this.scheduleRepository,
    this.nowProvider,
  });

  final ScheduleRepository scheduleRepository;
  final DateTime Function()? nowProvider;

  @override
  State<SchedulePage> createState() => _SchedulePageState();
}

class _SchedulePageState extends State<SchedulePage> {
  late DateTime _selectedWeekStart;
  ScheduleViewMode _viewMode = ScheduleViewMode.week;
  List<ScheduleItem> _items = [];
  bool _isLoading = true;
  String? _errorMessage;
  Timer? _clockTimer;

  DateTime get _now => widget.nowProvider?.call() ?? DateTime.now();

  @override
  void initState() {
    super.initState();
    _selectedWeekStart = AppDateFormatter.startOfWeek(_now);
    _loadSchedule();
    _clockTimer = Timer.periodic(const Duration(seconds: 30), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _clockTimer?.cancel();
    super.dispose();
  }

  Future<void> _loadSchedule() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final items =
          await widget.scheduleRepository.fetchWeekSchedule(_selectedWeekStart);
      if (!mounted) return;
      setState(() {
        _items = items;
        _isLoading = false;
      });
    } on UnauthorizedException {
      // ApiClient / Firestore xử lý 401 tập trung.
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = e.message;
        _isLoading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _errorMessage = 'Không thể tải thời khóa biểu. Vui lòng thử lại.';
        _isLoading = false;
      });
    }
  }

  void _changeWeek(int deltaWeeks) {
    setState(() {
      _selectedWeekStart =
          _selectedWeekStart.add(Duration(days: 7 * deltaWeeks));
      _viewMode = ScheduleViewMode.week;
    });
    _loadSchedule();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedWeekStart,
      firstDate: DateTime(2020),
      lastDate: DateTime(2035),
      helpText: 'Chọn ngày để xem lịch tuần',
    );
    if (picked == null) return;

    final newWeekStart = AppDateFormatter.startOfWeek(picked);
    setState(() {
      _selectedWeekStart = newWeekStart;
      _viewMode = ScheduleViewMode.week;
    });
    await _loadSchedule();
  }

  void _switchMode(ScheduleViewMode mode) {
    final todayWeekStart = AppDateFormatter.startOfWeek(_now);
    final needReload = mode == ScheduleViewMode.today &&
        !AppDateFormatter.isSameDate(_selectedWeekStart, todayWeekStart);

    setState(() {
      _viewMode = mode;
      if (mode == ScheduleViewMode.today) {
        _selectedWeekStart = todayWeekStart;
      }
    });

    if (needReload) {
      _loadSchedule();
    }
  }

  void _openDetail(ScheduleItem item) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => CourseDetailPage(item: item, now: _now),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(18, 6, 18, 8),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Thời khóa biểu',
                      style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.4,
                          ),
                    ),
                    Text(
                      'Chọn tuần hoặc xem nhanh lịch học hôm nay.',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color:
                                Theme.of(context).colorScheme.onSurfaceVariant,
                          ),
                    ),
                  ],
                ),
              ),
              _ModeSegmentedPill(
                mode: _viewMode,
                onModeChanged: _switchMode,
              ),
            ],
          ),
        ),
        _WeekNavigationPill(
          weekStart: _selectedWeekStart,
          onPreviousWeek: () => _changeWeek(-1),
          onNextWeek: () => _changeWeek(1),
          onPickDate: _pickDate,
        ),
        const SizedBox(height: 8),
        Expanded(child: _buildBody()),
      ],
    );
  }

  Widget _buildBody() {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_errorMessage != null) {
      return RefreshIndicator(
        onRefresh: _loadSchedule,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(24),
          children: [
            const SizedBox(height: 60),
            const Icon(Icons.event_busy_outlined, size: 52, color: Colors.grey),
            const SizedBox(height: 12),
            Text(_errorMessage!, textAlign: TextAlign.center),
            const SizedBox(height: 16),
            Center(
              child: FilledButton.icon(
                onPressed: _loadSchedule,
                icon: const Icon(Icons.refresh),
                label: const Text('Tải lại'),
              ),
            ),
          ],
        ),
      );
    }

    final now = _now;
    final daysToRender = _viewMode == ScheduleViewMode.today
        ? [AppDateFormatter.dateOnly(now)]
        : List<DateTime>.generate(
            7,
            (index) => _selectedWeekStart.add(Duration(days: index)),
          );

    var pastelIndex = 0;

    return RefreshIndicator(
      onRefresh: _loadSchedule,
      child: ListView.builder(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
        itemCount: daysToRender.length,
        itemBuilder: (context, index) {
          final day = daysToRender[index];
          final dayItems = _items
              .where((item) => AppDateFormatter.isSameDate(item.date, day))
              .toList();

          if (dayItems.isEmpty) {
            return _EmptyDayNotice(
              day: day,
              isTodayMode: _viewMode == ScheduleViewMode.today,
            );
          }

          return Padding(
            padding: const EdgeInsets.only(bottom: 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.only(bottom: 8, left: 4),
                  child: Row(
                    children: [
                      Text(
                        AppDateFormatter.formatDayHeader(day),
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 13.5,
                        ),
                      ),
                      if (AppDateFormatter.isSameDate(day, now)) ...[
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 9,
                            vertical: 2.5,
                          ),
                          decoration: BoxDecoration(
                            color: AppTheme.matteBlack,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: const Text(
                            'Hôm nay',
                            style: TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w600,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                ...dayItems.map((item) {
                  final cardIdx = pastelIndex++;
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: _PastelCourseCard(
                      item: item,
                      colorIndex: cardIdx,
                      isOngoing: item.isOngoingAt(now),
                      onTap: () => _openDetail(item),
                    ),
                  );
                }),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _WeekNavigationPill extends StatelessWidget {
  const _WeekNavigationPill({
    required this.weekStart,
    required this.onPreviousWeek,
    required this.onNextWeek,
    required this.onPickDate,
  });

  final DateTime weekStart;
  final VoidCallback onPreviousWeek;
  final VoidCallback onNextWeek;
  final VoidCallback onPickDate;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
        decoration: BoxDecoration(
          color: isDark
              ? const Color(0xFF1D2030)
              : Colors.white.withValues(alpha: 0.88),
          borderRadius: BorderRadius.circular(999),
          boxShadow: [
            if (!isDark)
              BoxShadow(
                color: const Color(0xFF6366F1).withValues(alpha: 0.06),
                blurRadius: 16,
                offset: const Offset(0, 6),
              ),
          ],
        ),
        child: Row(
          children: [
            IconButton(
              key: const Key('prev_week_button'),
              tooltip: 'Tuần trước',
              visualDensity: VisualDensity.compact,
              onPressed: onPreviousWeek,
              icon: const Icon(Icons.chevron_left_rounded),
            ),
            Expanded(
              child: InkWell(
                key: const Key('week_picker_button'),
                borderRadius: BorderRadius.circular(999),
                onTap: onPickDate,
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(
                        Icons.calendar_month_outlined,
                        size: 16,
                        color: AppTheme.hutechBlue,
                      ),
                      const SizedBox(width: 6),
                      Flexible(
                        child: Text(
                          AppDateFormatter.formatWeekRangeLabel(weekStart),
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 13.5,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            IconButton(
              key: const Key('next_week_button'),
              tooltip: 'Tuần sau',
              visualDensity: VisualDensity.compact,
              onPressed: onNextWeek,
              icon: const Icon(Icons.chevron_right_rounded),
            ),
          ],
        ),
      ),
    );
  }
}

class _ModeSegmentedPill extends StatelessWidget {
  const _ModeSegmentedPill({
    required this.mode,
    required this.onModeChanged,
  });

  final ScheduleViewMode mode;
  final ValueChanged<ScheduleViewMode> onModeChanged;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: isDark
            ? const Color(0xFF1D2030)
            : Colors.white.withValues(alpha: 0.9),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _ModeChip(
            key: const Key('mode_week_chip'),
            label: 'Tuần này',
            selected: mode == ScheduleViewMode.week,
            onTap: () => onModeChanged(ScheduleViewMode.week),
          ),
          _ModeChip(
            key: const Key('mode_today_chip'),
            label: 'Hôm nay',
            selected: mode == ScheduleViewMode.today,
            onTap: () => onModeChanged(ScheduleViewMode.today),
          ),
        ],
      ),
    );
  }
}

class _ModeChip extends StatelessWidget {
  const _ModeChip({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Material(
      color: selected
          ? (isDark ? const Color(0xFF6366F1) : AppTheme.matteBlack)
          : Colors.transparent,
      borderRadius: BorderRadius.circular(999),
      child: InkWell(
        borderRadius: BorderRadius.circular(999),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: selected
                  ? Colors.white
                  : Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
        ),
      ),
    );
  }
}

class _EmptyDayNotice extends StatelessWidget {
  const _EmptyDayNotice({
    required this.day,
    required this.isTodayMode,
  });

  final DateTime day;
  final bool isTodayMode;

  @override
  Widget build(BuildContext context) {
    final weekday = AppDateFormatter.weekdayNameVi(day.weekday);
    final label = isTodayMode
        ? 'Hôm nay ($weekday, ${AppDateFormatter.formatDayMonth(day)}): không có lịch'
        : '$weekday: không có lịch';

    return Padding(
      padding: EdgeInsets.symmetric(vertical: isTodayMode ? 48 : 8),
      child: Text(
        label,
        textAlign: TextAlign.center,
        style: TextStyle(
          fontSize: 12.5,
          fontStyle: FontStyle.italic,
          color: Theme.of(context).colorScheme.onSurfaceVariant,
        ),
      ),
    );
  }
}

/// Thẻ môn học Pastel lấy cảm hứng từ màn hình "Select a course":
/// Gradient Hồng phấn / Xanh lavender / Đào nhạt (hoặc Xanh bạc hà khi Đang học)
/// kèm nút pill đen nhám "Chi tiết →".
class _PastelCourseCard extends StatelessWidget {
  const _PastelCourseCard({
    required this.item,
    required this.colorIndex,
    required this.isOngoing,
    required this.onTap,
  });

  final ScheduleItem item;
  final int colorIndex;
  final bool isOngoing;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final gradient = isOngoing
        ? LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: isDark
                ? const [Color(0xFF153224), Color(0xFF11261C)]
                : const [AppTheme.pastelMintStart, AppTheme.pastelMintEnd],
          )
        : AppTheme.pastelCardGradient(colorIndex, isDark: isDark);

    final titleColor = isDark ? Colors.white : AppTheme.matteBlack;
    final subtitleColor =
        isDark ? Colors.white70 : AppTheme.matteBlack.withValues(alpha: 0.7);

    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(24),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Ink(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            gradient: gradient,
            borderRadius: BorderRadius.circular(24),
            border: isOngoing
                ? Border.all(
                    color: AppTheme.ongoingGreen.withValues(alpha: 0.5),
                    width: 1.4,
                  )
                : null,
          ),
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
                        if (isOngoing) ...[
                          Container(
                            margin: const EdgeInsets.only(bottom: 6),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 9,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: AppTheme.ongoingGreen,
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: const Text(
                              'Đang học',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                        Text(
                          item.courseName,
                          style: TextStyle(
                            color: titleColor,
                            fontSize: 17.5,
                            fontWeight: FontWeight.w800,
                            height: 1.22,
                            letterSpacing: -0.3,
                          ),
                        ),
                        const SizedBox(height: 5),
                        Text(
                          'Phòng ${item.room} · GV: ${item.lecturer}',
                          style: TextStyle(
                            color: subtitleColor,
                            fontSize: 12.5,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 10),
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: isDark
                          ? Colors.white.withValues(alpha: 0.12)
                          : Colors.white.withValues(alpha: 0.85),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      isOngoing
                          ? Icons.play_arrow_rounded
                          : Icons.notifications_none_rounded,
                      size: 19,
                      color: isOngoing ? AppTheme.ongoingGreen : titleColor,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: isDark
                          ? Colors.black.withValues(alpha: 0.25)
                          : Colors.white.withValues(alpha: 0.72),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.schedule_rounded,
                          size: 14,
                          color: titleColor,
                        ),
                        const SizedBox(width: 5),
                        Text(
                          '${item.periodRangeLabel} · ${item.timeRangeLabel}',
                          style: TextStyle(
                            color: titleColor,
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Spacer(),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 7,
                    ),
                    decoration: BoxDecoration(
                      color: isDark
                          ? const Color(0xFF6366F1)
                          : AppTheme.matteBlack,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          'Chi tiết',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        SizedBox(width: 4),
                        Icon(
                          Icons.arrow_forward_rounded,
                          size: 14,
                          color: Colors.white,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
