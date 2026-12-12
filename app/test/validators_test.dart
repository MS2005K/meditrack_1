import 'package:flutter_test/flutter_test.dart';
import 'package:meditrack/core/utils/validators.dart';

void main() {
  group('Validators.email', () {
    test('accepts a normal address', () {
      expect(Validators.email('ali@example.com'), isNull);
    });
    test('rejects empty and malformed values', () {
      expect(Validators.email(''), isNotNull);
      expect(Validators.email('ali@'), isNotNull);
      expect(Validators.email('ali example.com'), isNotNull);
    });
  });

  group('Validators.password', () {
    test('requires 8+ characters with letters and numbers', () {
      expect(Validators.password('abc12'), isNotNull);
      expect(Validators.password('abcdefgh'), isNotNull);
      expect(Validators.password('12345678'), isNotNull);
      expect(Validators.password('abcd1234'), isNull);
    });
  });

  group('Validators.confirmPassword', () {
    test('must match the original', () {
      final check = Validators.confirmPassword(() => 'abcd1234');
      expect(check('abcd1234'), isNull);
      expect(check('different1'), 'Passwords do not match');
      expect(check(''), isNotNull);
    });
  });

  group('Validators.optionalPhone', () {
    test('empty is allowed, otherwise 10-15 digits', () {
      expect(Validators.optionalPhone(''), isNull);
      expect(Validators.optionalPhone('+92 300 1234567'), isNull);
      expect(Validators.optionalPhone('12345'), isNotNull);
      expect(Validators.optionalPhone('abc1234567'), isNotNull);
    });
  });

  test('required rejects blank text', () {
    expect(Validators.required('   ', 'Name'), 'Name is required');
    expect(Validators.required('x', 'Name'), isNull);
  });
}
