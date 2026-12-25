const _weekdays = [
  'Monday',
  'Tuesday',
  'Wednesday',
  'Thursday',
  'Friday',
  'Saturday',
  'Sunday',
];
const _months = [
  'January',
  'February',
  'March',
  'April',
  'May',
  'June',
  'July',
  'August',
  'September',
  'October',
  'November',
  'December',
];

extension DateFormatting on DateTime {
  String get weekdayFull => _weekdays[weekday - 1];

  String get weekdayShort => weekdayFull.substring(0, 3);

  String get monthFull => _months[month - 1];

  String get monthShort => monthFull.substring(0, 3);

  /// 26 Jan 2026
  String get dayMonthYear => '$day $monthShort $year';

  /// 15 April 1996
  String get dayFullMonthYear => '$day $monthFull $year';

  /// January 2026
  String get monthYear => '$monthFull $year';

  /// 12:00 PM
  String get time12 {
    final h = hour % 12 == 0 ? 12 : hour % 12;
    final m = minute.toString().padLeft(2, '0');
    return '$h:$m ${hour >= 12 ? 'PM' : 'AM'}';
  }

  /// Wed, 26 Jan 2026 · 12:00 PM
  String get fullDateTime => '$weekdayShort, $dayMonthYear · $time12';

  /// Thursday, 30 Jan 2026
  String get fullDate => '$weekdayFull, $dayMonthYear';

  /// Jan 24, 2026 · 10:30 AM
  String get timelineStamp => '$monthShort $day, $year · $time12';

  /// Feb 02, 2026
  String get monthDayYear =>
      '$monthShort ${day.toString().padLeft(2, '0')}, $year';
}
