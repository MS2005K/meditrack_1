import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

/// Small date/time helpers so every screen formats values the same way.
abstract final class Fmt {
  static final _date = DateFormat('MMM d, y');
  static final _dateTime = DateFormat('MMM d, y · h:mm a');

  static String date(DateTime value) => _date.format(value);
  static String dateTime(DateTime value) => _dateTime.format(value);

  /// "08:30" -> "8:30 AM" (context needed for locale-aware 12/24h display).
  static String time(BuildContext context, TimeOfDay value) =>
      value.format(context);

  /// API format used for TIME columns: "HH:mm".
  static String timeKey(TimeOfDay value) =>
      '${value.hour.toString().padLeft(2, '0')}:'
      '${value.minute.toString().padLeft(2, '0')}';

  static TimeOfDay parseTimeKey(String value) {
    final parts = value.split(':');
    return TimeOfDay(hour: int.parse(parts[0]), minute: int.parse(parts[1]));
  }

  /// API format used for DATE columns: "yyyy-MM-dd".
  static String dateKey(DateTime value) =>
      DateFormat('yyyy-MM-dd').format(value);

  static String relative(DateTime value, {DateTime? now}) {
    final diff = (now ?? DateTime.now()).difference(value);
    if (diff.inMinutes < 1) return 'Just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    if (diff.inHours < 24) return '${diff.inHours}h ago';
    if (diff.inDays < 7) return '${diff.inDays}d ago';
    return date(value);
  }

  static String initials(String name) {
    final parts = name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty);
    if (parts.isEmpty) return '?';
    final first = parts.first[0];
    final last = parts.length > 1 ? parts.last[0] : '';
    return (first + last).toUpperCase();
  }
}
