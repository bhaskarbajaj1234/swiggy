import 'package:intl/intl.dart';

class Formatters {
  const Formatters._();

  static final NumberFormat _inrFormat = NumberFormat.currency(
    locale: 'en_IN',
    symbol: '₹',
    decimalDigits: 0,
  );

  static String inr(num amount) => _inrFormat.format(amount);

  /// Formats integer half-credit units as a human-friendly credit string:
  /// `2` -> `"1"`, `3` -> `"1.5"`, `17` -> `"8.5"`, `20` -> `"10"`.
  static String creditsFromHalfUnits(int halfUnits) {
    final absUnits = halfUnits.abs();
    final sign = halfUnits < 0 ? '-' : '';
    final whole = absUnits ~/ 2;
    final hasHalf = absUnits.isOdd;
    if (hasHalf) {
      return '$sign$whole.5';
    }
    return '$sign$whole';
  }

  static String creditsWord(int halfUnits) {
    final label = creditsFromHalfUnits(halfUnits);
    return halfUnits == 2 ? '$label credit' : '$label credits';
  }

  static String shortDate(DateTime dt) => DateFormat('d MMM').format(dt);

  static String dayMonthYear(DateTime dt) => DateFormat('d MMM y').format(dt);

  static String weekdayShort(DateTime dt) => DateFormat('EEE').format(dt);

  static String timeHm(DateTime dt) => DateFormat('h:mm a').format(dt);

  static String dateKey(DateTime dt) => DateFormat('yyyy-MM-dd').format(dt);

  static String relativeDay(DateTime dt, {DateTime? now}) {
    final base = now ?? DateTime.now();
    final today = DateTime(base.year, base.month, base.day);
    final target = DateTime(dt.year, dt.month, dt.day);
    final diff = target.difference(today).inDays;
    if (diff == 0) return 'Today';
    if (diff == 1) return 'Tomorrow';
    if (diff == -1) return 'Yesterday';
    return DateFormat('EEE, d MMM').format(dt);
  }
}
