import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/network/api_exception.dart';
import '../../data/contact_model.dart';
import '../../data/contact_repository.dart';
import '../contact_detail_controller.dart';
import '../contacts_controller.dart';
import '../widgets/contact_form.dart';
import '../widgets/state_views.dart';

class EditContactScreen extends ConsumerStatefulWidget {
  final String contactId;
  final ContactModel? initialContact;

  const EditContactScreen({
    super.key,
    required this.contactId,
    this.initialContact,
  });

  @override
  ConsumerState<EditContactScreen> createState() => _EditContactScreenState();
}

class _EditContactScreenState extends ConsumerState<EditContactScreen> {
  bool _isSubmitting = false;

  Future<void> _handleSubmit(ContactFormData formData) async {
    setState(() => _isSubmitting = true);
    try {
      final updated = await ref.read(contactRepositoryProvider).updateContact(
            id: widget.contactId,
            input: formData,
          );
      ref.read(contactsControllerProvider.notifier).upsertContact(updated);
      ref.invalidate(contactDetailProvider(widget.contactId));
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('${updated.fullName} berhasil diperbarui')),
      );
      context.pop();
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _isSubmitting = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.message)),
      );
    } catch (_) {
      if (!mounted) return;
      setState(() => _isSubmitting = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Gagal memperbarui kontak.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final existing = widget.initialContact;
    if (existing != null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Edit Kontak')),
        body: ContactForm(
          initialContact: existing,
          submitLabel: 'Simpan Perubahan',
          isSubmitting: _isSubmitting,
          onSubmit: _handleSubmit,
        ),
      );
    }

    final asyncContact = ref.watch(contactDetailProvider(widget.contactId));
    return Scaffold(
      appBar: AppBar(title: const Text('Edit Kontak')),
      body: asyncContact.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, _) => ErrorStateView(
          message: err.toString(),
          onRetry: () => ref.invalidate(contactDetailProvider(widget.contactId)),
        ),
        data: (contact) => ContactForm(
          initialContact: contact,
          submitLabel: 'Simpan Perubahan',
          isSubmitting: _isSubmitting,
          onSubmit: _handleSubmit,
        ),
      ),
    );
  }
}
