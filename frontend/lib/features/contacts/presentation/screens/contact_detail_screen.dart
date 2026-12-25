import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/network/api_exception.dart';
import '../../../../core/utils/contact_launcher.dart';
import '../../data/contact_model.dart';
import '../../data/contact_repository.dart';
import '../contact_detail_controller.dart';
import '../contacts_controller.dart';
import '../widgets/contact_avatar.dart';
import '../widgets/state_views.dart';

class ContactDetailScreen extends ConsumerStatefulWidget {
  final String contactId;

  const ContactDetailScreen({super.key, required this.contactId});

  @override
  ConsumerState<ContactDetailScreen> createState() =>
      _ContactDetailScreenState();
}

class _ContactDetailScreenState extends ConsumerState<ContactDetailScreen> {
  bool _isDeleting = false;

  Future<void> _confirmAndDelete(ContactModel contact) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus Kontak?'),
        content: Text(
          'Kontak "${contact.fullName}" akan dihapus permanen dari database.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              minimumSize: const Size(96, 40),
              backgroundColor: Theme.of(ctx).colorScheme.error,
              foregroundColor: Theme.of(ctx).colorScheme.onError,
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    setState(() => _isDeleting = true);
    try {
      await ref.read(contactRepositoryProvider).deleteContact(contact.id);
      ref.read(contactsControllerProvider.notifier).removeContact(contact.id);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('${contact.fullName} berhasil dihapus')),
      );
      context.pop();
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _isDeleting = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.message)),
      );
    } catch (_) {
      if (!mounted) return;
      setState(() => _isDeleting = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Gagal menghapus kontak.')),
      );
    }
  }

  Future<void> _launchAction(String label, Uri? uri) async {
    if (uri == null) return;
    final ok = await ContactLauncher.open(uri);
    if (!ok && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Tidak dapat membuka $label pada perangkat ini.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final asyncContact = ref.watch(contactDetailProvider(widget.contactId));

    return Scaffold(
      appBar: AppBar(
        title: const Text('Detail Kontak'),
        actions: asyncContact.whenOrNull(
          data: (contact) => [
            IconButton(
              tooltip: 'Edit Kontak',
              onPressed: _isDeleting
                  ? null
                  : () => context.push('/contacts/${contact.id}/edit',
                      extra: contact),
              icon: const Icon(Icons.edit_outlined),
            ),
            IconButton(
              tooltip: 'Hapus Kontak',
              onPressed: _isDeleting ? null : () => _confirmAndDelete(contact),
              icon: _isDeleting
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Icon(
                      Icons.delete_outline_rounded,
                      color: Theme.of(context).colorScheme.error,
                    ),
            ),
          ],
        ),
      ),
      body: asyncContact.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, _) => ErrorStateView(
          message: err.toString(),
          onRetry: () => ref.invalidate(contactDetailProvider(widget.contactId)),
        ),
        data: (contact) => _buildContent(context, contact),
      ),
    );
  }

  Widget _buildContent(BuildContext context, ContactModel contact) {
    final theme = Theme.of(context);

    final quickActions = <_ActionSpec>[
      _ActionSpec(
        label: 'Telepon',
        icon: Icons.call_rounded,
        color: const Color(0xFF0EA5E9),
        uri: ContactLauncher.phoneUri(contact.phoneNumber),
      ),
      _ActionSpec(
        label: 'WhatsApp',
        icon: Icons.chat_rounded,
        color: const Color(0xFF16A34A),
        uri: ContactLauncher.whatsappUri(contact.whatsappNumber),
      ),
      _ActionSpec(
        label: 'Telegram',
        icon: Icons.send_rounded,
        color: const Color(0xFF0284C7),
        uri: ContactLauncher.telegramUri(contact.telegram),
      ),
      _ActionSpec(
        label: 'Email',
        icon: Icons.email_rounded,
        color: const Color(0xFFEA580C),
        uri: ContactLauncher.emailUri(contact.email),
      ),
      _ActionSpec(
        label: 'Instagram',
        icon: Icons.camera_alt_rounded,
        color: const Color(0xFFE1306C),
        uri: ContactLauncher.instagramUri(contact.instagram),
      ),
      _ActionSpec(
        label: 'Facebook',
        icon: Icons.public_rounded,
        color: const Color(0xFF1877F2),
        uri: ContactLauncher.facebookUri(contact.facebook),
      ),
      _ActionSpec(
        label: 'TikTok',
        icon: Icons.music_note_rounded,
        color: theme.brightness == Brightness.dark
            ? const Color(0xFFE2E8F0)
            : const Color(0xFF0F172A),
        uri: ContactLauncher.tiktokUri(contact.tiktok),
      ),
    ];

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 10, 20, 36),
      children: [
        Center(
          child: Hero(
            tag: 'contact-avatar-${contact.id}',
            child: ContactAvatar(
              name: contact.fullName,
              photoUrl: contact.resolvedPhotoUrl,
              size: 112,
              borderRadius: 30,
              fontSize: 38,
            ),
          ),
        ),
        const SizedBox(height: 16),
        Text(
          contact.fullName,
          textAlign: TextAlign.center,
          style: theme.textTheme.headlineSmall?.copyWith(
            fontWeight: FontWeight.w800,
            letterSpacing: -0.4,
          ),
        ),
        if (contact.phoneNumber.isNotEmpty) ...[
          const SizedBox(height: 4),
          Text(
            contact.phoneNumber,
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
        const SizedBox(height: 22),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          alignment: WrapAlignment.center,
          children: quickActions.map((action) {
            final enabled = action.uri != null;
            return Opacity(
              opacity: enabled ? 1.0 : 0.35,
              child: InkWell(
                onTap: enabled
                    ? () => _launchAction(action.label, action.uri)
                    : null,
                borderRadius: BorderRadius.circular(14),
                child: Container(
                  width: 74,
                  padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
                  decoration: BoxDecoration(
                    color: enabled
                        ? action.color.withValues(alpha: 0.12)
                        : theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.5),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: enabled
                          ? action.color.withValues(alpha: 0.25)
                          : Colors.transparent,
                    ),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        action.icon,
                        size: 21,
                        color: enabled
                            ? action.color
                            : theme.colorScheme.onSurfaceVariant,
                      ),
                      const SizedBox(height: 5),
                      Text(
                        action.label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w600,
                          color: enabled
                              ? action.color
                              : theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          }).toList(),
        ),
        const SizedBox(height: 24),
        Card(
          child: Column(
            children: [
              _infoTile(
                context,
                icon: Icons.call_outlined,
                label: 'Telepon',
                value: contact.phoneNumber,
                onTap: ContactLauncher.phoneUri(contact.phoneNumber) != null
                    ? () => _launchAction(
                          'Telepon',
                          ContactLauncher.phoneUri(contact.phoneNumber),
                        )
                    : null,
              ),
              _divider(context),
              _infoTile(
                context,
                icon: Icons.chat_outlined,
                label: 'WhatsApp',
                value: contact.whatsappNumber,
                onTap: ContactLauncher.whatsappUri(contact.whatsappNumber) != null
                    ? () => _launchAction(
                          'WhatsApp',
                          ContactLauncher.whatsappUri(contact.whatsappNumber),
                        )
                    : null,
              ),
              _divider(context),
              _infoTile(
                context,
                icon: Icons.email_outlined,
                label: 'Email',
                value: contact.email,
                onTap: ContactLauncher.emailUri(contact.email) != null
                    ? () => _launchAction(
                          'Email',
                          ContactLauncher.emailUri(contact.email),
                        )
                    : null,
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        Card(
          child: Column(
            children: [
              _infoTile(
                context,
                icon: Icons.camera_alt_outlined,
                label: 'Instagram',
                value: contact.instagram,
                onTap: ContactLauncher.instagramUri(contact.instagram) != null
                    ? () => _launchAction(
                          'Instagram',
                          ContactLauncher.instagramUri(contact.instagram),
                        )
                    : null,
              ),
              _divider(context),
              _infoTile(
                context,
                icon: Icons.public_rounded,
                label: 'Facebook',
                value: contact.facebook,
                onTap: ContactLauncher.facebookUri(contact.facebook) != null
                    ? () => _launchAction(
                          'Facebook',
                          ContactLauncher.facebookUri(contact.facebook),
                        )
                    : null,
              ),
              _divider(context),
              _infoTile(
                context,
                icon: Icons.music_note_rounded,
                label: 'TikTok',
                value: contact.tiktok,
                onTap: ContactLauncher.tiktokUri(contact.tiktok) != null
                    ? () => _launchAction(
                          'TikTok',
                          ContactLauncher.tiktokUri(contact.tiktok),
                        )
                    : null,
              ),
              _divider(context),
              _infoTile(
                context,
                icon: Icons.send_outlined,
                label: 'Telegram',
                value: contact.telegram,
                onTap: ContactLauncher.telegramUri(contact.telegram) != null
                    ? () => _launchAction(
                          'Telegram',
                          ContactLauncher.telegramUri(contact.telegram),
                        )
                    : null,
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        Card(
          child: Column(
            children: [
              _infoTile(
                context,
                icon: Icons.location_on_outlined,
                label: 'Alamat / Info Tambahan',
                value: contact.address,
              ),
              _divider(context),
              _infoTile(
                context,
                icon: Icons.notes_rounded,
                label: 'Catatan Pribadi',
                value: contact.notes,
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _infoTile(
    BuildContext context, {
    required IconData icon,
    required String label,
    required String value,
    VoidCallback? onTap,
  }) {
    final theme = Theme.of(context);
    final hasValue = value.trim().isNotEmpty;
    return ListTile(
      onTap: hasValue ? onTap : null,
      leading: Icon(
        icon,
        color: hasValue
            ? theme.colorScheme.primary
            : theme.colorScheme.onSurfaceVariant.withValues(alpha: 0.45),
      ),
      title: Text(
        label,
        style: theme.textTheme.labelSmall?.copyWith(
          color: theme.colorScheme.onSurfaceVariant,
        ),
      ),
      subtitle: Text(
        hasValue ? value : '-',
        style: theme.textTheme.bodyMedium?.copyWith(
          color: hasValue
              ? theme.colorScheme.onSurface
              : theme.colorScheme.onSurfaceVariant.withValues(alpha: 0.5),
          fontWeight: hasValue ? FontWeight.w500 : FontWeight.w400,
        ),
      ),
      trailing: (hasValue && onTap != null)
          ? Icon(
              Icons.open_in_new_rounded,
              size: 16,
              color: theme.colorScheme.onSurfaceVariant,
            )
          : null,
    );
  }

  Widget _divider(BuildContext context) {
    return Divider(
      height: 1,
      indent: 56,
      endIndent: 16,
      color: Theme.of(context).colorScheme.outlineVariant.withValues(alpha: 0.35),
    );
  }
}

class _ActionSpec {
  final String label;
  final IconData icon;
  final Color color;
  final Uri? uri;

  const _ActionSpec({
    required this.label,
    required this.icon,
    required this.color,
    required this.uri,
  });
}
