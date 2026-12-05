import 'package:dio/dio.dart';
import 'package:dio_lens/dio_lens.dart';
import 'package:dio_lens/src/features/simulation/presentation/pages/simulation_editor_sheet.dart';
import 'package:dio_lens/src/features/simulation/presentation/widgets/simulation_body_editor.dart';
import 'package:dio_lens/src/features/simulation/presentation/widgets/simulation_editor_fields.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/fake_adapter.dart';
import '../helpers/widget_harness.dart';

const _quiet = DioLensSettings(showBubble: false, showNotification: false);
const _host = 'api.example.com';

void main() {
  group('pure helpers', () {
    test('JSON errors carry line and column', () {
      expect(jsonErrorOf('{"a": 1}'), isNull);
      expect(jsonErrorOf('  '), isNull);
      final end = jsonErrorOf('{\n  "a": ');
      expect(end!.line, 2);
      expect(end.message, startsWith('Unexpected end of input at line 2'));
      final token = jsonErrorOf('{\n  "a": 1,\n  x\n}');
      expect(token!.line, 3);
      expect(token.message, startsWith('Unexpected token at line 3'));
    });

    test('suggestions: status first, then the configured names', () {
      final s = suggestedHeaders(503, common: ['x-custom', 'cache-control']);
      expect(s.map((e) => e.$1), ['Retry-After', 'x-custom', 'Cache-Control']);
      expect(s[2].$2, 'no-store', reason: 'known headers keep a sample');
      expect(s[1].$2, '', reason: 'custom headers have no value');
    });

    test('a client-only rule matches only that client', () {
      final m = DioLensSimulationMatch(host: _host, client: 'analytics');
      final uri = Uri.parse('https://$_host/x');
      expect(m.matches('GET', uri, client: 'analytics'), isTrue);
      expect(m.matches('GET', uri, client: 'main'), isFalse);
      expect(m.matches('GET', uri), isFalse);
      expect(
        const DioLensSimulationMatch(host: _host).matches('GET', uri),
        isTrue,
      );
      expect(m.label, '* $_host/* · analytics');
      expect(
        m.overlaps(const DioLensSimulationMatch(host: _host, client: 'main')),
        isFalse,
      );
      expect(
        DioLensSimulationMatch.fromJson(m.toJson()),
        m,
        reason: 'round trip',
      );
    });
  });

  Future<Harness> openEditor(
    WidgetTester tester, {
    DioLensSettings settings = _quiet,
  }) async {
    final h = await Harness.start(
      tester,
      settings: settings,
      adapter: FakeAdapter(
        (o) async => ResponseBody.fromString(
          '{"ok":true}',
          200,
          headers: {
            Headers.contentTypeHeader: ['application/json'],
            'cache-control': ['max-age=60'],
            'set-cookie': ['session=abc'],
          },
        ),
      ),
    );
    await h.send((dio) => dio.get('/v1/orders'));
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

  testWidgets('response headers open inline, with the original ones, '
      'configured suggestions and warnings', (tester) async {
    final h = await openEditor(
      tester,
      settings: _quiet.copyWith(suggestedResponseHeaders: ['X-Trace-Me']),
    );
    await scrollTo(tester, find.text('Real response'));
    await tester.tap(find.text('Real response'));
    await h.settle();
    await scrollTo(tester, find.text('Response headers'));
    await tester.tap(find.text('Response headers'));
    await h.settle();
    // Inline: the rule editor is still there.
    expect(find.text('Save'), findsOneWidget);
    expect(find.text('X-Trace-Me'), findsOneWidget);
    expect(find.text('Set-Cookie'), findsNothing, reason: 'not configured');

    await scrollTo(tester, find.text('Original headers'));
    await tester.tap(find.text('Original headers'));
    await h.settle();
    expect(find.text('[REDACTED]'), findsOneWidget, reason: 'set-cookie');
    await scrollTo(tester, find.bySemanticsLabel('Remove cache-control'));
    await tester.tap(find.bySemanticsLabel('Remove cache-control'));
    await h.settle();
    expect(find.text('Changed'), findsOneWidget);

    // A Location without a 3xx status warns.
    await scrollTo(tester, find.text('Add header'));
    await tester.tap(find.text('Add header'));
    await h.settle();
    final names = find.widgetWithText(TextField, 'Name');
    await tester.enterText(names.last, 'Location');
    await h.settle();
    expect(find.textContaining('Location without a 3xx'), findsOneWidget);

    await tester.tap(find.text('Save'));
    await h.settle();
    final rule = DioLens.simulations.value.rules.single;
    expect(rule.responseHeaders.first.op, DioLensHeaderOp.remove);
    expect(rule.responseHeaders.first.name, 'cache-control');
  });

  testWidgets('a Content-Type that disagrees with a mock body warns', (
    tester,
  ) async {
    final h = await openEditor(tester);
    await scrollTo(tester, find.text('Mock response'));
    await tester.tap(find.text('Mock response'));
    await h.settle();
    await scrollTo(tester, find.text('Response headers'));
    await tester.tap(find.text('Response headers'));
    await h.settle();
    await scrollTo(tester, find.text('Content-Type'));
    await tester.tap(find.text('Content-Type'));
    await h.settle();
    final values = find.widgetWithText(TextField, 'application/json');
    await tester.enterText(values.first, 'text/html');
    await h.settle();
    expect(
      find.textContaining('Content-Type says HTML but the body is JSON'),
      findsOneWidget,
    );
  });

  testWidgets('the JSON editor numbers lines and marks the error line', (
    tester,
  ) async {
    final h = await openEditor(tester);
    await scrollTo(tester, find.text('Mock response'));
    await tester.tap(find.text('Mock response'));
    await h.settle();
    final body = find.widgetWithText(TextField, 'Paste or type JSON');
    await scrollTo(tester, body);
    await tester.enterText(body, '{\n  "a": 1,\n  oops\n}');
    await h.settle();
    expect(find.text('4'), findsWidgets);
    expect(find.textContaining('Unexpected token at line 3'), findsOneWidget);
    await scrollTo(tester, find.text('Validate'));
    await tester.tap(find.text('Validate'));
    await tester.pump();
    expect(find.textContaining('at line 3'), findsWidgets);
  });

  testWidgets('a client without its Dio gets a note in Simulations', (
    tester,
  ) async {
    final h = await Harness.start(tester, settings: _quiet);
    final bare = Dio(BaseOptions(baseUrl: 'https://$_host'))
      ..httpClientAdapter = FakeAdapter();
    bare.interceptors.add(DioLensInterceptor(name: 'analytics'));
    await tester.runAsync(() => bare.get<dynamic>('/ping'));
    await h.settle();
    await DioLens.addSimulation(
      DioLensSimulationRule.httpError(
        id: 'r',
        match: DioLensSimulationMatch.host(_host),
      ),
    );
    DioLens.open();
    await h.settle();
    await tester.tap(find.text('Simulations'));
    await h.settle();
    expect(find.textContaining('Client “analytics” can'), findsOneWidget);
  });
}
