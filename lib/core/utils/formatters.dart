/// Formats a number as Indian rupees with Indian digit grouping: ₹1,23,456.
String formatRupees(num value) {
  final negative = value < 0;
  final digits = value.abs().round().toString();
  String grouped;
  if (digits.length <= 3) {
    grouped = digits;
  } else {
    final head = digits.substring(0, digits.length - 3);
    final tail = digits.substring(digits.length - 3);
    final buffer = StringBuffer();
    for (var i = 0; i < head.length; i++) {
      if (i > 0 && (head.length - i) % 2 == 0) buffer.write(',');
      buffer.write(head[i]);
    }
    grouped = '$buffer,$tail';
  }
  return '${negative ? '-' : ''}₹$grouped';
}

/// 9876543210 -> +91 98765 43210
String formatPhone(String countryCode, String number) {
  if (number.length != 10) return '$countryCode $number';
  return '$countryCode ${number.substring(0, 5)} ${number.substring(5)}';
}
