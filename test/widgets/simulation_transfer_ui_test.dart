import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:dio_lens/dio_lens.dart';
import 'package:dio_lens/src/features/simulation/data/simulation_transfer.dart';
import 'package:dio_lens/src/features/simulation/presentation/pages/simulation_editor_sheet.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/widget_harness.dart';

const _quiet = DioLensSettings(showBubble: false, showNotification: false);
const _host = 'api.example.com';

DioLensSimulationRule _upload() => DioLensSimulationRule.mockResponse(
  id: 'up',
  name: 'Upload echo',
  match: DioLensSimulationMatch.endpoint('POST', _host, '/v1/upload'),
  bodyType: DioLensSimulatedBodyType.multipart,
  formFields: const [
    DioLensFormField(key: 'photos[]', type: DioLensFormFieldType.file),
  ],
);

void main() {
  Future<Harness> openSimulations(
    WidgetTester tester, {
    List<DioLensSimulationRule> rules = const [],
    DioLensFilePicker? onPickFile,
    int maxFileBytes = 5 * 1024 * 1024,
  }) async {
    final h = await Harness.start(
      tester,
      settings: _quiet,
      simulations: rules,
      onPickFile: onPickFile,
      maxSimulationFileBytes: maxFileBytes,
    );
    await h.send((dio) => dio.get('/v1/orders'));
    DioLens.open();
    await h.settle();
    await tester.tap(find.text('Simulations'));
    await h.settle();
    return h;
  }

  Future<void> scrollTo(WidgetTester tester, Finder target) async {
    await tester.scrollUntilVisible(
      target,
      200,
      scrollable: find
          .descendant(
            of: find.byType(SimulationEditorSheet),
            matching: find.byType(Scrollable),
          )
          .first,
    );
  }

  testWidgets('file fields use the app picker; too-large files are refused', (
    tester,
  ) async {
    final h = await openSimulations(
      tester,
      rules: [_upload()],
      maxFileBytes: 100,
      onPickFile: (request) {
        expect(request.allowMultiple, isTrue);
        expect(request.fieldKey, 'photos[]');
        return [
          DioLensPickedFile(name: 'a.png', bytes: Uint8List(10)),
          DioLensPickedFile(name: 'big.mp4', bytes: Uint8List(500)),
        ];
      },
    );
    await tester.tap(find.text('Upload echo'));
    await h.settle();
    await scrollTo(tester, find.text('Choose files'));
    await tester.tap(find.text('Choose files'));
    await h.settle();
    expect(find.text('a.png'), findsOneWidget);
    expect(find.textContaining('1 too large: big.mp4'), findsOneWidget);
    await tester.tap(find.text('Save'));
    await h.settle();
    final rule = DioLens.simulations.value.rules.single;
    expect(rule.formFields.single.files.single.fileName, 'a.png');
    expect(rule.formFields.single.files.single.contentType, 'image/png');
  });

  testWidgets('without onPickFile, picking is disabled with a note', (
    tester,
  ) async {
    final h = await openSimulations(tester, rules: [_upload()]);
    await tester.tap(find.text('Upload echo'));
    await h.settle();
    await scrollTo(tester, find.text('Choose files'));
    final button = tester.widget<TextButton>(
      find.ancestor(
        of: find.text('Choose files'),
        matching: find.byWidgetPredicate((w) => w is TextButton),
      ),
    );
    expect(button.onPressed, isNull);
    expect(
      find.textContaining("doesn't provide a file picker"),
      findsOneWidget,
    );
  });

  testWidgets('export copies the JSON; import previews then adds rules off', (
    tester,
  ) async {
    String? clipboard;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'Clipboard.setData') {
          clipboard = (call.arguments as Map)['text'] as String;
        }
        if (call.method == 'Clipboard.getData') return {'text': clipboard};
        return null;
      },
    );
    final h = await openSimulations(tester, rules: [_upload()]);

    await tester.tap(find.byTooltip('More options').first);
    await h.settle();
    await tester.tap(find.text('Export…'));
    await h.settle();
    expect(find.text('Export simulations'), findsOneWidget);
    await tester.tap(find.text('Copy JSON'));
    await h.settle();
    final doc = jsonDecode(clipboard!) as Map<String, dynamic>;
    expect(doc['kind'], 'dio_lens.simulations');

    // A second rule from someone else, imported through paste.
    clipboard = SimulationTransfer.encode([
      DioLensSimulationRule.httpError(
        id: 'theirs',
        name: 'Their outage',
        match: DioLensSimulationMatch.endpoint(
          'GET',
          'api.staging.example.com',
          '/v1/feed',
        ),
        statusCode: 503,
      ),
      _upload(),
    ], exportedAt: DateTime(2026));
    await tester.tap(find.byTooltip('More options').first);
    await h.settle();
    await tester.tap(find.text('Import…'));
    await h.settle();
    await tester.tap(find.text('Paste from clipboard'));
    await h.settle();
    await tester.tap(find.text('Preview'));
    await h.settle();
    expect(find.text('Step 2 of 2 · Preview'), findsOneWidget);
    expect(find.text('New'), findsOneWidget);
    expect(find.text('Same as existing'), findsOneWidget);
    expect(find.text('Import 1 rule'), findsOneWidget);
    await tester.tap(find.text('Import 1 rule'));
    await h.settle();
    final rules = DioLens.simulations.value.rules;
    expect(rules.map((r) => r.id), ['theirs', 'up']);
    expect(rules.first.enabled, isFalse);
  });

  testWidgets('a broken paste shows why', (tester) async {
    final h = await openSimulations(tester);
    await tester.tap(find.byTooltip('More options').first);
    await h.settle();
    await tester.tap(find.text('Import…'));
    await h.settle();
    await tester.enterText(find.byType(TextField).last, '{"orders": [1]}');
    await tester.pump();
    await tester.tap(find.text('Preview'));
    await h.settle();
    expect(find.text('Not a Dio Lens simulations file'), findsOneWidget);
  });

  testWidgets('a rewritten request shows Sent as and the sent view', (
    tester,
  ) async {
    final h = await Harness.start(
      tester,
      settings: _quiet,
      simulations: [
        DioLensSimulationRule.rewrite(
          id: 'stg',
          name: 'Use staging',
          match: DioLensSimulationMatch.host(_host),
          request: const DioLensRequestRewrite(
            redirectHost: 'staging.example.com',
            headers: [DioLensHeaderEdit(name: 'X-Debug', value: '1')],
          ),
        ),
      ],
    );
    await h.send((dio) => dio.get('/v1/config'));
    expect(
      h.adapter.requests.last.uri.toString(),
      'https://staging.example.com/v1/config',
    );
    DioLens.open();
    await h.settle();
    await tester.tap(find.textContaining('/v1/config', findRichText: true));
    await h.settle();
    expect(find.text('SENT AS'), findsOneWidget);
    expect(find.text('→ staging.example.com'), findsOneWidget);
    await tester.tap(find.text('Show sent request'));
    await h.settle();
    expect(find.text('What actually went out'), findsOneWidget);
    expect(
      find.text('GET https://staging.example.com/v1/config'),
      findsOneWidget,
    );
    expect(find.text('X-DEBUG'), findsOneWidget);
    await tester.tap(find.text('Original'));
    await h.settle();
    expect(find.text('X-DEBUG'), findsNothing);
  });

  testWidgets('the editor rewrites the request and previews the URL', (
    tester,
  ) async {
    final h = await Harness.start(tester, settings: _quiet);
    await h.send((dio) => dio.get('/v1/orders', queryParameters: {'p': 1}));
    DioLens.open();
    await h.settle();
    await tester.tap(find.textContaining('/v1/orders', findRichText: true));
    await h.settle();
    await tester.tap(find.text('Simulate'));
    await h.settle();
    await scrollTo(tester, find.text('Real response'));
    await tester.tap(find.text('Real response'));
    await h.settle();
    await scrollTo(tester, find.text('Change the request'));
    await tester.tap(find.text('Change the request'));
    await h.settle();
    await tester.tap(find.text('Redirect to'));
    await h.settle();
    expect(tester.takeException(), isNull, reason: 'redirect row layout');
    await tester.tap(find.text('10.0.2.2:8080'));
    await h.settle();
    expect(find.text('http://10.0.2.2:8080/v1/orders?p=1'), findsOneWidget);
    await tester.tap(find.text('Save'));
    await h.settle();
    final rule = DioLens.simulations.value.rules.single;
    expect(rule.request.redirectHost, '10.0.2.2');
    expect(rule.request.redirectPort, 8080);

    await h.send((dio) => dio.get('/v1/orders', queryParameters: {'p': 1}));
    expect(
      h.adapter.requests.last.uri.toString(),
      'http://10.0.2.2:8080/v1/orders?p=1',
    );
    expect(h.adapter.requests.last.method, 'GET');
    expect(h.dio.options.baseUrl, 'https://$_host');
    expect(h.adapter.requests.last, isA<RequestOptions>());
  });
}
