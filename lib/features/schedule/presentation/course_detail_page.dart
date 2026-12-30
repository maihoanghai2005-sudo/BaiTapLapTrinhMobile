import 'package:material_ui/material_ui.dart';

import '../../../core/config/hutech_links.dart';
import '../../../core/config/period_schedule_config.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/date_formatter.dart';
import '../../../data/models/schedule_item.dart';

class CourseDetailPage extends StatelessWidget {
  const CourseDetailPage({
    super.key,
    required this.item,
    this.now,
  });

  final ScheduleItem item;
  final DateTime? now;

  @override
  Widget build(BuildContext context) {
    final status = item.statusAt(now);
    final (statusLabel, statusBg, statusFg) = switch (status) {
      CourseSessionStatus.ongoing => (
          'Đang học',
          AppTheme.ongoingGreenSurface,
          AppTheme.ongoingGreen,
        ),
      CourseSessionStatus.upcoming => (
          'Sắp học',
          const Color(0xFFE0F2FE),
          AppTheme.hutechBlue,
        ),
      CourseSessionStatus.completed => (
          'Đã kết thúc',
          const Color(0xFFF1F5F9),
          const Color(0xFF475569),
        ),
    };

    return Container(
      decoration: AppTheme.pageBackground(context),
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          title: const Text('Chi tiết môn học'),
        ),
        body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: AppTheme.hutechBlue.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          item.courseCode,
                          style: const TextStyle(
                            color: AppTheme.hutechBlue,
                            fontWeight: FontWeight.w700,
                            fontSize: 12.5,
                          ),
                        ),
                      ),
                      const Spacer(),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: statusBg,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          statusLabel,
                          style: TextStyle(
                            color: statusFg,
                            fontWeight: FontWeight.w700,
                            fontSize: 12,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(
                    item.courseName,
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    '${item.credits} tín chỉ · Nhóm lớp ${item.classGroup}',
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: Column(
              children: [
                _DetailRow(
                  icon: Icons.calendar_today_outlined,
                  label: 'Ngày học',
                  value:
                      '${AppDateFormatter.weekdayNameVi(item.date.weekday)}, ${AppDateFormatter.formatFullDate(item.date)}',
                ),
                const Divider(height: 1),
                _DetailRow(
                  icon: Icons.schedule_outlined,
                  label: 'Tiết học',
                  value: '${item.periodRangeLabel} (${item.timeRangeLabel})',
                ),
                const Divider(height: 1),
                _DetailRow(
                  icon: Icons.meeting_room_outlined,
                  label: 'Phòng học',
                  value: item.room,
                ),
                const Divider(height: 1),
                _DetailRow(
                  icon: Icons.location_on_outlined,
                  label: 'Cơ sở (chạm để mở bản đồ)',
                  value: item.campus,
                  trailing: const Icon(
                    Icons.map_outlined,
                    color: AppTheme.hutechBlue,
                  ),
                  onTap: () => _openExternalLink(
                    context,
                    HutechLinks.campusMapUrl(item.campus),
                  ),
                ),
                const Divider(height: 1),
                _DetailRow(
                  icon: Icons.person_outline,
                  label: 'Giảng viên',
                  value: item.lecturer,
                ),
              ],
            ),
          ),
          if (item.notes.isNotEmpty) ...[
            const SizedBox(height: 12),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(
                          Icons.notes_outlined,
                          size: 20,
                          color: AppTheme.hutechBlue,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          'Ghi chú buổi học',
                          style: Theme.of(context).textTheme.titleSmall?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(item.notes),
                  ],
                ),
              ),
            ),
          ],
          const SizedBox(height: 12),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(
                    Icons.school_outlined,
                    color: AppTheme.hutechBlue,
                  ),
                  title: const Text('Cổng Đào tạo HUTECH'),
                  subtitle: const Text('Tra cứu lịch học, lịch thi, đăng ký học phần'),
                  trailing: const Icon(Icons.open_in_new, size: 18),
                  onTap: () => _openExternalLink(
                    context,
                    HutechLinks.academicPortal,
                  ),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(
                    Icons.account_box_outlined,
                    color: AppTheme.hutechBlue,
                  ),
                  title: const Text('Cổng Sinh viên E-HUTECH'),
                  subtitle: const Text('Xem thông báo và tiện ích sinh viên'),
                  trailing: const Icon(Icons.open_in_new, size: 18),
                  onTap: () => _openExternalLink(
                    context,
                    HutechLinks.studentPortal,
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

  Future<void> _openExternalLink(BuildContext context, String url) async {
    final ok = await HutechLinks.openUrl(url);
    if (!ok && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Không thể mở liên kết: $url')),
      );
    }
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({
    required this.icon,
    required this.label,
    required this.value,
    this.trailing,
    this.onTap,
  });

  final IconData icon;
  final String label;
  final String value;
  final Widget? trailing;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      onTap: onTap,
      leading: Icon(icon, color: AppTheme.hutechBlue),
      title: Text(
        label,
        style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
      ),
      subtitle: Text(
        value,
        style: Theme.of(context).textTheme.bodyLarge?.copyWith(
              fontWeight: FontWeight.w600,
            ),
      ),
      trailing: trailing,
    );
  }
}
