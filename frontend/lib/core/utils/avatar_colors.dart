import 'package:material_ui/material_ui.dart';

class AvatarColors {
  AvatarColors._();

  static const List<List<Color>> _palettes = [
    [Color(0xFF4F46E5), Color(0xFF818CF8)], // Indigo
    [Color(0xFF0EA5E9), Color(0xFF38BDF8)], // Sky
    [Color(0xFF0D9488), Color(0xFF2DD4BF)], // Teal
    [Color(0xFF059669), Color(0xFF34D399)], // Emerald
    [Color(0xFFD97706), Color(0xFFFBBF24)], // Amber
    [Color(0xFFE11D48), Color(0xFFFB7185)], // Rose
    [Color(0xFF7C3AED), Color(0xFFA78BFA)], // Violet
    [Color(0xFF2563EB), Color(0xFF60A5FA)], // Blue
    [Color(0xFFEA580C), Color(0xFFFB923C)], // Orange
    [Color(0xFF475569), Color(0xFF94A3B8)], // Slate
  ];

  static List<Color> gradientFor(String seed) {
    final normalized = seed.trim().toLowerCase();
    if (normalized.isEmpty) return _palettes.first;
    var hash = 0;
    for (final code in normalized.codeUnits) {
      hash = (hash * 31 + code) & 0x7FFFFFFF;
    }
    return _palettes[hash % _palettes.length];
  }

  static String initialsOf(String fullName) {
    final parts = fullName
        .trim()
        .split(RegExp(r'\s+'))
        .where((p) => p.isNotEmpty)
        .toList();
    if (parts.isEmpty) return '?';
    if (parts.length == 1) {
      return parts.first.substring(0, parts.first.length >= 2 ? 2 : 1).toUpperCase();
    }
    return (parts.first[0] + parts.last[0]).toUpperCase();
  }
}
