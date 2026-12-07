import 'package:intl/intl.dart';

class AppFormatters {
  const AppFormatters._();

  static final NumberFormat _currencyFormat = NumberFormat.currency(
    locale: 'pt_BR',
    symbol: 'R\$',
    decimalDigits: 2,
  );

  static String currency(double value) => _currencyFormat.format(value);

  static String duration(Duration duration) {
    final safeMinutes = duration.inMinutes < 0 ? 0 : duration.inMinutes;
    final hours = safeMinutes ~/ 60;
    final minutes = safeMinutes % 60;
    return '${hours}h ${minutes.toString().padLeft(2, '0')}min';
  }

  static String km(double value) {
    if (value == value.roundToDouble()) {
      return '${value.toInt()} km';
    }
    return '${value.toStringAsFixed(1).replaceAll('.', ',')} km';
  }

  static String date(DateTime dateTime) {
    final d = dateTime.day.toString().padLeft(2, '0');
    final m = dateTime.month.toString().padLeft(2, '0');
    final y = dateTime.year.toString();
    return '$d/$m/$y';
  }

  static String time(DateTime dateTime) {
    final h = dateTime.hour.toString().padLeft(2, '0');
    final m = dateTime.minute.toString().padLeft(2, '0');
    return '$h:$m';
  }

  static double? parseDecimal(String raw) {
    final cleaned = raw.trim().replaceAll('R\$', '').replaceAll(' ', '');
    if (cleaned.isEmpty) return null;
    // Support both Brazilian (4.500,50) and dot (4500.50) formats.
    if (cleaned.contains(',')) {
      final normalized = cleaned.replaceAll('.', '').replaceAll(',', '.');
      return double.tryParse(normalized);
    }
    return double.tryParse(cleaned);
  }
}
