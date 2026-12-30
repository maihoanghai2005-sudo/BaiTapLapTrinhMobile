import '../../core/network/api_client.dart';
import '../models/grade_record.dart';

class GradeRepository {
  GradeRepository({required this._apiClient});

  final ApiClient _apiClient;

  Future<List<SemesterGrades>> fetchGrades() async {
    final response = await _apiClient.get('/api/grades');
    return (response['semesters'] as List<dynamic>? ?? [])
        .whereType<Map<String, dynamic>>()
        .map(SemesterGrades.fromJson)
        .toList();
  }

  Future<CourseGrade> publishDemoGrade() async {
    final response = await _apiClient.post('/api/grades/publish-demo');
    final gradeJson = response['grade'];
    if (gradeJson is Map<String, dynamic>) {
      return CourseGrade.fromJson(gradeJson);
    }
    throw const ApiException('Không thể công bố điểm mẫu.');
  }
}
