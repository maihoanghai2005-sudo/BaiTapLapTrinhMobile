import '../../core/config/period_schedule_config.dart';

class ScheduleItem {
  const ScheduleItem({
    required this.id,
    required this.courseCode,
    required this.courseName,
    required this.room,
    required this.campus,
    required this.lecturer,
    required this.date,
    required this.startPeriod,
    required this.endPeriod,
    required this.credits,
    required this.classGroup,
    required this.notes,
  });

  final String id;
  final String courseCode;
  final String courseName;
  final String room;
  final String campus;
  final String lecturer;
  final DateTime date;
  final int startPeriod;
  final int endPeriod;
  final int credits;
  final String classGroup;
  final String notes;

  String get periodRangeLabel => 'Tiết $startPeriod–$endPeriod';

  String get timeRangeLabel =>
      PeriodScheduleConfig.formatTimeRange(startPeriod, endPeriod);

  CourseSessionStatus statusAt([DateTime? now]) {
    return PeriodScheduleConfig.getSessionStatus(
      courseDate: date,
      startPeriod: startPeriod,
      endPeriod: endPeriod,
      now: now,
    );
  }

  bool isOngoingAt([DateTime? now]) {
    return PeriodScheduleConfig.isOngoing(
      courseDate: date,
      startPeriod: startPeriod,
      endPeriod: endPeriod,
      now: now,
    );
  }

  factory ScheduleItem.fromJson(Map<String, dynamic> json) {
    final rawDate = (json['date'] ?? '').toString();
    final parts = rawDate.split('-');
    DateTime parsedDate;
    if (parts.length == 3) {
      parsedDate = DateTime(
        int.tryParse(parts[0]) ?? DateTime.now().year,
        int.tryParse(parts[1]) ?? DateTime.now().month,
        int.tryParse(parts[2]) ?? DateTime.now().day,
      );
    } else {
      parsedDate = DateTime.tryParse(rawDate) ?? DateTime.now();
    }

    return ScheduleItem(
      id: (json['id'] ?? '').toString(),
      courseCode: (json['courseCode'] ?? '').toString(),
      courseName: (json['courseName'] ?? '').toString(),
      room: (json['room'] ?? '').toString(),
      campus: (json['campus'] ?? '').toString(),
      lecturer: (json['lecturer'] ?? '').toString(),
      date: parsedDate,
      startPeriod: (json['startPeriod'] as num?)?.toInt() ?? 1,
      endPeriod: (json['endPeriod'] as num?)?.toInt() ?? 3,
      credits: (json['credits'] as num?)?.toInt() ?? 3,
      classGroup: (json['classGroup'] ?? '').toString(),
      notes: (json['notes'] ?? '').toString(),
    );
  }
}
