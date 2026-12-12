extension TextUtils on String {
  /// Trimmed text, or null when blank (so optional fields are stored as NULL).
  String? get nullIfBlank {
    final value = trim();
    return value.isEmpty ? null : value;
  }
}
