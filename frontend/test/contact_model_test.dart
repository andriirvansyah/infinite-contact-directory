import 'package:flutter_test/flutter_test.dart';
import 'package:infinite_contact_directory/core/config/app_config.dart';
import 'package:infinite_contact_directory/core/utils/avatar_colors.dart';
import 'package:infinite_contact_directory/features/contacts/data/contact_model.dart';

void main() {
  group('ContactModel & AppConfig', () {
    test('parses JSON and resolves relative photoUrl against serverOrigin', () {
      final contact = ContactModel.fromJson({
        'id': 'abc123',
        'userId': 'user1',
        'fullName': 'Siti Rahma',
        'phoneNumber': '08123456789',
        'whatsappNumber': '08123456789',
        'photoUrl': '/uploads/avatar.png',
      });

      expect(contact.id, 'abc123');
      expect(contact.fullName, 'Siti Rahma');
      expect(contact.hasPhoto, isTrue);
      expect(contact.resolvedPhotoUrl, '${AppConfig.serverOrigin}/uploads/avatar.png');
    });

    test('keeps absolute photoUrl intact', () {
      expect(
        AppConfig.resolveMediaUrl('https://cdn.example.com/a.jpg'),
        'https://cdn.example.com/a.jpg',
      );
      expect(AppConfig.resolveMediaUrl(''), '');
    });

    test('extracts clean initials from full names', () {
      expect(AvatarColors.initialsOf('Budi Santoso'), 'BS');
      expect(AvatarColors.initialsOf('Andri'), 'AN');
      expect(AvatarColors.initialsOf('A'), 'A');
      expect(AvatarColors.initialsOf(''), '?');
    });
  });
}
