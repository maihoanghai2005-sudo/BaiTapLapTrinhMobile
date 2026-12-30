import 'package:material_ui/material_ui.dart';

import '../../../core/notifications/app_notification_service.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/date_formatter.dart';

class NotificationsPage extends StatefulWidget {
  const NotificationsPage({
    super.key,
    required this.notificationService,
    required this.onOpenTarget,
    this.onSimulateBreakingNews,
  });

  final AppNotificationService notificationService;
  final ValueChanged<AppNotificationType> onOpenTarget;
  final Future<void> Function()? onSimulateBreakingNews;

  @override
  State<NotificationsPage> createState() => _NotificationsPageState();
}

class _NotificationsPageState extends State<NotificationsPage> {
  AppNotificationType? _selectedFilter;
  bool _isPublishingNews = false;

  Future<void> _triggerDemoNews() async {
    if (widget.onSimulateBreakingNews == null || _isPublishingNews) return;
    setState(() => _isPublishingNews = true);
    try {
      await widget.onSimulateBreakingNews!();
    } finally {
      if (mounted) {
        setState(() => _isPublishingNews = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: AppTheme.pageBackground(context),
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          title: const Text('Trung tâm thông báo'),
          actions: [
            if (widget.onSimulateBreakingNews != null)
              IconButton(
                key: const Key('simulate_news_notif_btn'),
                tooltip: 'Giả lập có tin tức mới',
                onPressed: _isPublishingNews ? null : _triggerDemoNews,
                icon: _isPublishingNews
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.campaign_outlined),
              ),
            IconButton(
              tooltip: 'Đánh dấu tất cả đã đọc',
              onPressed: widget.notificationService.markAllAsRead,
              icon: const Icon(Icons.done_all),
            ),
          ],
        ),
        body: ListenableBuilder(
        listenable: widget.notificationService,
        builder: (context, _) {
          final all = widget.notificationService.items;
          final items = _selectedFilter == null
              ? all
              : all.where((item) {
                  if (_selectedFilter == AppNotificationType.attendanceSuccess) {
                    return item.type == AppNotificationType.attendanceSuccess ||
                        item.type == AppNotificationType.attendanceFailure;
                  }
                  return item.type == _selectedFilter;
                }).toList();

          return Column(
            children: [
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                child: Row(
                  children: [
                    ChoiceChip(
                      label: Text('Tất cả (${all.length})'),
                      selected: _selectedFilter == null,
                      onSelected: (_) => setState(() => _selectedFilter = null),
                    ),
                    const SizedBox(width: 8),
                    ChoiceChip(
                      label: const Text('Tin tức'),
                      selected: _selectedFilter == AppNotificationType.news,
                      onSelected: (_) => setState(
                        () => _selectedFilter = AppNotificationType.news,
                      ),
                    ),
                    const SizedBox(width: 8),
                    ChoiceChip(
                      label: const Text('Lịch thi'),
                      selected: _selectedFilter == AppNotificationType.exam,
                      onSelected: (_) => setState(
                        () => _selectedFilter = AppNotificationType.exam,
                      ),
                    ),
                    const SizedBox(width: 8),
                    ChoiceChip(
                      label: const Text('Điểm danh'),
                      selected: _selectedFilter ==
                          AppNotificationType.attendanceSuccess,
                      onSelected: (_) => setState(
                        () => _selectedFilter =
                            AppNotificationType.attendanceSuccess,
                      ),
                    ),
                    const SizedBox(width: 8),
                    ChoiceChip(
                      label: const Text('Điểm thi'),
                      selected: _selectedFilter == AppNotificationType.grade,
                      onSelected: (_) => setState(
                        () => _selectedFilter = AppNotificationType.grade,
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: items.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.notifications_none,
                              size: 54,
                              color: Colors.grey,
                            ),
                            const SizedBox(height: 10),
                            const Text('Chưa có thông báo nào.'),
                            if (widget.onSimulateBreakingNews != null) ...[
                              const SizedBox(height: 14),
                              OutlinedButton.icon(
                                onPressed: _triggerDemoNews,
                                icon: const Icon(Icons.campaign_outlined),
                                label: const Text('Thử phát thông báo tin mới'),
                              ),
                            ],
                          ],
                        ),
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
                        itemCount: items.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 10),
                        itemBuilder: (context, index) {
                          final item = items[index];
                          return _NotificationCard(
                            item: item,
                            onTap: () {
                              widget.notificationService.markAsRead(item.id);
                              widget.onOpenTarget(item.type);
                            },
                          );
                        },
                      ),
              ),
            ],
          );
        },
      ),
    ),
    );
  }
}

class _NotificationCard extends StatelessWidget {
  const _NotificationCard({
    required this.item,
    required this.onTap,
  });

  final AppNotificationItem item;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final (icon, color) = switch (item.type) {
      AppNotificationType.news => (Icons.newspaper_outlined, AppTheme.hutechBlue),
      AppNotificationType.exam => (Icons.event_note_outlined, const Color(0xFFD97706)),
      AppNotificationType.attendanceSuccess => (
          Icons.qr_code_2_rounded,
          AppTheme.ongoingGreen,
        ),
      AppNotificationType.attendanceFailure => (
          Icons.error_outline_rounded,
          const Color(0xFFDC2626),
        ),
      AppNotificationType.grade => (Icons.workspace_premium_outlined, const Color(0xFF7C3AED)),
    };

    return Card(
      margin: EdgeInsets.zero,
      color: item.isRead
          ? null
          : AppTheme.hutechBlue.withValues(alpha: 0.06),
      child: ListTile(
        onTap: onTap,
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        leading: CircleAvatar(
          backgroundColor: color.withValues(alpha: 0.14),
          child: Icon(icon, color: color),
        ),
        title: Row(
          children: [
            Expanded(
              child: Text(
                item.title,
                style: TextStyle(
                  fontWeight: item.isRead ? FontWeight.w600 : FontWeight.w800,
                ),
              ),
            ),
            if (!item.isRead)
              Container(
                width: 8,
                height: 8,
                decoration: const BoxDecoration(
                  color: AppTheme.hutechBlue,
                  shape: BoxShape.circle,
                ),
              ),
          ],
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(item.body),
              const SizedBox(height: 4),
              Text(
                '${AppDateFormatter.formatTimeHm(item.createdAt)} · ${AppDateFormatter.formatFullDate(item.createdAt)}',
                style: TextStyle(
                  fontSize: 11.5,
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
