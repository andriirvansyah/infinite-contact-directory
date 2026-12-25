import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/config/app_config.dart';
import '../../../core/network/api_exception.dart';
import '../../auth/presentation/auth_controller.dart';
import '../data/contact_model.dart';
import '../data/contact_repository.dart';

class ContactsState {
  final List<ContactModel> items;
  final int currentPage;
  final int total;
  final bool hasNextPage;
  final bool isInitialLoading;
  final bool isLoadingMore;
  final bool isRefreshing;
  final String? errorMessage;
  final String? loadMoreError;

  const ContactsState({
    this.items = const [],
    this.currentPage = 0,
    this.total = 0,
    this.hasNextPage = true,
    this.isInitialLoading = false,
    this.isLoadingMore = false,
    this.isRefreshing = false,
    this.errorMessage,
    this.loadMoreError,
  });

  ContactsState copyWith({
    List<ContactModel>? items,
    int? currentPage,
    int? total,
    bool? hasNextPage,
    bool? isInitialLoading,
    bool? isLoadingMore,
    bool? isRefreshing,
    String? errorMessage,
    String? loadMoreError,
    bool clearError = false,
    bool clearLoadMoreError = false,
  }) {
    return ContactsState(
      items: items ?? this.items,
      currentPage: currentPage ?? this.currentPage,
      total: total ?? this.total,
      hasNextPage: hasNextPage ?? this.hasNextPage,
      isInitialLoading: isInitialLoading ?? this.isInitialLoading,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
      isRefreshing: isRefreshing ?? this.isRefreshing,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      loadMoreError:
          clearLoadMoreError ? null : (loadMoreError ?? this.loadMoreError),
    );
  }
}

class ContactsController extends Notifier<ContactsState> {
  @override
  ContactsState build() {
    final authStatus = ref.watch(authControllerProvider.select((s) => s.status));
    if (authStatus == AuthStatus.authenticated) {
      Future.microtask(loadInitial);
      return const ContactsState(isInitialLoading: true);
    }
    return const ContactsState();
  }

  ContactRepository get _repo => ref.read(contactRepositoryProvider);

  Future<void> loadInitial() async {
    state = state.copyWith(
      isInitialLoading: true,
      clearError: true,
      clearLoadMoreError: true,
    );
    try {
      final result = await _repo.fetchContacts(
        page: 1,
        limit: AppConfig.defaultPageSize,
      );
      state = ContactsState(
        items: _dedupe(result.items),
        currentPage: result.meta.page,
        total: result.meta.total,
        hasNextPage: result.meta.hasNextPage,
      );
    } on ApiException catch (e) {
      state = state.copyWith(
        isInitialLoading: false,
        errorMessage: e.message,
      );
    } catch (_) {
      state = state.copyWith(
        isInitialLoading: false,
        errorMessage: 'Gagal memuat daftar kontak.',
      );
    }
  }

  Future<void> refresh() async {
    if (state.isRefreshing) return;
    state = state.copyWith(
      isRefreshing: true,
      clearError: true,
      clearLoadMoreError: true,
    );
    try {
      final result = await _repo.fetchContacts(
        page: 1,
        limit: AppConfig.defaultPageSize,
      );
      state = ContactsState(
        items: _dedupe(result.items),
        currentPage: result.meta.page,
        total: result.meta.total,
        hasNextPage: result.meta.hasNextPage,
      );
    } on ApiException catch (e) {
      state = state.copyWith(
        isRefreshing: false,
        errorMessage: state.items.isEmpty ? e.message : null,
        loadMoreError: state.items.isNotEmpty ? e.message : null,
      );
    } catch (_) {
      state = state.copyWith(
        isRefreshing: false,
        errorMessage: state.items.isEmpty ? 'Gagal menyegarkan kontak.' : null,
      );
    }
  }

  Future<void> loadMore() async {
    if (state.isInitialLoading ||
        state.isRefreshing ||
        state.isLoadingMore ||
        !state.hasNextPage) {
      return;
    }

    state = state.copyWith(isLoadingMore: true, clearLoadMoreError: true);
    try {
      final nextPage = state.currentPage + 1;
      final result = await _repo.fetchContacts(
        page: nextPage,
        limit: AppConfig.defaultPageSize,
      );

      final existingIds = state.items.map((c) => c.id).toSet();
      final merged = <ContactModel>[...state.items];
      for (final item in result.items) {
        if (existingIds.add(item.id)) {
          merged.add(item);
        }
      }

      state = state.copyWith(
        items: merged,
        currentPage: result.meta.page,
        total: result.meta.total,
        hasNextPage: result.meta.hasNextPage,
        isLoadingMore: false,
      );
    } on ApiException catch (e) {
      state = state.copyWith(
        isLoadingMore: false,
        loadMoreError: e.message,
      );
    } catch (_) {
      state = state.copyWith(
        isLoadingMore: false,
        loadMoreError: 'Gagal memuat kontak berikutnya.',
      );
    }
  }

  void upsertContact(ContactModel contact) {
    final index = state.items.indexWhere((c) => c.id == contact.id);
    if (index >= 0) {
      final updated = [...state.items];
      updated[index] = contact;
      state = state.copyWith(items: updated);
    } else {
      state = state.copyWith(
        items: [contact, ...state.items],
        total: state.total + 1,
      );
    }
  }

  void removeContact(String contactId) {
    final before = state.items.length;
    final filtered = state.items.where((c) => c.id != contactId).toList();
    if (filtered.length != before) {
      state = state.copyWith(
        items: filtered,
        total: state.total > 0 ? state.total - 1 : 0,
      );
    }
  }

  List<ContactModel> _dedupe(List<ContactModel> list) {
    final seen = <String>{};
    final result = <ContactModel>[];
    for (final item in list) {
      if (seen.add(item.id)) {
        result.add(item);
      }
    }
    return result;
  }
}

final contactsControllerProvider =
    NotifierProvider<ContactsController, ContactsState>(ContactsController.new);
