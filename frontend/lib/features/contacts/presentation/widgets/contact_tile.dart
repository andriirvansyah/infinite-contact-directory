import 'package:material_ui/material_ui.dart';
import '../../data/contact_model.dart';
import 'contact_avatar.dart';

class ContactTile extends StatelessWidget {
  final ContactModel contact;
  final VoidCallback onTap;
  final double width;
  final double height;

  const ContactTile({
    super.key,
    required this.contact,
    required this.onTap,
    required this.width,
    required this.height,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final innerHeight = (height - 14).clamp(40.0, 200.0);
    final innerWidth = (width - 12).clamp(36.0, 200.0);
    final maxAvatarFromHeight = innerHeight - 22;
    final avatarSize = (innerWidth < maxAvatarFromHeight
            ? innerWidth
            : maxAvatarFromHeight)
        .clamp(34.0, 68.0);
    final firstName = _shortDisplayName(contact.fullName);

    return Material(
      color: isDark ? const Color(0xFF1E293B) : Colors.white,
      borderRadius: BorderRadius.circular(14),
      elevation: 0,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          width: width,
          height: height,
          padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 6),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: isDark
                  ? Colors.white.withValues(alpha: 0.08)
                  : theme.colorScheme.outlineVariant.withValues(alpha: 0.45),
            ),
            boxShadow: isDark
                ? null
                : [
                    BoxShadow(
                      color: const Color(0xFF0F172A).withValues(alpha: 0.04),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ],
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Hero(
                tag: 'contact-avatar-${contact.id}',
                child: ContactAvatar(
                  name: contact.fullName,
                  photoUrl: contact.resolvedPhotoUrl,
                  size: avatarSize,
                  borderRadius: 12,
                  fontSize: (avatarSize * 0.34).clamp(12.0, 22.0),
                ),
              ),
              const SizedBox(height: 4),
              Flexible(
                child: Text(
                  firstName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: width < 68 ? 9.5 : 10.5,
                    fontWeight: FontWeight.w600,
                    color: theme.colorScheme.onSurface,
                    letterSpacing: -0.15,
                    height: 1.15,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _shortDisplayName(String fullName) {
    final trimmed = fullName.trim();
    if (trimmed.isEmpty) return 'Tanpa Nama';
    return trimmed;
  }
}
