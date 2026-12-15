class DateHelper {
  DateHelper._();

  /// Parse a date string or DateTime safely.
  /// Returns null if the value is null, empty, uninitialized (0001-01-01),
  /// or before year 2000.
  static DateTime? parseSafeDateTime(dynamic raw) {
    if (raw == null) return null;
    if (raw is DateTime) {
      if (raw.year < 2000) return null;
      return raw.toLocal();
    }
    if (raw is num) {
      try {
        final val = raw.toInt();
        final ms = val < 10000000000 ? val * 1000 : val;
        return DateTime.fromMillisecondsSinceEpoch(ms).toLocal();
      } catch (_) {
        return null;
      }
    }
    var str = raw.toString().trim();
    if (str.isEmpty ||
        str == '0' ||
        str.startsWith('0001-01-01') ||
        str.startsWith('0000-00-00')) {
      return null;
    }

    final numeric = int.tryParse(str);
    if (numeric != null && str.length >= 10) {
      final ms = str.length == 10 ? numeric * 1000 : numeric;
      return DateTime.fromMillisecondsSinceEpoch(ms).toLocal();
    }

    str = str.replaceAllMapped(RegExp(r'\.(\d{6})\d+'), (m) => '.${m[1]}');
    var normalized = str.contains(' ') ? str.replaceFirst(' ', 'T') : str;

    // Backend (ASP.NET Core / EF) stores & returns UTC DateTimes often without trailing 'Z'.
    // Treat timezone-naive ISO datetime strings (containing 'T') as UTC so .toLocal()
    // converts accurately to local time (e.g. Egypt UTC+2).
    final hasTimePart = normalized.contains('T');
    final hasTz =
        normalized.endsWith('Z') ||
        normalized.endsWith('z') ||
        RegExp(r'[+-]\d{2}:?\d{2}$').hasMatch(normalized);
    if (hasTimePart && !hasTz) {
      normalized = '${normalized}Z';
    }

    try {
      final dt = DateTime.parse(normalized).toLocal();
      if (dt.year < 2000) return null;
      return dt;
    } catch (_) {
      return null;
    }
  }

  /// Converts a date to 12-hour format with Arabic AM/PM (e.g. 4:58 م or 9:15 ص).
  /// Returns empty string if invalid or uninitialized.
  static String formatTime12h(dynamic raw) {
    final dt = parseSafeDateTime(raw);
    if (dt == null) return '';

    final hour = dt.hour % 12 == 0 ? 12 : dt.hour % 12;
    final minute = dt.minute.toString().padLeft(2, '0');
    final period = dt.hour >= 12 ? 'م' : 'ص';

    return '$hour:$minute $period';
  }

  /// Checks if two dates are on the exact same calendar day.
  static bool isSameDay(DateTime a, DateTime b) {
    return a.year == b.year && a.month == b.month && a.day == b.day;
  }

  /// Formats date for conversation list (Today: 4:58 م, Yesterday: أمس 4:58 م, else: 28/10 4:58 م).
  static String formatConversationTime(dynamic raw) {
    final dt = parseSafeDateTime(raw);
    if (dt == null) return '';

    final now = DateTime.now();
    final timeStr = formatTime12h(dt);

    if (isSameDay(dt, now)) {
      return timeStr;
    }

    final yesterday = now.subtract(const Duration(days: 1));
    if (isSameDay(dt, yesterday)) {
      return 'أمس $timeStr';
    }

    if (dt.year == now.year) {
      return '${dt.day}/${dt.month} $timeStr';
    }

    return '${dt.day}/${dt.month}/${dt.year}';
  }

  /// Formats a day separator header in chat room (اليوم, أمس, or 28 أكتوبر 2026).
  static String formatArabic(dynamic raw) {
    final dt = parseSafeDateTime(raw);
    if (dt == null) return '';
    return formatDateHeader(dt);
  }

  static String formatDateHeader(DateTime dt) {
    final now = DateTime.now();
    if (isSameDay(dt, now)) {
      return 'اليوم';
    }

    final yesterday = now.subtract(const Duration(days: 1));
    if (isSameDay(dt, yesterday)) {
      return 'أمس';
    }

    const months = [
      'يناير',
      'فبراير',
      'مارس',
      'أبريل',
      'مايو',
      'يونيو',
      'يوليو',
      'أغسطس',
      'سبتمبر',
      'أكتوبر',
      'نوفمبر',
      'ديسمبر',
    ];

    final monthName = months[dt.month - 1];
    return '${dt.day} $monthName ${dt.year}';
  }
}
