import 'package:flutter_test/flutter_test.dart';
import 'package:infinite_contact_directory/core/network/api_client.dart';
import 'package:infinite_contact_directory/core/network/api_exception.dart';
import 'package:infinite_contact_directory/features/auth/data/auth_repository.dart';
import 'package:infinite_contact_directory/features/contacts/data/contact_model.dart';
import 'package:infinite_contact_directory/features/contacts/data/contact_repository.dart';
import 'package:mocktail/mocktail.dart';

class _MockApiClient extends Mock implements ApiClient {}

void main() {
  late _MockApiClient apiClient;

  setUp(() {
    apiClient = _MockApiClient();
  });

  group('offline demo auth', () {
    test('accepts the demo credentials without using the API', () async {
      final repository = AuthRepository(apiClient, demoMode: true);

      final session = await repository.login(
        email: 'demo@example.com',
        password: 'Demo1234',
      );

      expect(session.user.name, 'Pengguna Demo');
      expect(session.accessToken, 'offline-demo-access-token');
      verifyZeroInteractions(apiClient);
    });

    test('rejects invalid credentials without using the API', () async {
      final repository = AuthRepository(apiClient, demoMode: true);

      await expectLater(
        repository.login(email: 'wrong@example.com', password: 'Demo1234'),
        throwsA(isA<ApiException>()),
      );
      verifyZeroInteractions(apiClient);
    });
  });

  group('offline demo contacts', () {
    test('loads sample contacts, searches, and mutates them locally', () async {
      final repository = ContactRepository(apiClient, demoMode: true);

      final initial = await repository.fetchContacts(limit: 50);
      expect(initial.items, hasLength(15));
      expect(initial.meta.total, 15);

      final search = await repository.searchContacts(query: 'alya');
      expect(search.items.map((contact) => contact.fullName), ['Alya Putri']);

      final created = await repository.createContact(
        const ContactFormData(
          fullName: 'Zoe Demo',
          phoneNumber: '08000000099',
        ),
      );
      expect((await repository.fetchContacts()).items.first.id, created.id);

      final updated = await repository.updateContact(
        id: created.id,
        input: const ContactFormData(
          fullName: 'Zoe Updated',
          phoneNumber: '08000000098',
        ),
      );
      expect(updated.fullName, 'Zoe Updated');
      expect(await repository.getContactById(created.id), updated);

      await repository.deleteContact(created.id);
      expect((await repository.fetchContacts()).meta.total, 15);
      verifyZeroInteractions(apiClient);
    });
  });
}
