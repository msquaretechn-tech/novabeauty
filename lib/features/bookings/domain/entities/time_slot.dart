class TimeSlot {
  final int hour;
  final int minute;
  final String? time;
  final String? displayTime;
  final bool isAvailable;
  final String? reason;

  const TimeSlot(
    this.hour,
    this.minute, {
    this.time,
    this.displayTime,
    this.isAvailable = true,
    this.reason,
  });

  String get label {
    if (displayTime != null && displayTime!.isNotEmpty) {
      return displayTime!;
    }
    final h = hour % 12 == 0 ? 12 : hour % 12;
    return '$h:${minute.toString().padLeft(2, '0')} ${hour >= 12 ? 'PM' : 'AM'}';
  }

  factory TimeSlot.fromJson(Map<String, dynamic> json) {
    int hour = 9;
    int minute = 0;
    final timeStr = json['time']?.toString() ?? '';
    if (timeStr.isNotEmpty) {
      final parts = timeStr.split(':');
      if (parts.isNotEmpty) hour = int.tryParse(parts[0]) ?? hour;
      if (parts.length > 1) minute = int.tryParse(parts[1]) ?? minute;
    } else if (json['display_time'] != null) {
      final dt = json['display_time'].toString();
      final parts = dt.split(':');
      if (parts.isNotEmpty) hour = int.tryParse(parts[0]) ?? hour;
      if (parts.length > 1) {
        final mStr = parts[1].replaceAll(RegExp(r'[^0-9]'), '');
        minute = int.tryParse(mStr) ?? minute;
        if (dt.toLowerCase().contains('pm') && hour < 12) hour += 12;
        if (dt.toLowerCase().contains('am') && hour == 12) hour = 0;
      }
    }

    return TimeSlot(
      hour,
      minute,
      time: json['time']?.toString(),
      displayTime: json['display_time']?.toString(),
      isAvailable: json['is_available'] != false,
      reason: json['reason']?.toString(),
    );
  }
}
