import '../../core/network/api_client.dart';
import '../datasources/firestore_data_source.dart';
import '../models/exam_schedule.dart';

class ExamRepository {
  ExamRepository({
    required this._apiClient,
    this.firestoreDataSource,
  });

  final ApiClient _apiClient;
  final FirestoreDataSource? firestoreDataSource;

  Future<List<ExamSchedule>> fetchExams() async {
    if (firestoreDataSource != null) {
      return firestoreDataSource!.fetchExams();
    }

    final response = await _apiClient.get('/api/exams');
    final rawItems = (response['items'] as List<dynamic>? ?? [])
        .whereType<Map<String, dynamic>>()
        .toList();
    final exams = rawItems.map(ExamSchedule.fromJson).toList()
      ..sort((a, b) => a.examDate.compareTo(b.examDate));
    return exams;
  }
}
