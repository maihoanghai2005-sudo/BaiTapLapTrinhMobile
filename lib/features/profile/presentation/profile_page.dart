import 'package:material_ui/material_ui.dart';

import '../../../core/config/hutech_links.dart';
import '../../../core/firebase/firebase_service.dart';
import '../../../core/network/api_client.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/theme_controller.dart';
import '../../../data/models/student.dart';
import '../../../data/repositories/auth_repository.dart';

class ProfilePage extends StatefulWidget {
  const ProfilePage({
    super.key,
    required this.student,
    required this.authRepository,
    required this.apiClient,
    required this.themeController,
    required this.onLogout,
  });

  final Student student;
  final AuthRepository authRepository;
  final ApiClient apiClient;
  final ThemeController themeController;
  final Future<void> Function() onLogout;

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  bool _isLoggingOut = false;
  bool _isTesting401 = false;
  bool _isSeedingFirebase = false;

  Future<void> _confirmAndLogout() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Đăng xuất'),
        content: const Text(
          'Token đăng nhập và dữ liệu tin tức đã lưu trên máy sẽ được xóa sạch. Bạn có muốn tiếp tục?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Hủy'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFFDC2626),
            ),
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Đăng xuất'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;
    setState(() => _isLoggingOut = true);
    try {
      await widget.onLogout();
    } finally {
      if (mounted) {
        setState(() => _isLoggingOut = false);
      }
    }
  }

  Future<void> _simulateExpiredSession() async {
    setState(() => _isTesting401 = true);
    try {
      await widget.authRepository.expireCurrentTokenAndVerify();
    } on UnauthorizedException {
      // ApiClient / FirestoreDataSource tự động xóa token và chuyển về màn hình đăng nhập.
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.message)),
      );
    } finally {
      if (mounted) {
        setState(() => _isTesting401 = false);
      }
    }
  }

  Future<void> _seedFirebaseData() async {
    setState(() => _isSeedingFirebase = true);
    try {
      await widget.authRepository.seedFirebaseSampleData();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          backgroundColor: AppTheme.ongoingGreen,
          content: Text(
            'Đã đồng bộ đủ dữ liệu mẫu (24 tin, lịch 3 tuần, lịch thi, điểm) lên Firebase Cloud Firestore!',
          ),
        ),
      );
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.message)),
      );
    } finally {
      if (mounted) {
        setState(() => _isSeedingFirebase = false);
      }
    }
  }

  Future<void> _openPortalLink(String url) async {
    final ok = await HutechLinks.openUrl(url);
    if (!ok && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Không thể mở liên kết: $url')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final initials = widget.student.fullName.trim().isEmpty
        ? 'SV'
        : widget.student.fullName
            .trim()
            .split(RegExp(r'\s+'))
            .last
            .characters
            .first
            .toUpperCase();

    final isDark = theme.brightness == Brightness.dark;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 6, 16, 24),
      children: [
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            gradient: AppTheme.pastelCardGradient(1, isDark: isDark),
            borderRadius: BorderRadius.circular(26),
          ),
          child: Row(
            children: [
              CircleAvatar(
                radius: 32,
                backgroundColor:
                    isDark ? const Color(0xFF6366F1) : AppTheme.matteBlack,
                child: Text(
                  initials,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 24,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.student.fullName,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.2,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'MSSV: ${widget.student.studentId}',
                      style: TextStyle(
                        color: isDark ? Colors.white : AppTheme.matteBlack,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Lớp: ${widget.student.className}',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: isDark
                            ? Colors.white70
                            : AppTheme.matteBlack.withValues(alpha: 0.7),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        Card(
          child: Column(
            children: [
              _InfoTile(
                icon: Icons.school_outlined,
                label: 'Khoa / Viện',
                value: widget.student.faculty,
                trailing: const Icon(Icons.open_in_new, size: 18),
                onTap: () => _openPortalLink(HutechLinks.facultyIt),
              ),
              const Divider(height: 1),
              _InfoTile(
                icon: Icons.email_outlined,
                label: 'Email sinh viên',
                value: widget.student.email,
                trailing: const Icon(Icons.mail_outline, size: 18),
                onTap: () => _openPortalLink('mailto:${widget.student.email}'),
              ),
              const Divider(height: 1),
              _InfoTile(
                icon: Icons.calendar_today_outlined,
                label: 'Khóa học',
                value: widget.student.academicYear,
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        Card(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 6),
                child: Text(
                  'Cổng tiện ích sinh viên HUTECH',
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              _PortalLinkTile(
                icon: Icons.language_outlined,
                title: 'Cổng Sinh viên E-HUTECH',
                subtitle: 'sinhvien.hutech.edu.vn',
                onTap: () => _openPortalLink(HutechLinks.studentPortal),
              ),
              const Divider(height: 1),
              _PortalLinkTile(
                icon: Icons.edit_calendar_outlined,
                title: 'Phòng Đào tạo & Đăng ký học phần',
                subtitle: 'daotao.hutech.edu.vn',
                onTap: () => _openPortalLink(HutechLinks.academicPortal),
              ),
              const Divider(height: 1),
              _PortalLinkTile(
                icon: Icons.account_balance_wallet_outlined,
                title: 'Tra cứu & Nộp học phí trực tuyến',
                subtitle: 'hocphi.hutech.edu.vn',
                onTap: () => _openPortalLink(HutechLinks.tuitionPortal),
              ),
              const Divider(height: 1),
              _PortalLinkTile(
                icon: Icons.menu_book_outlined,
                title: 'Thư viện số HUTECH',
                subtitle: 'lib.hutech.edu.vn',
                onTap: () => _openPortalLink(HutechLinks.library),
              ),
              const Divider(height: 1),
              _PortalLinkTile(
                icon: Icons.support_agent_outlined,
                title: 'Phòng Công tác Sinh viên',
                subtitle: 'hutech.edu.vn/phongctsv',
                onTap: () => _openPortalLink(HutechLinks.studentAffairs),
              ),
              const Divider(height: 1),
              _PortalLinkTile(
                icon: Icons.work_outline,
                title: 'Hợp tác Doanh nghiệp & Việc làm',
                subtitle: 'hutech.edu.vn/qhdn',
                onTap: () => _openPortalLink(HutechLinks.careerAndBusiness),
              ),
              const Divider(height: 1),
              _PortalLinkTile(
                icon: Icons.groups_outlined,
                title: 'Đoàn TN – Hội Sinh viên HUTECH',
                subtitle: 'doanhoihutech.vn',
                onTap: () => _openPortalLink(HutechLinks.youthUnion),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        ValueListenableBuilder<ThemeMode>(
          valueListenable: widget.themeController,
          builder: (context, mode, _) {
            return Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Giao diện ứng dụng',
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 10),
                    SizedBox(
                      width: double.infinity,
                      child: SegmentedButton<ThemeMode>(
                        segments: const [
                          ButtonSegment<ThemeMode>(
                            value: ThemeMode.system,
                            label: Text('Hệ thống'),
                            icon: Icon(Icons.brightness_auto, size: 16),
                          ),
                          ButtonSegment<ThemeMode>(
                            value: ThemeMode.light,
                            label: Text('Sáng'),
                            icon: Icon(Icons.light_mode, size: 16),
                          ),
                          ButtonSegment<ThemeMode>(
                            value: ThemeMode.dark,
                            label: Text('Tối'),
                            icon: Icon(Icons.dark_mode, size: 16),
                          ),
                        ],
                        selected: {mode},
                        onSelectionChanged: (selection) {
                          widget.themeController.setThemeMode(selection.first);
                        },
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
        const SizedBox(height: 14),
        Card(
          child: Column(
            children: [
              ListTile(
                leading: Icon(
                  widget.authRepository.isUsingFirebase
                      ? Icons.cloud_done_outlined
                      : Icons.dns_outlined,
                  color: widget.authRepository.isUsingFirebase
                      ? AppTheme.ongoingGreen
                      : AppTheme.hutechBlue,
                ),
                title: Text(
                  widget.authRepository.isUsingFirebase
                      ? 'Firebase Cloud Firestore'
                      : 'Máy chủ API cục bộ',
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                subtitle: Text(
                  widget.authRepository.isUsingFirebase
                      ? 'Project: ${FirebaseService.projectId ?? 'đã kết nối'} · Dữ liệu lưu trực tiếp trên web Firebase'
                      : 'Chưa có android/app/google-services.json · Đang dùng ${widget.authRepository.currentBaseUrl}',
                ),
              ),
              if (widget.authRepository.isUsingFirebase) ...[
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(
                    Icons.cloud_upload_outlined,
                    color: AppTheme.hutechBlue,
                  ),
                  title: const Text('Đồng bộ dữ liệu mẫu lên Firebase'),
                  subtitle: const Text(
                    'Nạp 24 tin tức, lịch học 3 tuần, lịch thi & điểm thi vào Firestore',
                  ),
                  trailing: _isSeedingFirebase
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.chevron_right),
                  onTap: _isSeedingFirebase ? null : _seedFirebaseData,
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 14),
        Card(
          child: ListTile(
            leading: const Icon(
              Icons.lock_clock_outlined,
              color: Color(0xFFD97706),
            ),
            title: const Text('Kiểm thử phiên hết hạn (HTTP 401)'),
            subtitle: const Text(
              'Hủy token trên máy chủ để kiểm tra tự động quay về Đăng nhập',
            ),
            trailing: _isTesting401
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.chevron_right),
            onTap: _isTesting401 ? null : _simulateExpiredSession,
          ),
        ),
        const SizedBox(height: 22),
        FilledButton.icon(
          key: const Key('logout_button'),
          style: FilledButton.styleFrom(
            backgroundColor: const Color(0xFFDC2626),
            foregroundColor: Colors.white,
          ),
          onPressed: _isLoggingOut ? null : _confirmAndLogout,
          icon: _isLoggingOut
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                  ),
                )
              : const Icon(Icons.logout_rounded),
          label: const Text('Đăng xuất'),
        ),
      ],
    );
  }
}

class _InfoTile extends StatelessWidget {
  const _InfoTile({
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
        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              fontWeight: FontWeight.w600,
            ),
      ),
      trailing: trailing,
    );
  }
}

class _PortalLinkTile extends StatelessWidget {
  const _PortalLinkTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      dense: true,
      leading: Icon(icon, color: AppTheme.hutechBlue),
      title: Text(
        title,
        style: const TextStyle(fontWeight: FontWeight.w600),
      ),
      subtitle: Text(subtitle),
      trailing: const Icon(Icons.open_in_new, size: 18),
      onTap: onTap,
    );
  }
}
