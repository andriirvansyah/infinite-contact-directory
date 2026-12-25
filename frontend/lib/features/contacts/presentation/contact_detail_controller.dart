import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../data/contact_model.dart';
import '../data/contact_repository.dart';
import 'contacts_controller.dart';

final contactDetailProvider =
    FutureProvider.autoDispose.family<ContactModel, String>((ref, id) async {
  // Prefer fresh fetch from backend so detail screen always reflects MongoDB state
  final repo = ref.watch(contactRepositoryProvider);
  try {
    final fresh = await repo.getContactById(id);
    return fresh;
  } catch (e) {
    // If offline/error, fallback only when we already hold the item in memory
    final cached = ref
        .read(contactsControllerProvider)
        .items
        .where((c) => c.id == id);
    if (cached.isNotEmpty) {
      return cached.first;
    }
    rethrow;
  }
});
