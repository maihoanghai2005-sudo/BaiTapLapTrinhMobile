class CourseGrade {
  const CourseGrade({
    required this.id,
    required this.courseCode,
    required this.courseName,
    required this.credits,
    required this.processScore,
    required this.finalScore,
    required this.totalScore,
    required this.gpa4,
    required this.letterGrade,
    required this.isNew,
    required this.publishedAt,
  });

  final String id;
  final String courseCode;
  final String courseName;
  final int credits;
  final double processScore;
  final double finalScore;
  final double totalScore;
  final double gpa4;
  final String letterGrade;
  final bool isNew;
  final DateTime publishedAt;

  bool get isPassed => totalScore >= 4.0;

  factory CourseGrade.fromJson(Map<String, dynamic> json) {
    return CourseGrade(
      id: (json['id'] ?? '').toString(),
      courseCode: (json['courseCode'] ?? '').toString(),
      courseName: (json['courseName'] ?? '').toString(),
      credits: (json['credits'] as num?)?.toInt() ?? 3,
      processScore: (json['processScore'] as num?)?.toDouble() ?? 0,
      finalScore: (json['finalScore'] as num?)?.toDouble() ?? 0,
      totalScore: (json['totalScore'] as num?)?.toDouble() ?? 0,
      gpa4: (json['gpa4'] as num?)?.toDouble() ?? 0,
      letterGrade: (json['letterGrade'] ?? '').toString(),
      isNew: json['isNew'] as bool? ?? false,
      publishedAt:
          DateTime.tryParse((json['publishedAt'] ?? '').toString()) ??
              DateTime.now(),
    );
  }
}

class SemesterGrades {
  const SemesterGrades({
    required this.semesterId,
    required this.semesterName,
    required this.courses,
  });

  final String semesterId;
  final String semesterName;
  final List<CourseGrade> courses;

  int get totalCredits =>
      courses.fold<int>(0, (sum, course) => sum + course.credits);

  double get gpa4 {
    if (totalCredits == 0) return 0;
    final weighted = courses.fold<double>(
      0,
      (sum, c) => sum + (c.gpa4 * c.credits),
    );
    return weighted / totalCredits;
  }

  double get average10 {
    if (totalCredits == 0) return 0;
    final weighted = courses.fold<double>(
      0,
      (sum, c) => sum + (c.totalScore * c.credits),
    );
    return weighted / totalCredits;
  }

  factory SemesterGrades.fromJson(Map<String, dynamic> json) {
    final rawCourses = (json['courses'] as List<dynamic>? ?? [])
        .whereType<Map<String, dynamic>>()
        .map(CourseGrade.fromJson)
        .toList();

    return SemesterGrades(
      semesterId: (json['semesterId'] ?? '').toString(),
      semesterName: (json['semesterName'] ?? '').toString(),
      courses: rawCourses,
    );
  }
}
