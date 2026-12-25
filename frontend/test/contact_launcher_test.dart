import 'package:flutter_test/flutter_test.dart';
import 'package:infinite_contact_directory/core/utils/contact_launcher.dart';

void main() {
  group('ContactLauncher', () {
    test('normalizes WhatsApp numbers properly', () {
      expect(ContactLauncher.normalizeWhatsAppNumber('0812-3456-7890'), '6281234567890');
      expect(ContactLauncher.normalizeWhatsAppNumber('+62 812 3456 7890'), '6281234567890');
      expect(ContactLauncher.normalizeWhatsAppNumber('6281234567890'), '6281234567890');
      expect(ContactLauncher.normalizeWhatsAppNumber(''), '');
    });

    test('returns null URIs for empty or whitespace inputs', () {
      expect(ContactLauncher.phoneUri(''), isNull);
      expect(ContactLauncher.phoneUri('   '), isNull);
      expect(ContactLauncher.whatsappUri(null), isNull);
      expect(ContactLauncher.emailUri(''), isNull);
      expect(ContactLauncher.instagramUri(''), isNull);
      expect(ContactLauncher.facebookUri(''), isNull);
      expect(ContactLauncher.tiktokUri(''), isNull);
      expect(ContactLauncher.telegramUri(''), isNull);
    });

    test('builds valid deep link URIs for populated fields', () {
      expect(
        ContactLauncher.phoneUri('+62 812-3456-7890').toString(),
        'tel:+6281234567890',
      );
      expect(
        ContactLauncher.whatsappUri('081234567890').toString(),
        'https://wa.me/6281234567890',
      );
      expect(
        ContactLauncher.emailUri('budi@example.com').toString(),
        'mailto:budi@example.com',
      );
      expect(
        ContactLauncher.instagramUri('@budisantoso').toString(),
        'https://instagram.com/budisantoso',
      );
      expect(
        ContactLauncher.facebookUri('https://facebook.com/budisantoso').toString(),
        'https://facebook.com/budisantoso',
      );
      expect(
        ContactLauncher.tiktokUri('@budi.tt').toString(),
        'https://www.tiktok.com/@budi.tt',
      );
      expect(
        ContactLauncher.telegramUri('@budi_tg').toString(),
        'https://t.me/budi_tg',
      );
    });
  });
}
