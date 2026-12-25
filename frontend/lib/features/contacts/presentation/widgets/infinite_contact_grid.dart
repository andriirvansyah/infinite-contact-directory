import 'package:material_ui/material_ui.dart';
import '../../data/contact_model.dart';
import 'contact_tile.dart';

/// Board grid dua arah (horizontal + vertical scrolling) dengan target
/// **5 kotak terlihat secara horizontal** pada layar smartphone Android.
///
/// - Mode default (`expandedBoard = false`): 5 kolom per baris tepat memenuhi
///   lebar layar (dengan floor lebar minimal agar layar sangat sempit tetap
///   nyaman dan dapat digeser secara horizontal).
/// - Mode papan lebar (`expandedBoard = true`): ukuran kotak tetap sama seperti
///   mode 5 kolom, namun papan memiliki 10 kolom per baris sehingga pengguna
///   dapat menggeser papan ke kanan/kiri serta atas/bawah layaknya kanvas tak terbatas.
class InfiniteContactGrid extends StatefulWidget {
  final List<ContactModel> contacts;
  final bool hasNextPage;
  final bool isLoadingMore;
  final String? loadMoreError;
  final bool expandedBoard;
  final Future<void> Function() onRefresh;
  final VoidCallback onLoadMore;
  final ValueChanged<ContactModel> onTapContact;

  const InfiniteContactGrid({
    super.key,
    required this.contacts,
    required this.hasNextPage,
    required this.isLoadingMore,
    required this.onRefresh,
    required this.onLoadMore,
    required this.onTapContact,
    this.loadMoreError,
    this.expandedBoard = false,
  });

  @override
  State<InfiniteContactGrid> createState() => _InfiniteContactGridState();
}

class _InfiniteContactGridState extends State<InfiniteContactGrid> {
  final ScrollController _verticalController = ScrollController();
  final ScrollController _horizontalController = ScrollController();

  static const int _targetVisibleColumns = 5;
  static const int _expandedColumns = 10;
  static const double _horizontalPadding = 12;
  static const double _spacing = 8;
  static const double _minTileWidth = 64;

  @override
  void initState() {
    super.initState();
    _verticalController.addListener(_onVerticalScroll);
  }

  @override
  void dispose() {
    _verticalController.removeListener(_onVerticalScroll);
    _verticalController.dispose();
    _horizontalController.dispose();
    super.dispose();
  }

  void _onVerticalScroll() {
    if (!_verticalController.hasClients) return;
    final pos = _verticalController.position;
    if (pos.pixels >= pos.maxScrollExtent - 280) {
      if (widget.hasNextPage && !widget.isLoadingMore) {
        widget.onLoadMore();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final viewportWidth = constraints.maxWidth;
        final availableForFive =
            viewportWidth - (_horizontalPadding * 2) - (_spacing * (_targetVisibleColumns - 1));
        final computedTileWidth = availableForFive / _targetVisibleColumns;
        final tileWidth = computedTileWidth < _minTileWidth
            ? _minTileWidth
            : computedTileWidth;
        final tileHeight = tileWidth * 1.30;

        final columns = widget.expandedBoard ? _expandedColumns : _targetVisibleColumns;
        final boardContentWidth =
            (_horizontalPadding * 2) + (columns * tileWidth) + ((columns - 1) * _spacing);
        final canvasWidth =
            boardContentWidth < viewportWidth ? viewportWidth : boardContentWidth;

        return RefreshIndicator(
          onRefresh: widget.onRefresh,
          child: SingleChildScrollView(
            controller: _horizontalController,
            scrollDirection: Axis.horizontal,
            physics: const AlwaysScrollableScrollPhysics(
              parent: BouncingScrollPhysics(),
            ),
            child: SizedBox(
              width: canvasWidth,
              height: constraints.maxHeight,
              child: CustomScrollView(
                controller: _verticalController,
                physics: const AlwaysScrollableScrollPhysics(
                  parent: BouncingScrollPhysics(),
                ),
                slivers: [
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(
                      _horizontalPadding,
                      8,
                      _horizontalPadding,
                      12,
                    ),
                    sliver: SliverGrid(
                      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: columns,
                        crossAxisSpacing: _spacing,
                        mainAxisSpacing: _spacing,
                        mainAxisExtent: tileHeight,
                      ),
                      delegate: SliverChildBuilderDelegate(
                        (context, index) {
                          final contact = widget.contacts[index];
                          return ContactTile(
                            key: ValueKey(contact.id),
                            contact: contact,
                            width: tileWidth,
                            height: tileHeight,
                            onTap: () => widget.onTapContact(contact),
                          );
                        },
                        childCount: widget.contacts.length,
                      ),
                    ),
                  ),
                  SliverToBoxAdapter(
                    child: _buildFooter(context),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildFooter(BuildContext context) {
    final theme = Theme.of(context);
    if (widget.isLoadingMore) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 24),
        child: Center(
          child: SizedBox(
            width: 26,
            height: 26,
            child: CircularProgressIndicator(strokeWidth: 2.6),
          ),
        ),
      );
    }

    if (widget.loadMoreError != null) {
      return Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
        child: Column(
          children: [
            Text(
              widget.loadMoreError!,
              textAlign: TextAlign.center,
              style: TextStyle(color: theme.colorScheme.error, fontSize: 13),
            ),
            const SizedBox(height: 8),
            TextButton.icon(
              onPressed: widget.onLoadMore,
              icon: const Icon(Icons.refresh_rounded, size: 18),
              label: const Text('Muat ulang'),
            ),
          ],
        ),
      );
    }

    if (!widget.hasNextPage && widget.contacts.isNotEmpty) {
      return Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
        child: Center(
          child: Text(
            'Semua ${widget.contacts.length} kontak telah dimuat',
            style: TextStyle(
              fontSize: 12,
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ),
      );
    }

    return const SizedBox(height: 96);
  }
}
