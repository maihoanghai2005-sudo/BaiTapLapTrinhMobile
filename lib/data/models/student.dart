class Student {
  const Student({
    required this.studentId,
    required this.fullName,
    required this.className,
    required this.faculty,
    required this.email,
    required this.academicYear,
  });

  final String studentId;
  final String fullName;
  final String className;
  final String faculty;
  final String email;
  final String academicYear;

  factory Student.fromJson(Map<String, dynamic> json) {
    return Student(
      studentId: (json['studentId'] ?? '').toString(),
      fullName: (json['fullName'] ?? '').toString(),
      className: (json['className'] ?? '').toString(),
      faculty: (json['faculty'] ?? '').toString(),
      email: (json['email'] ?? '').toString(),
      academicYear: (json['academicYear'] ?? '').toString(),
    );
  }

  Map<String, dynamic> toJson() => {
        'studentId': studentId,
        'fullName': fullName,
        'className': className,
        'faculty': faculty,
        'email': email,
        'academicYear': academicYear,
      };
}
