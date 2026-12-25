import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:infinite_contact_directory/features/contacts/data/contact_model.dart';
import 'package:infinite_contact_directory/features/contacts/presentation/widgets/contact_tile.dart';
import 'package:infinite_contact_directory/features/contacts/presentation/widgets/infinite_contact_grid.dart';

void main() {
  testWidgets('InfiniteContactGrid renders 5 columns horizontally and handles taps',
      (tester) async {
    tester.view.physicalSize = const Size(412, 915);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final contacts = List.generate(
      25,
      (i) => ContactModel(
        id: 'id_$i',
        userId: 'u1',
        fullName: 'Kontak ${i + 1}',
      ),
    );

    ContactModel? tapped;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: InfiniteContactGrid(
            contacts: contacts,
            hasNextPage: false,
            isLoadingMore: false,
            onRefresh: () async {},
            onLoadMore: () {},
            onTapContact: (c) => tapped = c,
          ),
        ),
      ),
    );

    await tester.pumpAndSettle();

    // First 5 tiles must share the same vertical Y coordinate (same horizontal row)
    final rowTops = <double>{};
    for (var i = 0; i < 5; i++) {
      final topLeft = tester.getTopLeft(find.byKey(ValueKey('id_$i')));
      rowTops.add(topLeft.dy.roundToDouble());
    }
    expect(rowTops.length, 1);

    // 6th tile must be on the next row
    final firstY = tester.getTopLeft(find.byKey(const ValueKey('id_0'))).dy;
    final sixthY = tester.getTopLeft(find.byKey(const ValueKey('id_5'))).dy;
    expect(sixthY, greaterThan(firstY));

    // Tapping a contact tile invokes callback with the matching contact
    await tester.tap(find.byType(ContactTile).first);
    expect(tapped?.id, 'id_0');
  });

  testWidgets('InfiniteContactGrid expands horizontally in wide board mode',
      (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final contacts = List.generate(
      20,
      (i) => ContactModel(
        id: 'w_$i',
        userId: 'u1',
        fullName: 'User ${i + 1}',
      ),
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: InfiniteContactGrid(
            contacts: contacts,
            hasNextPage: false,
            isLoadingMore: false,
            expandedBoard: true,
            onRefresh: () async {},
            onLoadMore: () {},
            onTapContact: (_) {},
          ),
        ),
      ),
    );

    await tester.pumpAndSettle();

    // In wide board mode (10 columns), tile 0 and tile 5 should sit on the SAME row
    final y0 = tester.getTopLeft(find.byKey(const ValueKey('w_0'))).dy;
    final y5 = tester.getTopLeft(find.byKey(const ValueKey('w_5'))).dy;
    expect(y0, closeTo(y5, 0.5));

    // And horizontal dragging works smoothly
    final x0Before = tester.getTopLeft(find.byKey(const ValueKey('w_0'))).dx;
    await tester.drag(find.byType(SingleChildScrollView).first, const Offset(-180, 0));
    await tester.pumpAndSettle();
    final x0After = tester.getTopLeft(find.byKey(const ValueKey('w_0'))).dx;
    expect(x0After, lessThan(x0Before));
  });
}
