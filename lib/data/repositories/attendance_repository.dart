import '../../core/network/api_client.dart';
import '../models/attendance_record.dart';

class AttendanceRepository {
  AttendanceRepository({required this._apiClient});

  final ApiClient _apiClient;

  Future<AttendanceOverview> fetchOverview() async {
    final response = await _apiClient.get('/api/attendance');
    final records = (response['records'] as List<dynamic>? ?? [])
        .whereType<Map<String, dynamic>>()
        .map(AttendanceRecord.fromJson)
        .toList();
    final samples = (response['activeQrSamples'] as List<dynamic>? ?? [])
        .whereType<Map<String, dynamic>>()
        .map(SampleQrCode.fromJson)
        .toList();
    return AttendanceOverview(records: records, sampleQrCodes: samples);
  }

  Future<AttendanceCheckInResult> checkIn(String qrCode) async {
    try {
      final response = await _apiClient.post(
        '/api/attendance/checkin',
        body: {'qrCode': qrCode},
      );
      final recordJson = response['record'];
      return AttendanceCheckInResult(
        success: response['success'] as bool? ?? true,
        message: (response['message'] ?? 'Điểm danh thành công.').toString(),
        record: recordJson is Map<String, dynamic>
            ? AttendanceRecord.fromJson(recordJson)
            : null,
      );
    } on UnauthorizedException {
      rethrow;
    } on ApiException catch (e) {
      return AttendanceCheckInResult(
        success: false,
        message: e.message,
      );
    }
  }
}
