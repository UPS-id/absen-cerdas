import 'package:intl/intl.dart';

/// Kumpulan helper sederhana untuk memformat tanggal dan waktu menggunakan package `intl`.
class DateHelper {
  /// Format lengkap tanggal dan jam, contoh: `01 Dec 2026, 08:00`.
  static String formatDateTime(DateTime dateTime) {
    return DateFormat('dd MMM yyyy, HH:mm').format(dateTime);
  }

  /// Format tanggal saja, contoh: `01 Dec 2026`.
  static String formatDate(DateTime dateTime) {
    return DateFormat('dd MMM yyyy').format(dateTime);
  }

  /// Format jam saja, contoh: `08:00`.
  static String formatTime(DateTime dateTime) {
    return DateFormat('HH:mm').format(dateTime);
  }

  /// Format rentang jam, contoh: `08:00 - 10:00`.
  static String formatTimeRange(DateTime start, DateTime end) {
    return '${formatTime(start)} - ${formatTime(end)}';
  }
}
