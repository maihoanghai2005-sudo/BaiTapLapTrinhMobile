import 'package:material_ui/material_ui.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../../../core/network/api_client.dart';
import '../../../core/notifications/app_notification_service.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/date_formatter.dart';
import '../../../data/models/attendance_record.dart';
import '../../../data/repositories/attendance_repository.dart';

class QrAttendancePage extends StatefulWidget {
  const QrAttendancePage({
    super.key,
    required this.attendanceRepository,
    required this.notificationService,
    this.enableCamera = true,
  });

  final AttendanceRepository attendanceRepository;
  final AppNotificationService notificationService;

  /// Đặt `false` trong unit/widget test để tránh khởi tạo camera phần cứng.
  final bool enableCamera;

  @override
  State<QrAttendancePage> createState() => _QrAttendancePageState();
}

class _QrAttendancePageState extends State<QrAttendancePage>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;
  final TextEditingController _manualQrController = TextEditingController();
  MobileScannerController? _scannerController;

  List<AttendanceRecord> _records = [];
  List<SampleQrCode> _samples = [];
  bool _isLoading = true;
  bool _isSubmitting = false;
  bool _cameraActive = false;
  bool _torchOn = false;
  String? _lastScannedCode;
  AttendanceCheckInResult? _lastResult;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _loadOverview();
  }

  @override
  void dispose() {
    _scannerController?.dispose();
    _manualQrController.dispose();
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _loadOverview() async {
    setState(() => _isLoading = true);
    try {
      final overview = await widget.attendanceRepository.fetchOverview();
      if (!mounted) return;
      setState(() {
        _records = overview.records;
        _samples = overview.sampleQrCodes;
        _isLoading = false;
      });
    } on UnauthorizedException {
      // ApiClient xử lý 401 tập trung.
    } catch (_) {
      if (!mounted) return;
      setState(() => _isLoading = false);
    }
  }

  void _toggleCamera() {
    if (!widget.enableCamera) return;
    if (_cameraActive) {
      _scannerController?.dispose();
      _scannerController = null;
      setState(() {
        _cameraActive = false;
        _torchOn = false;
      });
    } else {
      _scannerController = MobileScannerController(
        detectionSpeed: DetectionSpeed.noDuplicates,
      );
      setState(() {
        _cameraActive = true;
        _lastScannedCode = null;
      });
    }
  }

  Future<void> _handleCheckIn(String rawCode) async {
    final code = rawCode.trim();
    if (code.isEmpty || _isSubmitting) return;

    setState(() {
      _isSubmitting = true;
      _lastScannedCode = code;
    });

    try {
      final result = await widget.attendanceRepository.checkIn(code);
      if (!mounted) return;

      setState(() {
        _lastResult = result;
        if (result.success && result.record != null) {
          _records = [result.record!, ..._records];
        }
      });

      await widget.notificationService.notify(
        type: result.success
            ? AppNotificationType.attendanceSuccess
            : AppNotificationType.attendanceFailure,
        title: result.success ? 'Điểm danh thành công' : 'Điểm danh thất bại',
        body: result.message,
      );

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor:
              result.success ? AppTheme.ongoingGreen : const Color(0xFFDC2626),
          content: Text(result.message),
        ),
      );
    } on UnauthorizedException {
      // ApiClient xử lý tập trung.
    } finally {
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
    }
  }

  void _onCameraDetect(BarcodeCapture capture) {
    if (_isSubmitting) return;
    for (final barcode in capture.barcodes) {
      final value = barcode.rawValue;
      if (value != null && value.isNotEmpty && value != _lastScannedCode) {
        _handleCheckIn(value);
        break;
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      decoration: AppTheme.pageBackground(context),
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          title: const Text('Điểm danh QR'),
          bottom: TabBar(
            controller: _tabController,
            labelColor: isDark ? Colors.white : AppTheme.matteBlack,
            unselectedLabelColor:
                isDark ? Colors.white60 : const Color(0xFF6B7280),
            indicatorColor: isDark ? const Color(0xFF9EA9FF) : AppTheme.matteBlack,
            tabs: [
              const Tab(icon: Icon(Icons.qr_code_scanner), text: 'Quét mã QR'),
              Tab(
                icon: const Icon(Icons.history),
                text: 'Lịch sử (${_records.length})',
              ),
            ],
          ),
        ),
        body: TabBarView(
          controller: _tabController,
          children: [
            _buildScannerTab(),
            _buildHistoryTab(),
          ],
        ),
      ),
    );
  }

  Widget _buildScannerTab() {
    final theme = Theme.of(context);

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          clipBehavior: Clip.antiAlias,
          child: Column(
            children: [
              SizedBox(
                height: 240,
                width: double.infinity,
                child: _cameraActive && _scannerController != null
                    ? Stack(
                        fit: StackFit.expand,
                        children: [
                          MobileScanner(
                            controller: _scannerController,
                            onDetect: _onCameraDetect,
                            errorBuilder: (context, error) {
                              return Center(
                                child: Padding(
                                  padding: const EdgeInsets.all(16),
                                  child: Text(
                                    'Không thể mở camera (${error.errorCode.name}).\n'
                                    'Bạn có thể dùng chế độ Quét mã QR mẫu bên dưới trên máy ảo.',
                                    textAlign: TextAlign.center,
                                  ),
                                ),
                              );
                            },
                          ),
                          Center(
                            child: Container(
                              width: 170,
                              height: 170,
                              decoration: BoxDecoration(
                                border: Border.all(
                                  color: Colors.white,
                                  width: 2.5,
                                ),
                                borderRadius: BorderRadius.circular(16),
                              ),
                            ),
                          ),
                          Positioned(
                            right: 10,
                            top: 10,
                            child: IconButton.filledTonal(
                              tooltip: 'Bật/tắt đèn flash',
                              onPressed: () {
                                _scannerController?.toggleTorch();
                                setState(() => _torchOn = !_torchOn);
                              },
                              icon: Icon(
                                _torchOn ? Icons.flash_on : Icons.flash_off,
                              ),
                            ),
                          ),
                        ],
                      )
                    : Container(
                        color: AppTheme.hutechBlue.withValues(alpha: 0.08),
                        padding: const EdgeInsets.all(20),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(
                              Icons.qr_code_scanner_rounded,
                              size: 62,
                              color: AppTheme.hutechBlue,
                            ),
                            const SizedBox(height: 12),
                            Text(
                              'Quét mã QR do giảng viên trình chiếu trên lớp',
                              textAlign: TextAlign.center,
                              style: theme.textTheme.titleSmall?.copyWith(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 14),
                            FilledButton.icon(
                              onPressed:
                                  widget.enableCamera ? _toggleCamera : null,
                              icon: const Icon(Icons.camera_alt_outlined),
                              label: const Text('Mở Camera quét QR'),
                            ),
                          ],
                        ),
                      ),
              ),
              if (_cameraActive)
                Padding(
                  padding: const EdgeInsets.all(10),
                  child: OutlinedButton.icon(
                    onPressed: _toggleCamera,
                    icon: const Icon(Icons.videocam_off_outlined),
                    label: const Text('Tắt Camera'),
                  ),
                ),
            ],
          ),
        ),
        if (_lastResult != null) ...[
          const SizedBox(height: 12),
          Container(
            key: const Key('attendance_result_banner'),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: _lastResult!.success
                  ? AppTheme.ongoingGreenSurface
                  : const Color(0xFFFEE2E2),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: _lastResult!.success
                    ? AppTheme.ongoingGreen
                    : const Color(0xFFDC2626),
              ),
            ),
            child: Row(
              children: [
                Icon(
                  _lastResult!.success
                      ? Icons.check_circle_rounded
                      : Icons.error_rounded,
                  color: _lastResult!.success
                      ? AppTheme.ongoingGreen
                      : const Color(0xFFDC2626),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    _lastResult!.message,
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      color: _lastResult!.success
                          ? const Color(0xFF166534)
                          : const Color(0xFF991B1B),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
        const SizedBox(height: 16),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Nhập mã QR thủ công / Kiểm thử trên máy ảo',
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        key: const Key('manual_qr_input'),
                        controller: _manualQrController,
                        decoration: const InputDecoration(
                          hintText: 'Dán chuỗi mã QR điểm danh...',
                          isDense: true,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    FilledButton(
                      key: const Key('manual_qr_submit'),
                      style: FilledButton.styleFrom(
                        minimumSize: const Size(86, 46),
                      ),
                      onPressed: _isSubmitting
                          ? null
                          : () => _handleCheckIn(_manualQrController.text),
                      child: _isSubmitting
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Text('Gửi'),
                    ),
                  ],
                ),
                if (_samples.isNotEmpty) ...[
                  const SizedBox(height: 14),
                  Text(
                    'Chạm nhanh mã QR mẫu để thử thông báo thành công / thất bại:',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 8),
                  ..._samples.map(
                    (sample) => Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          alignment: Alignment.centerLeft,
                          minimumSize: const Size.fromHeight(44),
                          foregroundColor: sample.isValid
                              ? AppTheme.ongoingGreen
                              : const Color(0xFFDC2626),
                        ),
                        onPressed: _isSubmitting
                            ? null
                            : () {
                                _manualQrController.text = sample.qrCode;
                                _handleCheckIn(sample.qrCode);
                              },
                        icon: Icon(
                          sample.isValid
                              ? Icons.qr_code_2
                              : Icons.timer_off_outlined,
                        ),
                        label: Text(sample.label),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildHistoryTab() {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_records.isEmpty) {
      return const Center(child: Text('Chưa có lịch sử điểm danh nào.'));
    }

    return RefreshIndicator(
      onRefresh: _loadOverview,
      child: ListView.separated(
        padding: const EdgeInsets.all(16),
        itemCount: _records.length,
        separatorBuilder: (_, _) => const SizedBox(height: 10),
        itemBuilder: (context, index) {
          final record = _records[index];
          return Card(
            margin: EdgeInsets.zero,
            child: ListTile(
              leading: const CircleAvatar(
                backgroundColor: AppTheme.ongoingGreenSurface,
                child: Icon(
                  Icons.check_circle_outline,
                  color: AppTheme.ongoingGreen,
                ),
              ),
              title: Text(
                record.courseName,
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              subtitle: Text(
                '${record.courseCode} · Phòng ${record.room}\n'
                '${AppDateFormatter.formatTimeHm(record.checkedInAt)} · ${AppDateFormatter.formatFullDate(record.checkedInAt)}',
              ),
              isThreeLine: true,
              trailing: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: AppTheme.ongoingGreenSurface,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  record.status,
                  style: const TextStyle(
                    color: AppTheme.ongoingGreen,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
