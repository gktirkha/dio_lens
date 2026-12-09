import 'package:dio_lens/dio_lens.dart';
import 'package:dio_lens/src/features/request_home/presentation/widgets/request_kind_bar.dart';
import 'package:dio_lens/src/features/request_home/presentation/widgets/request_list_tile.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/widget_harness.dart';

void main() {
  Future<Harness> open(
    WidgetTester tester,
    Set<DioLensRequestKind> kinds,
  ) async {
    final h = await Harness.start(
      tester,
      settings: DioLensSettings(
        showBubble: false,
        showNotification: false,
        requestKinds: kinds,
      ),
    );
    await h.send(
      (dio) => dio.post('/graphql', data: {'query': 'query Me { me { id } }'}),
    );
    await h.send((dio) => dio.get('/v1/orders'));
    DioLens.open();
    await h.settle();
    return h;
  }

  Iterable<String> segments(WidgetTester tester) => tester
      .widgetList<Text>(
        find.descendant(
          of: find.byType(RequestKindBar),
          matching: find.byType(Text),
        ),
      )
      .map((t) => t.data!);

  testWidgets('tabs keep the given order; the first is picked', (tester) async {
    await open(tester, {
      DioLensRequestKind.graphql,
      DioLensRequestKind.http,
      DioLensRequestKind.all,
    });
    expect(segments(tester), ['GQL', 'HTTP', 'All']);
    expect(find.byType(RequestListTile), findsOneWidget);
    expect(find.textContaining('/graphql', findRichText: true), findsWidgets);

    await tester.tap(
      find.descendant(
        of: find.byType(RequestKindBar),
        matching: find.text('All'),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byType(RequestListTile), findsNWidgets(2));
  });

  testWidgets('a single kind hides the switch and filters the list', (
    tester,
  ) async {
    await open(tester, {DioLensRequestKind.http});
    expect(find.byType(RequestKindBar), findsNothing);
    expect(find.byType(RequestListTile), findsOneWidget);
    expect(find.textContaining('/v1/orders', findRichText: true), findsWidgets);
  });

  testWidgets('only All hides the switch and lists everything', (tester) async {
    await open(tester, {DioLensRequestKind.all});
    expect(find.byType(RequestKindBar), findsNothing);
    expect(find.byType(RequestListTile), findsNWidgets(2));
  });

  test('code only: not stored, defaults to All, HTTP, GQL', () {
    expect(const DioLensSettings().requestKinds.toList(), [
      DioLensRequestKind.all,
      DioLensRequestKind.http,
      DioLensRequestKind.graphql,
    ]);
    final json = const DioLensSettings(
      requestKinds: {DioLensRequestKind.graphql},
    ).toJson();
    expect(json.keys.where((k) => k.contains('kind')), isEmpty);
  });
}
