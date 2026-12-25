import 'package:flutter_test/flutter_test.dart';
import 'package:infinite_contact_directory/core/utils/validators.dart';

void main() {
  group('Validators', () {
    test('validates email', () {
      expect(Validators.email(''), isNotNull);
      expect(Validators.email('invalid'), isNotNull);
      expect(Validators.email('user@example.com'), isNull);
      expect(Validators.email('', required: false), isNull);
    });

    test('validates registration password', () {
      expect(Validators.registerPassword(''), isNotNull);
      expect(Validators.registerPassword('short1'), isNotNull);
      expect(Validators.registerPassword('onlyletters'), isNotNull);
      expect(Validators.registerPassword('12345678'), isNotNull);
      expect(Validators.registerPassword('Password123'), isNull);
    });

    test('validates optional phone numbers', () {
      expect(Validators.optionalPhone(''), isNull);
      expect(Validators.optionalPhone('abc'), isNotNull);
      expect(Validators.optionalPhone('+62 812-3456-7890'), isNull);
      expect(Validators.optionalPhone('08123456789'), isNull);
    });

    test('validates contact full name', () {
      expect(Validators.contactFullName('  '), isNotNull);
      expect(Validators.contactFullName('Budi Santoso'), isNull);
    });
  });
}
