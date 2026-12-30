import '../../core/network/api_client.dart';
import '../datasources/firestore_data_source.dart';
import '../models/grade_record.dart';

class GradeRepository {
  GradeRepository({
    required this._apiClient,
    this.firestoreDataSource,
  });

  final ApiClient _apiClient;
  final FirestoreDataSource? firestoreDataSource;

  Future<List<SemesterGrades>> fetchGrades() async {
    if (firestoreDataSource != null) {
      return firestoreDataSource!.fetchGrades();
    }

    final response = await _apiClient.get('/api/grades');
    return (response['semesters'] as List<dynamic>? ?? [])
        .whereType<Map<String, dynamic>>()
        .map(SemesterGrades.fromJson)
        .toList();
  }

  Future<CourseGrade> publishDemoGrade() async {
    if (firestoreDataSource != null) {
      return firestoreDataSource!.publishDemoGrade();
    }

    final response = await _apiClient.post('/api/grades/publish-demo');
    final gradeJson = response['grade'];
    if (gradeJson is Map<String, dynamic>) {
      return CourseGrade.fromJson(gradeJson);
    }
    throw const ApiException('Không thể công bố điểm mẫu.');
  }
}
