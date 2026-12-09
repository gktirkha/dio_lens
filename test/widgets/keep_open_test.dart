import 'package:dio_lens/src/core/widgets/keep_alive.dart';
import 'package:dio_lens/src/features/request_detail/presentation/widgets/collapsible_section.dart';
import 'package:dio_lens/src/features/request_detail/presentation/widgets/json_tree_view.dart';
import 'package:dio_lens/src/theme/dio_lens_theme_scope.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// A lazy list with [child] first and tall rows after it, so scrolling to the
/// end drops [child] unless it is kept alive.
Future<void> pumpList(WidgetTester tester, Widget child) async {
  tester.view
    ..physicalSize = const Size(400, 600)
    ..devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      home: DioLensThemeScope(
        child: Material(
          child: ListView.separated(
            itemCount: 12,
            separatorBuilder: (_, _) => const SizedBox(height: 8),
            itemBuilder: (_, i) =>
                i == 0 ? child : SizedBox(height: 300, child: Text('row $i')),
          ),
        ),
      ),
    ),
  );
}

Future<void> scrollAwayAndBack(WidgetTester tester) async {
  await tester.drag(find.byType(ListView), const Offset(0, -4000));
  await tester.pumpAndSettle();
  expect(find.text('row 11'), findsOneWidget);
  await tester.drag(find.byType(ListView), const Offset(0, 4000));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('an opened section stays open after scrolling away', (
    tester,
  ) async {
    await pumpList(
      tester,
      const CollapsibleSection(title: 'Raw body', child: Text('raw text')),
    );
    expect(find.text('raw text'), findsNothing);
    await tester.tap(find.text('Raw body'));
    await tester.pumpAndSettle();
    expect(find.text('raw text'), findsOneWidget);

    await scrollAwayAndBack(tester);
    expect(find.text('raw text'), findsOneWidget);
  });

  testWidgets('a closed JSON node stays closed after scrolling away', (
    tester,
  ) async {
    await pumpList(
      tester,
      const JsonTreeView(
        value: {
          'user': {'name': 'Ada'},
        },
      ),
    );
    expect(find.textContaining('Ada', findRichText: true), findsOneWidget);
    await tester.tap(find.textContaining('"user"', findRichText: true).first);
    await tester.pumpAndSettle();
    expect(find.textContaining('Ada', findRichText: true), findsNothing);

    await scrollAwayAndBack(tester);
    expect(find.textContaining('Ada', findRichText: true), findsNothing);
  });

  testWidgets('a page kept alive keeps its state off screen', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: DioLensThemeScope(
          child: DefaultTabController(
            length: 2,
            child: Material(
              child: TabBarView(
                children: [
                  const KeepAlivePage(
                    child: CollapsibleSection(
                      title: 'Headers',
                      child: Text('header list'),
                    ),
                  ),
                  const Text('other tab'),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Headers'));
    await tester.pumpAndSettle();
    final controller = DefaultTabController.of(
      tester.element(find.text('Headers')),
    );
    controller.animateTo(1);
    await tester.pumpAndSettle();
    expect(find.text('other tab'), findsOneWidget);
    controller.animateTo(0);
    await tester.pumpAndSettle();
    expect(find.text('header list'), findsOneWidget);
  });
}
