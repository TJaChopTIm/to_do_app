import 'package:intl/intl.dart';

/// Tiện ích định dạng ngày giờ theo chuẩn tiếng Việt (`vi_VN`).
class DateFormatter {
  const DateFormatter._();

  static const String locale = 'vi_VN';

  /// Ví dụ: `14/12/2026 • 15:30`
  static String formatDateTime(DateTime dateTime) {
    final datePart = DateFormat('dd/MM/yyyy', locale).format(dateTime);
    final timePart = DateFormat('HH:mm', locale).format(dateTime);
    return '$datePart • $timePart';
  }

  /// Ví dụ: `Thứ Hai, 14/12/2026`
  static String formatFullDate(DateTime dateTime) {
    final formatted = DateFormat('EEEE, dd/MM/yyyy', locale).format(dateTime);
    if (formatted.isEmpty) return formatted;
    return formatted[0].toUpperCase() + formatted.substring(1);
  }

  /// Ví dụ: `15:30`
  static String formatTime(DateTime dateTime) {
    return DateFormat('HH:mm', locale).format(dateTime);
  }

  /// Hiển thị nhãn thân thiện cho hạn chót (Hôm nay, Ngày mai, Hôm qua, hoặc ngày cụ thể).
  static String formatRelativeDeadline(DateTime dueDate, {DateTime? now}) {
    final reference = now ?? DateTime.now();
    final today = DateTime(reference.year, reference.month, reference.day);
    final targetDay = DateTime(dueDate.year, dueDate.month, dueDate.day);
    final diffDays = targetDay.difference(today).inDays;
    final timeStr = formatTime(dueDate);

    if (diffDays == 0) {
      return 'Hôm nay, $timeStr';
    } else if (diffDays == 1) {
      return 'Ngày mai, $timeStr';
    } else if (diffDays == -1) {
      return 'Hôm qua, $timeStr';
    }
    return formatDateTime(dueDate);
  }
}
