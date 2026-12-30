/// Tiện ích định dạng ngày giờ và tính tuần theo chuẩn tiếng Việt.
class AppDateFormatter {
  const AppDateFormatter._();

  static DateTime dateOnly(DateTime date) =>
      DateTime(date.year, date.month, date.day);

  static DateTime startOfWeek(DateTime date) {
    final normalized = dateOnly(date);
    return normalized.subtract(Duration(days: normalized.weekday - DateTime.monday));
  }

  static DateTime endOfWeek(DateTime date) =>
      startOfWeek(date).add(const Duration(days: 6));

  static bool isSameDate(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  static int isoWeekNumber(DateTime date) {
    final thursday = dateOnly(date).add(Duration(days: 4 - date.weekday));
    final firstJan = DateTime(thursday.year, 1, 1);
    return ((thursday.difference(firstJan).inDays) ~/ 7) + 1;
  }

  static String weekdayNameVi(int weekday) {
    return switch (weekday) {
      DateTime.monday => 'Thứ Hai',
      DateTime.tuesday => 'Thứ Ba',
      DateTime.wednesday => 'Thứ Tư',
      DateTime.thursday => 'Thứ Năm',
      DateTime.friday => 'Thứ Sáu',
      DateTime.saturday => 'Thứ Bảy',
      DateTime.sunday => 'Chủ Nhật',
      _ => '',
    };
  }

  static String formatDayMonth(DateTime date) {
    final d = date.day.toString().padLeft(2, '0');
    final m = date.month.toString().padLeft(2, '0');
    return '$d/$m';
  }

  static String formatFullDate(DateTime date) {
    final d = date.day.toString().padLeft(2, '0');
    final m = date.month.toString().padLeft(2, '0');
    return '$d/$m/${date.year}';
  }

  static String formatTimeHm(DateTime date) {
    final h = date.hour.toString().padLeft(2, '0');
    final min = date.minute.toString().padLeft(2, '0');
    return '$h:$min';
  }

  static String formatDateOnlyIso(DateTime date) {
    final y = date.year.toString().padLeft(4, '0');
    final m = date.month.toString().padLeft(2, '0');
    final d = date.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  /// Ví dụ: "Tuần 51 · 15/12 – 21/12"
  static String formatWeekRangeLabel(DateTime monday) {
    final start = startOfWeek(monday);
    final end = start.add(const Duration(days: 6));
    final weekNum = isoWeekNumber(start);
    return 'Tuần $weekNum · ${formatDayMonth(start)} – ${formatDayMonth(end)}';
  }

  /// Ví dụ: "Thứ Hai, 15/12"
  static String formatDayHeader(DateTime date) {
    return '${weekdayNameVi(date.weekday)}, ${formatDayMonth(date)}';
  }

  /// Ví dụ: "09:12" hoặc "09:12 15/12" nếu khác ngày hôm nay
  static String formatCacheTimestamp(DateTime timestamp, {DateTime? now}) {
    final ref = now ?? DateTime.now();
    if (isSameDate(timestamp, ref)) {
      return formatTimeHm(timestamp);
    }
    return '${formatTimeHm(timestamp)} ${formatDayMonth(timestamp)}';
  }
}
