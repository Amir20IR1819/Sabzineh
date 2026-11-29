
import 'package:intl/intl.dart';

class SabzinehFormatters {
  SabzinehFormatters._();

  static final NumberFormat _integerFormat =
      NumberFormat('#,##0', 'en_US');

  static final NumberFormat _decimalFormat =
      NumberFormat('#,##0.###', 'en_US');

  /// Format integer prices with thousands separators.
  /// Example: 1250000 -> 1,250,000
  static String money(num value) {
    return _integerFormat.format(value.round());
  }

  /// Format quantities including fractional values.
  /// Example: 2.500 -> 2.5
  static String quantity(num value) {
    return _decimalFormat.format(value);
  }

  /// Format money with a currency label.
  static String moneyWithCurrency(
    num value, {
    String currency = 'تومان',
  }) {
    return '${money(value)} $currency';
  }

  /// Format a date using a Gregorian display pattern.
  /// Persian calendar formatting will be added in the date settings module.
  static String dateTime(DateTime date) {
    return DateFormat('yyyy/MM/dd - HH:mm').format(date);
  }

  /// Safely parse a numeric string.
  /// Supports comma-separated values.
  static int parseMoney(String value) {
    final cleaned = value.replaceAll(',', '').trim();
    return int.tryParse(cleaned) ?? 0;
  }

  /// Safely parse quantities such as 1.25 or 0.5.
  static double parseQuantity(String value) {
    final cleaned = value.replaceAll(',', '').trim();
    return double.tryParse(cleaned) ?? 0;
  }

  /// Convert English digits to Persian digits for display.
  static String toPersianDigits(String input) {
    const english = '0123456789';
    const persian = '۰۱۲۳۴۵۶۷۸۹';

    var result = input;
    for (var i = 0; i < english.length; i++) {
      result = result.replaceAll(english[i], persian[i]);
    }
    return result;
  }

  /// Convert Persian and Arabic digits to English digits for parsing.
  static String toEnglishDigits(String input) {
    const persian = '۰۱۲۳۴۵۶۷۸۹';
    const arabic = '٠١٢٣٤٥٦٧٨٩';
    const english = '0123456789';

    var result = input;

    for (var i = 0; i < 10; i++) {
      result = result.replaceAll(persian[i], english[i]);
      result = result.replaceAll(arabic[i], english[i]);
    }

    return result;
  }
}
