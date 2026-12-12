/// Pure form validators. Each returns an error message, or null when valid.
/// Kept free of Flutter imports so they are trivial to unit test.
abstract final class Validators {
  static final _email = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]{2,}$');
  static final _phone = RegExp(r'^\+?[0-9]{10,15}$');

  static String? required(String? value, [String field = 'This field']) {
    if (value == null || value.trim().isEmpty) return '$field is required';
    return null;
  }

  static String? name(String? value) {
    final missing = required(value, 'Full name');
    if (missing != null) return missing;
    if (value!.trim().length < 2) return 'Name is too short';
    return null;
  }

  static String? email(String? value) {
    final missing = required(value, 'Email');
    if (missing != null) return missing;
    return _email.hasMatch(value!.trim()) ? null : 'Enter a valid email address';
  }

  /// Optional phone: empty is fine, otherwise 10-15 digits, optional leading +.
  static String? optionalPhone(String? value) {
    final text = (value ?? '').replaceAll(RegExp(r'[\s-]'), '');
    if (text.isEmpty) return null;
    return _phone.hasMatch(text) ? null : 'Enter a valid phone number';
  }

  static String? phone(String? value) {
    final missing = required(value, 'Phone number');
    return missing ?? optionalPhone(value);
  }

  /// Minimum 8 characters with at least one letter and one number.
  static String? password(String? value) {
    if (value == null || value.isEmpty) return 'Password is required';
    if (value.length < 8) return 'Use at least 8 characters';
    if (!RegExp(r'[A-Za-z]').hasMatch(value) ||
        !RegExp(r'[0-9]').hasMatch(value)) {
      return 'Include letters and numbers';
    }
    return null;
  }

  static String? Function(String?) confirmPassword(String Function() original) {
    return (value) {
      if (value == null || value.isEmpty) return 'Confirm your password';
      return value == original() ? null : 'Passwords do not match';
    };
  }

  static String? Function(String?) maxLength(int max, [String field = 'Text']) {
    return (value) => (value ?? '').length > max
        ? '$field must be at most $max characters'
        : null;
  }
}
