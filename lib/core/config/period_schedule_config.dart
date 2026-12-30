/// Thông tin khung giờ của một tiết học.
class PeriodSlot {
  const PeriodSlot({
    required this.period,
    required this.startHour,
    required this.startMinute,
    required this.endHour,
    required this.endMinute,
  });

  final int period;
  final int startHour;
  final int startMinute;
  final int endHour;
  final int endMinute;

  String get startFormatted =>
      '${startHour.toString().padLeft(2, '0')}:${startMinute.toString().padLeft(2, '0')}';

  String get endFormatted =>
      '${endHour.toString().padLeft(2, '0')}:${endMinute.toString().padLeft(2, '0')}';

  DateTime startOn(DateTime date) =>
      DateTime(date.year, date.month, date.day, startHour, startMinute);

  DateTime endOn(DateTime date) =>
      DateTime(date.year, date.month, date.day, endHour, endMinute);
}

enum CourseSessionStatus {
  upcoming,
  ongoing,
  completed,
}

/// Bảng cấu hình riêng quy đổi tiết học (1 -> 15) sang khung giờ chuẩn HUTECH.
class PeriodScheduleConfig {
  const PeriodScheduleConfig._();

  static const Map<int, PeriodSlot> periods = {
    // Ca sáng (Tiết 1 - 6)
    1: PeriodSlot(period: 1, startHour: 6, startMinute: 45, endHour: 7, endMinute: 30),
    2: PeriodSlot(period: 2, startHour: 7, startMinute: 30, endHour: 8, endMinute: 15),
    3: PeriodSlot(period: 3, startHour: 8, startMinute: 15, endHour: 9, endMinute: 0),
    4: PeriodSlot(period: 4, startHour: 9, startMinute: 15, endHour: 10, endMinute: 0),
    5: PeriodSlot(period: 5, startHour: 10, startMinute: 0, endHour: 10, endMinute: 45),
    6: PeriodSlot(period: 6, startHour: 10, startMinute: 45, endHour: 11, endMinute: 30),

    // Ca chiều (Tiết 7 - 12)
    7: PeriodSlot(period: 7, startHour: 12, startMinute: 30, endHour: 13, endMinute: 15),
    8: PeriodSlot(period: 8, startHour: 13, startMinute: 15, endHour: 14, endMinute: 0),
    9: PeriodSlot(period: 9, startHour: 14, startMinute: 0, endHour: 14, endMinute: 45),
    10: PeriodSlot(period: 10, startHour: 15, startMinute: 0, endHour: 15, endMinute: 45),
    11: PeriodSlot(period: 11, startHour: 15, startMinute: 45, endHour: 16, endMinute: 30),
    12: PeriodSlot(period: 12, startHour: 16, startMinute: 30, endHour: 17, endMinute: 15),

    // Ca tối (Tiết 13 - 15)
    13: PeriodSlot(period: 13, startHour: 18, startMinute: 0, endHour: 18, endMinute: 45),
    14: PeriodSlot(period: 14, startHour: 18, startMinute: 45, endHour: 19, endMinute: 30),
    15: PeriodSlot(period: 15, startHour: 19, startMinute: 30, endHour: 20, endMinute: 15),
  };

  static PeriodSlot? getSlot(int period) => periods[period];

  static DateTime? startDateTime(DateTime date, int startPeriod) {
    final slot = periods[startPeriod];
    return slot?.startOn(date);
  }

  static DateTime? endDateTime(DateTime date, int endPeriod) {
    final slot = periods[endPeriod];
    return slot?.endOn(date);
  }

  /// Quy đổi khoảng tiết học sang chuỗi giờ (vd: "06:45 – 09:00").
  static String formatTimeRange(int startPeriod, int endPeriod) {
    final start = periods[startPeriod];
    final end = periods[endPeriod];
    if (start == null || end == null) {
      return 'Tiết $startPeriod–$endPeriod';
    }
    return '${start.startFormatted} – ${end.endFormatted}';
  }

  /// Xác định trạng thái môn học tại thời điểm [now] dựa trên ngày và số tiết.
  static CourseSessionStatus getSessionStatus({
    required DateTime courseDate,
    required int startPeriod,
    required int endPeriod,
    DateTime? now,
  }) {
    final current = now ?? DateTime.now();
    final start = startDateTime(courseDate, startPeriod);
    final end = endDateTime(courseDate, endPeriod);
    if (start == null || end == null) {
      return CourseSessionStatus.upcoming;
    }

    if (current.isBefore(start)) {
      return CourseSessionStatus.upcoming;
    }
    if (current.isAfter(end)) {
      return CourseSessionStatus.completed;
    }
    return CourseSessionStatus.ongoing;
  }

  static bool isOngoing({
    required DateTime courseDate,
    required int startPeriod,
    required int endPeriod,
    DateTime? now,
  }) {
    return getSessionStatus(
          courseDate: courseDate,
          startPeriod: startPeriod,
          endPeriod: endPeriod,
          now: now,
        ) ==
        CourseSessionStatus.ongoing;
  }
}
