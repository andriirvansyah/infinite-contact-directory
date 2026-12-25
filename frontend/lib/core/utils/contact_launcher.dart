import 'package:url_launcher/url_launcher.dart';

class ContactLauncher {
  ContactLauncher._();

  /// Normalizes Indonesian / international phone numbers for WhatsApp `wa.me`.
  /// Example: `0812-3456-7890` -> `6281234567890`, `+62 812 3456 7890` -> `6281234567890`.
  static String normalizeWhatsAppNumber(String raw) {
    var digits = raw.replaceAll(RegExp(r'[^\d]'), '');
    if (digits.isEmpty) return '';
    if (digits.startsWith('0')) {
      digits = '62${digits.substring(1)}';
    }
    return digits;
  }

  static String normalizePhoneForDialer(String raw) {
    return raw.trim().replaceAll(RegExp(r'[^\d+]'), '');
  }

  static String stripHandle(String raw) {
    var handle = raw.trim();
    if (handle.startsWith('@')) {
      handle = handle.substring(1);
    }
    return handle;
  }

  static Uri? phoneUri(String? raw) {
    if (raw == null || raw.trim().isEmpty) return null;
    final cleaned = normalizePhoneForDialer(raw);
    if (cleaned.isEmpty) return null;
    return Uri(scheme: 'tel', path: cleaned);
  }

  static Uri? emailUri(String? raw) {
    final trimmed = (raw ?? '').trim();
    if (trimmed.isEmpty) return null;
    return Uri(scheme: 'mailto', path: trimmed);
  }

  static Uri? whatsappUri(String? raw) {
    final digits = normalizeWhatsAppNumber(raw ?? '');
    if (digits.isEmpty) return null;
    return Uri.parse('https://wa.me/$digits');
  }

  static Uri? instagramUri(String? raw) {
    final trimmed = (raw ?? '').trim();
    if (trimmed.isEmpty) return null;
    if (trimmed.startsWith('http://') || trimmed.startsWith('https://')) {
      return Uri.tryParse(trimmed);
    }
    final handle = stripHandle(trimmed);
    if (handle.isEmpty) return null;
    return Uri.parse('https://instagram.com/$handle');
  }

  static Uri? facebookUri(String? raw) {
    final trimmed = (raw ?? '').trim();
    if (trimmed.isEmpty) return null;
    if (trimmed.startsWith('http://') || trimmed.startsWith('https://')) {
      return Uri.tryParse(trimmed);
    }
    final handle = stripHandle(trimmed);
    if (handle.isEmpty) return null;
    return Uri.parse('https://facebook.com/$handle');
  }

  static Uri? tiktokUri(String? raw) {
    final trimmed = (raw ?? '').trim();
    if (trimmed.isEmpty) return null;
    if (trimmed.startsWith('http://') || trimmed.startsWith('https://')) {
      return Uri.tryParse(trimmed);
    }
    final handle = stripHandle(trimmed);
    if (handle.isEmpty) return null;
    return Uri.parse('https://www.tiktok.com/@$handle');
  }

  static Uri? telegramUri(String? raw) {
    final trimmed = (raw ?? '').trim();
    if (trimmed.isEmpty) return null;
    if (trimmed.startsWith('http://') || trimmed.startsWith('https://')) {
      return Uri.tryParse(trimmed);
    }
    final handle = stripHandle(trimmed);
    if (handle.isEmpty) return null;
    return Uri.parse('https://t.me/$handle');
  }

  static Future<bool> open(Uri? uri) async {
    if (uri == null) return false;
    try {
      final launched = await launchUrl(
        uri,
        mode: LaunchMode.externalApplication,
      );
      if (launched) return true;
      return await launchUrl(uri, mode: LaunchMode.platformDefault);
    } catch (_) {
      return false;
    }
  }
}
