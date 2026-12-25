import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:infinite_contact_directory/features/auth/data/auth_models.dart';
import 'package:infinite_contact_directory/features/auth/presentation/auth_controller.dart';
import 'package:infinite_contact_directory/features/contacts/data/contact_model.dart';
import 'package:infinite_contact_directory/features/contacts/data/contact_repository.dart';
import 'package:infinite_contact_directory/features/contacts/presentation/contacts_controller.dart';
import 'package:mocktail/mocktail.dart';

class _MockContactRepository extends Mock implements ContactRepository {}

class _FakeAuthController extends AuthController {
  @override
  AuthState build() => const AuthState.authenticated(
        user: UserModel(
          id: 'u1',
          name: 'Test User',
          email: 'test@example.com',
        ),
      );
}

ContactModel _makeContact(String id, String name) => ContactModel(
      id: id,
      userId: 'u1',
      fullName: name,
      phoneNumber: '08120000$id',
    );

void main() {
  group('ContactsController pagination & deduplication', () {
    test('merges page 2 without duplicating overlapping contact IDs', () async {
      final mockRepo = _MockContactRepository();

      when(() => mockRepo.fetchContacts(page: 1, limit: 50)).thenAnswer(
        (_) async => PaginatedContacts(
          items: [_makeContact('1', 'Alpha'), _makeContact('2', 'Beta')],
          meta: const PaginationMeta(
            page: 1,
            limit: 50,
            total: 3,
            totalPages: 2,
            hasNextPage: true,
            hasPrevPage: false,
          ),
        ),
      );

      when(() => mockRepo.fetchContacts(page: 2, limit: 50)).thenAnswer(
        (_) async => PaginatedContacts(
          // ID '2' intentionally overlaps to verify deduplication
          items: [_makeContact('2', 'Beta'), _makeContact('3', 'Gamma')],
          meta: const PaginationMeta(
            page: 2,
            limit: 50,
            total: 3,
            totalPages: 2,
            hasNextPage: false,
            hasPrevPage: true,
          ),
        ),
      );

      final container = ProviderContainer(
        overrides: [
          authControllerProvider.overrideWith(_FakeAuthController.new),
          contactRepositoryProvider.overrideWithValue(mockRepo),
        ],
      );
      addTearDown(container.dispose);

      await container.read(contactsControllerProvider.notifier).loadInitial();
      expect(container.read(contactsControllerProvider).items.length, 2);

      await container.read(contactsControllerProvider.notifier).loadMore();
      final state = container.read(contactsControllerProvider);
      expect(state.items.map((c) => c.id).toList(), ['1', '2', '3']);
      expect(state.hasNextPage, isFalse);

      // Upsert & remove
      container
          .read(contactsControllerProvider.notifier)
          .upsertContact(_makeContact('4', 'Delta'));
      expect(container.read(contactsControllerProvider).items.first.id, '4');
      expect(container.read(contactsControllerProvider).total, 4);

      container.read(contactsControllerProvider.notifier).removeContact('2');
      expect(
        container.read(contactsControllerProvider).items.any((c) => c.id == '2'),
        isFalse,
      );
      expect(container.read(contactsControllerProvider).total, 3);
    });
  });
}
