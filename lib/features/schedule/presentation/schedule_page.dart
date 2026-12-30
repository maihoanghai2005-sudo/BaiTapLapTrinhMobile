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
    // Cập nhật trạng thái "Đang học" định kỳ mỗi 30 giây theo đồng hồ thực tế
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
      // ApiClient xử lý 401 tập trung.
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
    final needReload =
        mode == ScheduleViewMode.today &&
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
      children: [
        _WeekNavigationBar(
          weekStart: _selectedWeekStart,
          onPreviousWeek: () => _changeWeek(-1),
          onNextWeek: () => _changeWeek(1),
          onPickDate: _pickDate,
        ),
        _ModeFilterBar(
          mode: _viewMode,
          onModeChanged: _switchMode,
        ),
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
                  padding: const EdgeInsets.only(bottom: 8, left: 2),
                  child: Row(
                    children: [
                      Text(
                        AppDateFormatter.formatDayHeader(day),
                        style: const TextStyle(
                          color: AppTheme.dayHeaderAccent,
                          fontWeight: FontWeight.w700,
                          fontSize: 13.5,
                        ),
                      ),
                      if (AppDateFormatter.isSameDate(day, now)) ...[
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: AppTheme.hutechBlue.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Text(
                            'Hôm nay',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: AppTheme.hutechBlue,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                ...dayItems.map(
                  (item) => Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: _CourseCard(
                      item: item,
                      isOngoing: item.isOngoingAt(now),
                      onTap: () => _openDetail(item),
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _WeekNavigationBar extends StatelessWidget {
  const _WeekNavigationBar({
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
    final colorScheme = Theme.of(context).colorScheme;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
      color: colorScheme.primaryContainer.withValues(alpha: 0.35),
      child: Row(
        children: [
          IconButton(
            key: const Key('prev_week_button'),
            tooltip: 'Tuần trước',
            onPressed: onPreviousWeek,
            icon: const Icon(Icons.chevron_left),
          ),
          Expanded(
            child: InkWell(
              key: const Key('week_picker_button'),
              borderRadius: BorderRadius.circular(8),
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
                          fontSize: 14,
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
            onPressed: onNextWeek,
            icon: const Icon(Icons.chevron_right),
          ),
        ],
      ),
    );
  }
}

class _ModeFilterBar extends StatelessWidget {
  const _ModeFilterBar({
    required this.mode,
    required this.onModeChanged,
  });

  final ScheduleViewMode mode;
  final ValueChanged<ScheduleViewMode> onModeChanged;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
      child: Row(
        children: [
          _ModeChip(
            key: const Key('mode_week_chip'),
            label: 'Tuần này',
            selected: mode == ScheduleViewMode.week,
            onTap: () => onModeChanged(ScheduleViewMode.week),
          ),
          const SizedBox(width: 10),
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
          ? AppTheme.hutechBlue
          : (isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0)),
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 7),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: selected
                  ? Colors.white
                  : Theme.of(context).colorScheme.onSurface,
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
          fontSize: 13,
          fontStyle: FontStyle.italic,
          color: Theme.of(context).colorScheme.onSurfaceVariant,
        ),
      ),
    );
  }
}

class _CourseCard extends StatelessWidget {
  const _CourseCard({
    required this.item,
    required this.isOngoing,
    required this.onTap,
  });

  final ScheduleItem item;
  final bool isOngoing;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    final cardColor = isOngoing
        ? (isDark
            ? AppTheme.ongoingGreen.withValues(alpha: 0.16)
            : AppTheme.ongoingGreenSurface)
        : theme.cardTheme.color;

    final borderColor = isOngoing
        ? AppTheme.ongoingGreen.withValues(alpha: 0.55)
        : (isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0));

    return Material(
      color: cardColor,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: borderColor),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (isOngoing)
                Container(
                  width: 5,
                  color: AppTheme.ongoingGreen,
                ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Text(
                              item.courseName,
                              style: theme.textTheme.titleSmall?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          if (isOngoing) ...[
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: AppTheme.ongoingGreen
                                    .withValues(alpha: 0.16),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: const Text(
                                'Đang học',
                                style: TextStyle(
                                  color: AppTheme.ongoingGreen,
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        '${item.periodRangeLabel} (${item.timeRangeLabel}) · ${item.room}',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        'GV: ${item.lecturer}',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const Padding(
                padding: EdgeInsets.only(right: 10),
                child: Icon(Icons.chevron_right, size: 20, color: Colors.grey),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
