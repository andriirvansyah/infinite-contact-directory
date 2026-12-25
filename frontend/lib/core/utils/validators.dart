class Validators {
  Validators._();

  static final _emailRegex = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$');
  static final _phoneRegex = RegExp(r'^[+\d][\d\s\-()]{3,30}$');

  static String? requiredName(String? value, {String label = 'Nama'}) {
    final trimmed = (value ?? '').trim();
    if (trimmed.isEmpty) return '$label wajib diisi';
    if (trimmed.length < 2) return '$label minimal 2 karakter';
    if (trimmed.length > 80) return '$label maksimal 80 karakter';
    return null;
  }

  static String? contactFullName(String? value) {
    final trimmed = (value ?? '').trim();
    if (trimmed.isEmpty) return 'Nama lengkap wajib diisi';
    if (trimmed.length > 120) return 'Nama lengkap maksimal 120 karakter';
    return null;
  }

  static String? email(String? value, {bool required = true}) {
    final trimmed = (value ?? '').trim();
    if (trimmed.isEmpty) return required ? 'Email wajib diisi' : null;
    if (!_emailRegex.hasMatch(trimmed)) return 'Format email tidak valid';
    return null;
  }

  static String? loginPassword(String? value) {
    if (value == null || value.isEmpty) return 'Password wajib diisi';
    return null;
  }

  static String? registerPassword(String? value) {
    if (value == null || value.isEmpty) return 'Password wajib diisi';
    if (value.length < 8) return 'Password minimal 8 karakter';
    if (!RegExp(r'^(?=.*[A-Za-z])(?=.*\d).+$').hasMatch(value)) {
      return 'Password harus mengandung huruf dan angka';
    }
    return null;
  }

  static String? optionalPhone(String? value, {String label = 'Nomor telepon'}) {
    final trimmed = (value ?? '').trim();
    if (trimmed.isEmpty) return null;
    if (!_phoneRegex.hasMatch(trimmed)) {
      return 'Format ${label.toLowerCase()} tidak valid';
    }
    return null;
  }
}
