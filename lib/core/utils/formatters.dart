import 'package:intl/intl.dart';

/// Utilitas format Rupiah, tanggal, jarak, dan durasi.
abstract final class AppFormatters {
  static final NumberFormat _idrFormat = NumberFormat.currency(
    locale: 'id_ID',
    symbol: 'Rp ',
    decimalDigits: 0,
  );

  static String currency(num value) => _idrFormat.format(value);

  static String compactCurrency(num value) {
    final absVal = value.abs();
    final prefix = value < 0 ? '-Rp ' : 'Rp ';
    if (absVal >= 1000000000) {
      return '$prefix${(absVal / 1000000000).toStringAsFixed(1)} M';
    }
    if (absVal >= 1000000) {
      return '$prefix${(absVal / 1000000).toStringAsFixed(1)} jt';
    }
    if (absVal >= 1000) {
      return '$prefix${(absVal / 1000).toStringAsFixed(0)} rb';
    }
    return currency(value);
  }

  static String date(DateTime date) {
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'Mei',
      'Jun',
      'Jul',
      'Agu',
      'Sep',
      'Okt',
      'Nov',
      'Des',
    ];
    return '${date.day.toString().padLeft(2, '0')} ${months[date.month - 1]} ${date.year}';
  }

  static String dateRange(DateTime start, DateTime end) {
    return '${date(start)} – ${date(end)}';
  }

  static String distanceKm(double km) {
    if (km < 1) {
      return '${(km * 1000).round()} m';
    }
    return '${km.toStringAsFixed(1)} km';
  }

  static String durationFromHours(double hours) {
    final totalMinutes = (hours * 60).round();
    return durationFromMinutes(totalMinutes);
  }

  static String durationFromMinutes(int totalMinutes) {
    if (totalMinutes <= 0) return '0 mnt';
    final h = totalMinutes ~/ 60;
    final m = totalMinutes % 60;
    if (h == 0) return '$m mnt';
    if (m == 0) return '$h jam';
    return '$h jam $m mnt';
  }

  static String percentage(double value) => '${value.toStringAsFixed(1)}%';
}
