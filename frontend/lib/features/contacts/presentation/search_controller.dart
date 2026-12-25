import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/config/app_config.dart';
import '../../../core/network/api_exception.dart';
import '../data/contact_model.dart';
import '../data/contact_repository.dart';

class SearchContactsState {
  final String query;
  final List<ContactModel> results;
  final int total;
  final int currentPage;
  final bool hasNextPage;
  final bool isLoading;
  final bool isLoadingMore;
  final String? errorMessage;

  const SearchContactsState({
    this.query = '',
    this.results = const [],
    this.total = 0,
    this.currentPage = 0,
    this.hasNextPage = false,
    this.isLoading = false,
    this.isLoadingMore = false,
    this.errorMessage,
  });

  SearchContactsState copyWith({
    String? query,
    List<ContactModel>? results,
    int? total,
    int? currentPage,
    bool? hasNextPage,
    bool? isLoading,
    bool? isLoadingMore,
    String? errorMessage,
    bool clearError = false,
  }) {
    return SearchContactsState(
      query: query ?? this.query,
      results: results ?? this.results,
      total: total ?? this.total,
      currentPage: currentPage ?? this.currentPage,
      hasNextPage: hasNextPage ?? this.hasNextPage,
      isLoading: isLoading ?? this.isLoading,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}

class SearchContactsController extends Notifier<SearchContactsState> {
  int _requestSequence = 0;

  @override
  SearchContactsState build() => const SearchContactsState();

  ContactRepository get _repo => ref.read(contactRepositoryProvider);

  Future<void> search(String rawQuery) async {
    final trimmed = rawQuery.trim();
    final seq = ++_requestSequence;

    if (trimmed.isEmpty) {
      state = const SearchContactsState();
      return;
    }

    state = state.copyWith(
      query: trimmed,
      isLoading: true,
      clearError: true,
    );

    try {
      final result = await _repo.searchContacts(
        query: trimmed,
        page: 1,
        limit: AppConfig.defaultPageSize,
      );
      if (seq != _requestSequence) return; // Ignore stale response
      state = SearchContactsState(
        query: trimmed,
        results: result.items,
        total: result.meta.total,
        currentPage: result.meta.page,
        hasNextPage: result.meta.hasNextPage,
      );
    } on ApiException catch (e) {
      if (seq != _requestSequence) return;
      state = state.copyWith(isLoading: false, errorMessage: e.message);
    } catch (_) {
      if (seq != _requestSequence) return;
      state = state.copyWith(
        isLoading: false,
        errorMessage: 'Gagal mencari kontak.',
      );
    }
  }

  Future<void> loadMore() async {
    if (state.query.isEmpty || state.isLoading || state.isLoadingMore || !state.hasNextPage) {
      return;
    }
    final seq = _requestSequence;
    state = state.copyWith(isLoadingMore: true);
    try {
      final result = await _repo.searchContacts(
        query: state.query,
        page: state.currentPage + 1,
        limit: AppConfig.defaultPageSize,
      );
      if (seq != _requestSequence) return;
      final existing = state.results.map((c) => c.id).toSet();
      final merged = [...state.results];
      for (final item in result.items) {
        if (existing.add(item.id)) merged.add(item);
      }
      state = state.copyWith(
        results: merged,
        currentPage: result.meta.page,
        total: result.meta.total,
        hasNextPage: result.meta.hasNextPage,
        isLoadingMore: false,
      );
    } catch (_) {
      if (seq != _requestSequence) return;
      state = state.copyWith(isLoadingMore: false);
    }
  }

  void clear() {
    _requestSequence++;
    state = const SearchContactsState();
  }
}

final searchContactsControllerProvider =
    NotifierProvider<SearchContactsController, SearchContactsState>(
  SearchContactsController.new,
);
