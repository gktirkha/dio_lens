// Regressions found on a device: each test names the bug it guards against.

import 'package:dio/dio.dart';
import 'package:dio_lens/dio_lens.dart';
import 'package:dio_lens/src/core/runtime/dio_lens_runtime.dart';
import 'package:dio_lens/src/features/simulation/presentation/pages/simulation_editor_sheet.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/fake_adapter.dart';
import '../helpers/memory_storage.dart';
import '../helpers/widget_harness.dart';

const _quiet = DioLensSettings(showBubble: false, showNotification: false);

void main() {
  Future<Harness> openEditor(
    WidgetTester tester, {
    String path = '/v1/orders',
  }) async {
    final h = await Harness.start(tester, settings: _quiet);
    await h.send((dio) => dio.get(path, queryParameters: {'page': 2}));
    DioLens.open();
    await h.settle();
    await tester.tap(find.textContaining('/v1/orders', findRichText: true));
    await h.settle();
    await tester.tap(find.text('Simulate'));
    await h.settle();
    return h;
  }

  Finder editorScroll() => find
      .descendant(
        of: find.byType(SimulationEditorSheet),
        matching: find.byType(Scrollable),
      )
      .first;

  Future<void> scrollTo(WidgetTester tester, Finder f) =>
      tester.scrollUntilVisible(f, 200, scrollable: editorScroll());

  testWidgets('a Custom status survives the keyboard opening', (tester) async {
    final h = await openEditor(tester);
    await scrollTo(tester, find.text('Custom'));
    await tester.tap(find.text('Custom'));
    await h.settle();
    await tester.enterText(find.widgetWithText(TextField, '418'), '418');
    await tester.pump();
    // The keyboard takes the bottom half of the screen.
    tester.view.viewInsets = const FakeViewPadding(bottom: 450);
    addTearDown(tester.view.resetViewInsets);
    await h.settle();
    tester.view.resetViewInsets();
    await h.settle();
    await scrollTo(tester, find.text("418 I'm a teapot"));
    expect(find.text("418 I'm a teapot"), findsOneWidget);
    await tester.tap(find.text('Save'));
    await h.settle();
    expect(DioLens.simulations.value.rules.single.statusCode, 418);
  });

  testWidgets('switching through every behavior does not crash on duplicate '
      'keys', (tester) async {
    final h = await openEditor(tester);
    for (final b in [
      'Mock response',
      'HTTP error',
      'Malformed body',
      'Real response',
      'Network failure',
      'Mock response',
    ]) {
      await scrollTo(tester, find.text(b));
      await tester.tap(find.text(b));
      await h.settle();
      expect(tester.takeException(), isNull, reason: b);
    }
    expect(find.byType(SimulationEditorSheet), findsOneWidget);
  });

  testWidgets('clearing the Path field keeps it empty, not "*"', (
    tester,
  ) async {
    final h = await openEditor(tester);
    await tester.tap(find.text('Advanced'));
    await h.settle();
    final path = find.widgetWithText(TextField, '/v1/orders');
    await scrollTo(tester, path);
    await tester.enterText(path, '');
    await h.settle();
    final field = tester.widget<TextField>(
      find.widgetWithText(TextField, '/v1/users/*  (* matches one segment)'),
    );
    expect(field.controller!.text, '');
    await tester.enterText(
      find.widgetWithText(TextField, '/v1/users/*  (* matches one segment)'),
      '/v2/x',
    );
    await h.settle();
    expect(find.widgetWithText(TextField, '/v2/x'), findsOneWidget);
    expect(find.widgetWithText(TextField, '*/v2/x'), findsNothing);
  });

  testWidgets('"This request" keeps the query when the rule is edited from '
      'the Simulations tab', (tester) async {
    final h = await openEditor(tester);
    await tester.tap(find.text('This request'));
    await h.settle();
    await tester.tap(find.text('Save'));
    await h.settle();
    expect(DioLens.simulations.value.rules.single.match.query, 'page=2');

    // Let the "Simulating…" snackbar go so it doesn't cover Save.
    await tester.pump(const Duration(seconds: 3));
    await h.settle();
    await tester.tap(find.byTooltip('Back to request list'));
    await h.settle();
    await tester.tap(find.text('Simulations'));
    await h.settle();
    await tester.tap(find.byTooltip('Edit GET /v1/orders'));
    await h.settle();
    expect(
      find.text('GET api.example.com/v1/orders?page=2'),
      findsWidgets,
      reason: 'the "This request" preset still shows the query',
    );
    await tester.tap(find.text('This endpoint'));
    await h.settle();
    await tester.tap(find.text('This request'));
    await h.settle();
    await tester.tap(find.widgetWithText(FilledButton, 'Save'));
    await h.settle();
    expect(find.byType(SimulationEditorSheet), findsNothing);
    expect(DioLens.simulations.value.rules.single.match.query, 'page=2');
  });

  testWidgets('a 204 mock warns that its body is not sent', (tester) async {
    final h = await openEditor(tester);
    await scrollTo(tester, find.text('Mock response'));
    await tester.tap(find.text('Mock response'));
    await h.settle();
    await scrollTo(tester, find.text('204'));
    await tester.tap(find.text('204'));
    await h.settle();
    expect(
      find.text('A 204 response has no body, so this body is not sent'),
      findsOneWidget,
    );
  });

  testWidgets('the body editor opens full screen and keeps the text', (
    tester,
  ) async {
    final h = await openEditor(tester);
    await scrollTo(tester, find.text('Mock response'));
    await tester.tap(find.text('Mock response'));
    await h.settle();
    await scrollTo(tester, find.byTooltip('Expand editor'));
    await tester.tap(find.byTooltip('Expand editor'));
    await h.settle();
    expect(find.text('Response body · JSON'), findsOneWidget);
    await tester.enterText(
      find.widgetWithText(TextField, 'Paste or type JSON'),
      '{"full": true}',
    );
    await tester.tap(find.text('Done'));
    await h.settle();
    await tester.tap(find.text('Save'));
    await h.settle();
    expect(DioLens.simulations.value.rules.single.body, '{"full": true}');
  });

  test('a 204 on a real response drops the real body', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    addTearDown(() => DioLensRuntime.current = null);
    DioLens.init(
      navigatorKey: GlobalKey(),
      storage: MemoryStorage(),
      uiMode: DioLensMode.enabled,
      consoleMode: DioLensMode.disabled,
      settings: _quiet,
      simulations: [
        DioLensSimulationRule(
          id: 'nc',
          name: 'No content',
          match: DioLensSimulationMatch.host('api.example.com'),
          behavior: DioLensSimulationBehavior.realResponse,
          statusCode: 204,
        ),
      ],
    );
    final dio = Dio(BaseOptions(baseUrl: 'https://api.example.com'))
      ..httpClientAdapter = FakeAdapter();
    dio.interceptors.add(DioLensInterceptor(dio: dio));
    await DioLensRuntime.current!.simulations.ready;
    final res = await dio.get<String>(
      '/x',
      options: Options(responseType: ResponseType.plain),
    );
    expect(res.statusCode, 204);
    expect(res.data, isEmpty);
    expect(res.headers.value(Headers.contentTypeHeader), isNull);
  });
}
