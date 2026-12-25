import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/config/app_config.dart';
import '../../../../core/utils/debouncer.dart';
import '../search_controller.dart';
import '../widgets/contact_avatar.dart';
import '../widgets/state_views.dart';

class SearchContactScreen extends ConsumerStatefulWidget {
  const SearchContactScreen({super.key});

  @override
  ConsumerState<SearchContactScreen> createState() =>
      _SearchContactScreenState();
}

class _SearchContactScreenState extends ConsumerState<SearchContactScreen> {
  final _searchCtrl = TextEditingController();
  final _scrollCtrl = ScrollController();
  final _debouncer = Debouncer(delay: AppConfig.searchDebounce);

  @override
  void initState() {
    super.initState();
    _scrollCtrl.addListener(_onScroll);
  }

  @override
  void dispose() {
    _debouncer.dispose();
    _scrollCtrl.dispose();
    _searchCtrl.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (!_scrollCtrl.hasClients) return;
    if (_scrollCtrl.position.pixels >=
        _scrollCtrl.position.maxScrollExtent - 200) {
      ref.read(searchContactsControllerProvider.notifier).loadMore();
    }
  }

  void _onQueryChanged(String value) {
    setState(() {});
    _debouncer.run(() {
      ref.read(searchContactsControllerProvider.notifier).search(value);
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final state = ref.watch(searchContactsControllerProvider);

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: TextField(
          controller: _searchCtrl,
          autofocus: true,
          onChanged: _onQueryChanged,
          textInputAction: TextInputAction.search,
          onSubmitted: (v) =>
              ref.read(searchContactsControllerProvider.notifier).search(v),
          decoration: InputDecoration(
            hintText: 'Cari nama, telepon, WhatsApp...',
            border: InputBorder.none,
            enabledBorder: InputBorder.none,
            focusedBorder: InputBorder.none,
            fillColor: Colors.transparent,
            contentPadding: const EdgeInsets.symmetric(vertical: 12),
            suffixIcon: _searchCtrl.text.isNotEmpty
                ? IconButton(
                    icon: const Icon(Icons.close_rounded),
                    onPressed: () {
                      _searchCtrl.clear();
                      ref
                          .read(searchContactsControllerProvider.notifier)
                          .clear();
                      setState(() {});
                    },
                  )
                : null,
          ),
        ),
      ),
      body: _buildBody(context, theme, state),
    );
  }

  Widget _buildBody(
    BuildContext context,
    ThemeData theme,
    SearchContactsState state,
  ) {
    if (_searchCtrl.text.trim().isEmpty) {
      return const EmptyContactsView(
        icon: Icons.search_rounded,
        title: 'Cari Kontak',
        subtitle: 'Ketik nama lengkap, nomor telepon, WhatsApp, atau email.',
      );
    }

    if (state.isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (state.errorMessage != null) {
      return ErrorStateView(
        message: state.errorMessage!,
        onRetry: () => ref
            .read(searchContactsControllerProvider.notifier)
            .search(_searchCtrl.text),
      );
    }

    if (state.results.isEmpty) {
      return EmptyContactsView(
        icon: Icons.person_search_rounded,
        title: 'Tidak ditemukan',
        subtitle: 'Tidak ada kontak yang cocok dengan "${state.query}".',
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 6, 16, 6),
          child: Text(
            '${state.total} hasil ditemukan',
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
        Expanded(
          child: ListView.separated(
            controller: _scrollCtrl,
            padding: const EdgeInsets.fromLTRB(12, 4, 12, 24),
            itemCount: state.results.length + (state.isLoadingMore ? 1 : 0),
            separatorBuilder: (_, _) => const SizedBox(height: 6),
            itemBuilder: (context, index) {
              if (index >= state.results.length) {
                return const Padding(
                  padding: EdgeInsets.symmetric(vertical: 16),
                  child: Center(child: CircularProgressIndicator(strokeWidth: 2.5)),
                );
              }
              final contact = state.results[index];
              final subtitle = contact.phoneNumber.isNotEmpty
                  ? contact.phoneNumber
                  : (contact.whatsappNumber.isNotEmpty
                      ? contact.whatsappNumber
                      : contact.email);
              return Card(
                margin: EdgeInsets.zero,
                child: ListTile(
                  onTap: () => context.push('/contacts/${contact.id}'),
                  leading: Hero(
                    tag: 'contact-avatar-${contact.id}',
                    child: ContactAvatar(
                      name: contact.fullName,
                      photoUrl: contact.resolvedPhotoUrl,
                      size: 46,
                      borderRadius: 13,
                      fontSize: 16,
                    ),
                  ),
                  title: Text(
                    contact.fullName,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  subtitle: subtitle.isNotEmpty ? Text(subtitle) : null,
                  trailing: const Icon(Icons.chevron_right_rounded),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}
