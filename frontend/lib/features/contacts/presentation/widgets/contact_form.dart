import 'dart:io';
import 'package:material_ui/material_ui.dart';
import 'package:image_picker/image_picker.dart';
import '../../../../core/utils/validators.dart';
import '../../data/contact_model.dart';
import 'contact_avatar.dart';

class ContactForm extends StatefulWidget {
  final ContactModel? initialContact;
  final String submitLabel;
  final bool isSubmitting;
  final Future<void> Function(ContactFormData data) onSubmit;

  const ContactForm({
    super.key,
    this.initialContact,
    required this.submitLabel,
    required this.isSubmitting,
    required this.onSubmit,
  });

  @override
  State<ContactForm> createState() => _ContactFormState();
}

class _ContactFormState extends State<ContactForm> {
  final _formKey = GlobalKey<FormState>();
  final _picker = ImagePicker();

  late final TextEditingController _fullNameCtrl;
  late final TextEditingController _phoneCtrl;
  late final TextEditingController _whatsappCtrl;
  late final TextEditingController _instagramCtrl;
  late final TextEditingController _facebookCtrl;
  late final TextEditingController _tiktokCtrl;
  late final TextEditingController _telegramCtrl;
  late final TextEditingController _emailCtrl;
  late final TextEditingController _addressCtrl;
  late final TextEditingController _notesCtrl;

  String? _selectedPhotoPath;
  bool _removeExistingPhoto = false;

  @override
  void initState() {
    super.initState();
    final c = widget.initialContact;
    _fullNameCtrl = TextEditingController(text: c?.fullName ?? '');
    _phoneCtrl = TextEditingController(text: c?.phoneNumber ?? '');
    _whatsappCtrl = TextEditingController(text: c?.whatsappNumber ?? '');
    _instagramCtrl = TextEditingController(text: c?.instagram ?? '');
    _facebookCtrl = TextEditingController(text: c?.facebook ?? '');
    _tiktokCtrl = TextEditingController(text: c?.tiktok ?? '');
    _telegramCtrl = TextEditingController(text: c?.telegram ?? '');
    _emailCtrl = TextEditingController(text: c?.email ?? '');
    _addressCtrl = TextEditingController(text: c?.address ?? '');
    _notesCtrl = TextEditingController(text: c?.notes ?? '');
  }

  @override
  void dispose() {
    _fullNameCtrl.dispose();
    _phoneCtrl.dispose();
    _whatsappCtrl.dispose();
    _instagramCtrl.dispose();
    _facebookCtrl.dispose();
    _tiktokCtrl.dispose();
    _telegramCtrl.dispose();
    _emailCtrl.dispose();
    _addressCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickPhoto(ImageSource source) async {
    try {
      final picked = await _picker.pickImage(
        source: source,
        maxWidth: 1024,
        maxHeight: 1024,
        imageQuality: 85,
      );
      if (picked != null && mounted) {
        setState(() {
          _selectedPhotoPath = picked.path;
          _removeExistingPhoto = false;
        });
      }
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Tidak dapat mengakses foto. Periksa izin aplikasi.')),
      );
    }
  }

  void _showPhotoSheet() {
    final hasAnyPhoto = _selectedPhotoPath != null ||
        (!_removeExistingPhoto && (widget.initialContact?.hasPhoto ?? false));
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: const Text('Pilih dari Galeri'),
              onTap: () {
                Navigator.pop(ctx);
                _pickPhoto(ImageSource.gallery);
              },
            ),
            ListTile(
              leading: const Icon(Icons.camera_alt_outlined),
              title: const Text('Ambil dari Kamera'),
              onTap: () {
                Navigator.pop(ctx);
                _pickPhoto(ImageSource.camera);
              },
            ),
            if (hasAnyPhoto)
              ListTile(
                leading: Icon(
                  Icons.delete_outline_rounded,
                  color: Theme.of(ctx).colorScheme.error,
                ),
                title: Text(
                  'Hapus Foto',
                  style: TextStyle(color: Theme.of(ctx).colorScheme.error),
                ),
                onTap: () {
                  Navigator.pop(ctx);
                  setState(() {
                    _selectedPhotoPath = null;
                    _removeExistingPhoto = true;
                  });
                },
              ),
          ],
        ),
      ),
    );
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    if (!(_formKey.currentState?.validate() ?? false)) return;

    await widget.onSubmit(
      ContactFormData(
        fullName: _fullNameCtrl.text,
        phoneNumber: _phoneCtrl.text,
        whatsappNumber: _whatsappCtrl.text,
        instagram: _instagramCtrl.text,
        facebook: _facebookCtrl.text,
        tiktok: _tiktokCtrl.text,
        telegram: _telegramCtrl.text,
        email: _emailCtrl.text,
        address: _addressCtrl.text,
        notes: _notesCtrl.text,
        photoFilePath: _selectedPhotoPath,
        removePhoto: _removeExistingPhoto,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final existingUrl =
        _removeExistingPhoto ? '' : (widget.initialContact?.resolvedPhotoUrl ?? '');

    return Form(
      key: _formKey,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 36),
        children: [
          Center(
            child: GestureDetector(
              onTap: widget.isSubmitting ? null : _showPhotoSheet,
              child: Stack(
                children: [
                  if (_selectedPhotoPath != null)
                    ClipRRect(
                      borderRadius: BorderRadius.circular(28),
                      child: Image.file(
                        File(_selectedPhotoPath!),
                        width: 100,
                        height: 100,
                        fit: BoxFit.cover,
                      ),
                    )
                  else
                    ContactAvatar(
                      name: _fullNameCtrl.text.isEmpty
                          ? (widget.initialContact?.fullName ?? 'K')
                          : _fullNameCtrl.text,
                      photoUrl: existingUrl,
                      size: 100,
                      borderRadius: 28,
                      fontSize: 34,
                    ),
                  Positioned(
                    right: 0,
                    bottom: 0,
                    child: Container(
                      width: 34,
                      height: 34,
                      decoration: BoxDecoration(
                        color: theme.colorScheme.primary,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: theme.scaffoldBackgroundColor,
                          width: 2.5,
                        ),
                      ),
                      child: Icon(
                        Icons.camera_alt_rounded,
                        size: 16,
                        color: theme.colorScheme.onPrimary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 8),
          Center(
            child: Text(
              'Ketuk untuk mengunggah foto profil',
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
          const SizedBox(height: 24),
          _sectionTitle(context, 'Informasi Utama'),
          const SizedBox(height: 12),
          TextFormField(
            controller: _fullNameCtrl,
            textCapitalization: TextCapitalization.words,
            decoration: const InputDecoration(
              labelText: 'Nama Lengkap *',
              prefixIcon: Icon(Icons.person_outline_rounded),
            ),
            validator: Validators.contactFullName,
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: 14),
          TextFormField(
            controller: _phoneCtrl,
            keyboardType: TextInputType.phone,
            decoration: const InputDecoration(
              labelText: 'Nomor Telepon',
              hintText: '+6281234567890',
              prefixIcon: Icon(Icons.call_outlined),
            ),
            validator: (v) =>
                Validators.optionalPhone(v, label: 'Nomor telepon'),
          ),
          const SizedBox(height: 14),
          TextFormField(
            controller: _whatsappCtrl,
            keyboardType: TextInputType.phone,
            decoration: const InputDecoration(
              labelText: 'Nomor WhatsApp',
              hintText: '081234567890',
              prefixIcon: Icon(Icons.chat_outlined),
            ),
            validator: (v) =>
                Validators.optionalPhone(v, label: 'Nomor WhatsApp'),
          ),
          const SizedBox(height: 14),
          TextFormField(
            controller: _emailCtrl,
            keyboardType: TextInputType.emailAddress,
            decoration: const InputDecoration(
              labelText: 'Email',
              hintText: 'nama@email.com',
              prefixIcon: Icon(Icons.email_outlined),
            ),
            validator: (v) => Validators.email(v, required: false),
          ),
          const SizedBox(height: 24),
          _sectionTitle(context, 'Media Sosial'),
          const SizedBox(height: 12),
          TextFormField(
            controller: _instagramCtrl,
            decoration: const InputDecoration(
              labelText: 'Instagram',
              hintText: '@username atau URL profil',
              prefixIcon: Icon(Icons.camera_alt_outlined),
            ),
          ),
          const SizedBox(height: 14),
          TextFormField(
            controller: _facebookCtrl,
            decoration: const InputDecoration(
              labelText: 'Facebook',
              hintText: 'username atau URL profil',
              prefixIcon: Icon(Icons.public_rounded),
            ),
          ),
          const SizedBox(height: 14),
          TextFormField(
            controller: _tiktokCtrl,
            decoration: const InputDecoration(
              labelText: 'TikTok',
              hintText: '@username',
              prefixIcon: Icon(Icons.music_note_rounded),
            ),
          ),
          const SizedBox(height: 14),
          TextFormField(
            controller: _telegramCtrl,
            decoration: const InputDecoration(
              labelText: 'Telegram',
              hintText: '@username',
              prefixIcon: Icon(Icons.send_outlined),
            ),
          ),
          const SizedBox(height: 24),
          _sectionTitle(context, 'Tambahan'),
          const SizedBox(height: 12),
          TextFormField(
            controller: _addressCtrl,
            maxLines: 2,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(
              labelText: 'Alamat / Info Tambahan',
              prefixIcon: Icon(Icons.location_on_outlined),
              alignLabelWithHint: true,
            ),
          ),
          const SizedBox(height: 14),
          TextFormField(
            controller: _notesCtrl,
            maxLines: 4,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(
              labelText: 'Catatan Pribadi',
              prefixIcon: Icon(Icons.notes_rounded),
              alignLabelWithHint: true,
            ),
          ),
          const SizedBox(height: 28),
          FilledButton(
            onPressed: widget.isSubmitting ? null : _submit,
            child: widget.isSubmitting
                ? const SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.5,
                      color: Colors.white,
                    ),
                  )
                : Text(widget.submitLabel),
          ),
        ],
      ),
    );
  }

  Widget _sectionTitle(BuildContext context, String label) {
    return Text(
      label,
      style: Theme.of(context).textTheme.titleSmall?.copyWith(
            fontWeight: FontWeight.w700,
            color: Theme.of(context).colorScheme.primary,
            letterSpacing: 0.2,
          ),
    );
  }
}
