import '../../core/network/api_client.dart';
import '../../core/utils/date_formatter.dart';
import '../datasources/firestore_data_source.dart';
import '../models/schedule_item.dart';

class ScheduleRepository {
  ScheduleRepository({
    required this._apiClient,
    this.firestoreDataSource,
  });

  final ApiClient _apiClient;
  final FirestoreDataSource? firestoreDataSource;

  Future<List<ScheduleItem>> fetchWeekSchedule(DateTime weekStart) async {
    if (firestoreDataSource != null) {
      return firestoreDataSource!.fetchWeekSchedule(weekStart);
    }

    final monday = AppDateFormatter.startOfWeek(weekStart);
    final response = await _apiClient.get(
      '/api/schedule',
      queryParameters: {
        'weekStart': AppDateFormatter.formatDateOnlyIso(monday),
      },
    );

    final rawItems = (response['items'] as List<dynamic>? ?? [])
        .whereType<Map<String, dynamic>>()
        .toList();

    final items = rawItems.map(ScheduleItem.fromJson).toList()
      ..sort((a, b) {
        final dateDiff = a.date.compareTo(b.date);
        if (dateDiff != 0) return dateDiff;
        return a.startPeriod.compareTo(b.startPeriod);
      });

    return items;
  }
}
