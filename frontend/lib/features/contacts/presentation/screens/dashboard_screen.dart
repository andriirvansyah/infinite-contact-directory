import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../auth/presentation/auth_controller.dart';
import '../contacts_controller.dart';
import '../widgets/contact_avatar.dart';
import '../widgets/infinite_contact_grid.dart';
import '../widgets/state_views.dart';

class DashboardScreen extends ConsumerStatefulWidget {
  const DashboardScreen({super.key});

  @override
  ConsumerState<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends ConsumerState<DashboardScreen> {
  bool _expandedBoard = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final authState = ref.watch(authControllerProvider);
    final contactsState = ref.watch(contactsControllerProvider);
    final notifier = ref.read(contactsControllerProvider.notifier);

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            _buildHeader(context, authState.user?.name ?? 'Pengguna', contactsState.total),
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 4, 12, 8),
              child: Row(
                children: [
                  Expanded(
                    child: InkWell(
                      onTap: () => context.push('/search'),
                      borderRadius: BorderRadius.circular(14),
                      child: Container(
                        height: 46,
                        padding: const EdgeInsets.symmetric(horizontal: 14),
                        decoration: BoxDecoration(
                          color: theme.brightness == Brightness.dark
                              ? const Color(0xFF1E293B)
                              : Colors.white,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: theme.colorScheme.outlineVariant
                                .withValues(alpha: 0.55),
                          ),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              Icons.search_rounded,
                              size: 20,
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                'Cari nama atau nomor telepon...',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 13.5,
                                  color: theme.colorScheme.onSurfaceVariant,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Tooltip(
                    message: _expandedBoard
                        ? 'Kembali ke grid 5 kolom'
                        : 'Mode papan lebar (geser kanan/kiri)',
                    child: Material(
                      color: _expandedBoard
                          ? theme.colorScheme.primaryContainer
                          : (theme.brightness == Brightness.dark
                              ? const Color(0xFF1E293B)
                              : Colors.white),
                      borderRadius: BorderRadius.circular(14),
                      child: InkWell(
                        onTap: () => setState(() => _expandedBoard = !_expandedBoard),
                        borderRadius: BorderRadius.circular(14),
                        child: Container(
                          width: 46,
                          height: 46,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: _expandedBoard
                                  ? theme.colorScheme.primary.withValues(alpha: 0.4)
                                  : theme.colorScheme.outlineVariant
                                      .withValues(alpha: 0.55),
                            ),
                          ),
                          child: Icon(
                            _expandedBoard
                                ? Icons.view_column_rounded
                                : Icons.open_with_rounded,
                            size: 20,
                            color: _expandedBoard
                                ? theme.colorScheme.primary
                                : theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            if (_expandedBoard)
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 0, 14, 6),
                child: Row(
                  children: [
                    Icon(
                      Icons.swipe_rounded,
                      size: 14,
                      color: theme.colorScheme.primary,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      'Mode Papan Lebar: geser kanan, kiri, atas & bawah',
                      style: TextStyle(
                        fontSize: 11.5,
                        color: theme.colorScheme.primary,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
            Expanded(
              child: _buildBody(context, contactsState, notifier),
            ),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.push('/contacts/add'),
        icon: const Icon(Icons.person_add_alt_1_rounded),
        label: const Text('Tambah'),
      ),
    );
  }

  Widget _buildHeader(BuildContext context, String userName, int totalContacts) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 12, 8),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Direktori Kontak',
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.4,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '$totalContacts kontak tersimpan',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
          InkWell(
            onTap: () => context.push('/profile'),
            borderRadius: BorderRadius.circular(14),
            child: Padding(
              padding: const EdgeInsets.all(4),
              child: ContactAvatar(
                name: userName,
                size: 40,
                borderRadius: 13,
                fontSize: 14,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBody(
    BuildContext context,
    ContactsState state,
    ContactsController notifier,
  ) {
    if (state.isInitialLoading && state.items.isEmpty) {
      return const ContactGridSkeleton();
    }

    if (state.errorMessage != null && state.items.isEmpty) {
      return ErrorStateView(
        message: state.errorMessage!,
        onRetry: notifier.loadInitial,
      );
    }

    if (state.items.isEmpty) {
      return RefreshIndicator(
        onRefresh: notifier.refresh,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          children: [
            SizedBox(
              height: MediaQuery.of(context).size.height * 0.58,
              child: EmptyContactsView(
                onAction: () => context.push('/contacts/add'),
              ),
            ),
          ],
        ),
      );
    }

    return InfiniteContactGrid(
      contacts: state.items,
      hasNextPage: state.hasNextPage,
      isLoadingMore: state.isLoadingMore,
      loadMoreError: state.loadMoreError,
      expandedBoard: _expandedBoard,
      onRefresh: notifier.refresh,
      onLoadMore: notifier.loadMore,
      onTapContact: (contact) => context.push('/contacts/${contact.id}'),
    );
  }
}
