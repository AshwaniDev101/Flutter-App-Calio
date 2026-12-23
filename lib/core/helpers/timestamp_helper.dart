class TimestampHelper {
  const TimestampHelper._(); // prevents instantiation

  /// Generates a readable, high-precision timestamp string.
  ///
  /// Example:
  /// `2025-10-18_09:42.123_456`
  ///
  /// Format:
  /// `YYYY-MM-DD_HH:MM.millisecond_microsecond`
  static String generateReadableTimestamp() {
    final now = DateTime.now();

    String two(int n) => n.toString().padLeft(2, '0');

    return '${now.year}-${two(now.month)}-${two(now.day)}_'
        '${two(now.hour)}:${two(now.minute)}.'
        '${now.millisecond}_${now.microsecond}';
  }

  /// Safely converts various timestamp input types (DateTime, int/double epoch ms, ISO string, Firestore Timestamp) into local DateTime.
  static DateTime? parseToDateTime(dynamic input) {
    if (input == null) return null;
    if (input is DateTime) return input.toLocal();
    if (input is int) {
      return DateTime.fromMillisecondsSinceEpoch(input).toLocal();
    }
    if (input is double) {
      return DateTime.fromMillisecondsSinceEpoch(input.toInt()).toLocal();
    }

    // Handles Firestore Timestamp objects (or objects with a .toDate() method)
    if (input is! String) {
      try {
        final dynamic d = input;
        final res = d.toDate();
        if (res is DateTime) return res.toLocal();
      } on NoSuchMethodError {
        // Not a Timestamp-like object; fall through to string parsing.
      }
    }

    final str = input.toString().trim();
    if (str.isEmpty || str == 'null') return null;

    final intVal = int.tryParse(str);
    if (intVal != null && intVal > 100000000) {
      return DateTime.fromMillisecondsSinceEpoch(intVal).toLocal();
    }

    try {
      return DateTime.parse(str).toLocal();
    } catch (_) {
      return null;
    }
  }
}
