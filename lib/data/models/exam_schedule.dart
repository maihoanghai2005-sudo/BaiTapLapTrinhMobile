class ExamSchedule {
  const ExamSchedule({
    required this.id,
    required this.courseCode,
    required this.courseName,
    required this.examDate,
    required this.startTime,
    required this.durationMinutes,
    required this.room,
    required this.campus,
    required this.seatNumber,
    required this.examType,
    required this.notes,
  });

  final String id;
  final String courseCode;
  final String courseName;
  final DateTime examDate;
  final String startTime;
  final int durationMinutes;
  final String room;
  final String campus;
  final String seatNumber;
  final String examType;
  final String notes;

  int daysUntil([DateTime? now]) {
    final ref = now ?? DateTime.now();
    final today = DateTime(ref.year, ref.month, ref.day);
    final examDay = DateTime(examDate.year, examDate.month, examDate.day);
    return examDay.difference(today).inDays;
  }

  bool isUpcoming([DateTime? now]) => daysUntil(now) >= 0;

  factory ExamSchedule.fromJson(Map<String, dynamic> json) {
    final rawDate = (json['examDate'] ?? '').toString();
    final parts = rawDate.split('-');
    final parsedDate = parts.length == 3
        ? DateTime(
            int.tryParse(parts[0]) ?? DateTime.now().year,
            int.tryParse(parts[1]) ?? DateTime.now().month,
            int.tryParse(parts[2]) ?? DateTime.now().day,
          )
        : (DateTime.tryParse(rawDate) ?? DateTime.now());

    return ExamSchedule(
      id: (json['id'] ?? '').toString(),
      courseCode: (json['courseCode'] ?? '').toString(),
      courseName: (json['courseName'] ?? '').toString(),
      examDate: parsedDate,
      startTime: (json['startTime'] ?? '').toString(),
      durationMinutes: (json['durationMinutes'] as num?)?.toInt() ?? 60,
      room: (json['room'] ?? '').toString(),
      campus: (json['campus'] ?? '').toString(),
      seatNumber: (json['seatNumber'] ?? '').toString(),
      examType: (json['examType'] ?? '').toString(),
      notes: (json['notes'] ?? '').toString(),
    );
  }
}
