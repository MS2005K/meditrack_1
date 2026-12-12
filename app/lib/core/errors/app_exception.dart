/// Base class for every error we show to the user. [message] is always safe
/// to display (never SQL, stack traces or server internals).
class AppException implements Exception {
  const AppException(this.message, {this.statusCode});

  final String message;
  final int? statusCode;

  @override
  String toString() => message;
}

class AuthException extends AppException {
  const AuthException(super.message);
}

class NotFoundException extends AppException {
  const NotFoundException([super.message = 'Record not found.'])
      : super(statusCode: 404);
}

/// Turns any thrown object into text that is safe to show.
String errorMessage(Object error) => error is AppException
    ? error.message
    : 'Something went wrong. Please try again.';
