String formatBytes(int bytes) {
  if (bytes < 1024) return '$bytes B';
  const units = ['KB', 'MB', 'GB', 'TB'];
  var value = bytes / 1024;
  var unit = 0;
  while (value >= 1024 && unit < units.length - 1) {
    value /= 1024;
    unit++;
  }
  return '${value.toStringAsFixed(value >= 100 ? 0 : 1)} ${units[unit]}';
}

String formatDateTime(DateTime? date) {
  if (date == null) return '';
  String two(int n) => n.toString().padLeft(2, '0');
  final datePart = '${date.year}-${two(date.month)}-${two(date.day)}';

  if (date.hour == 0 && date.minute == 0) {
    return datePart;
  }

  return '$datePart ${two(date.hour)}:${two(date.minute)}';
}

/// Formats a DateTime as `DD/MM/YYYY, HH:mm:ss` matching local time
String formatDateTimeFull(DateTime? date) {
  if (date == null) return '';
  final local = date.toLocal();
  String two(int n) => n.toString().padLeft(2, '0');
  return '${two(local.day)}/${two(local.month)}/${local.year}, ${two(local.hour)}:${two(local.minute)}:${two(local.second)}';
}
