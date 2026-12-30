import '../../core/network/api_client.dart';
import '../datasources/firestore_data_source.dart';
import '../models/attendance_record.dart';

class AttendanceRepository {
  AttendanceRepository({
    required this._apiClient,
    this.firestoreDataSource,
  });

  final ApiClient _apiClient;
  final FirestoreDataSource? firestoreDataSource;

  Future<AttendanceOverview> fetchOverview() async {
    if (firestoreDataSource != null) {
      return firestoreDataSource!.fetchAttendanceOverview();
    }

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
    if (firestoreDataSource != null) {
      try {
        return await firestoreDataSource!.checkInAttendance(qrCode);
      } on UnauthorizedException {
        rethrow;
      } on ApiException catch (e) {
        return AttendanceCheckInResult(success: false, message: e.message);
      }
    }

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
