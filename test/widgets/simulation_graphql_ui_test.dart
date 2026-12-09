import 'package:dio/dio.dart';
import 'package:dio_lens/dio_lens.dart';
import 'package:dio_lens/src/features/settings/presentation/widgets/settings_widgets.dart';
import 'package:dio_lens/src/features/simulation/presentation/pages/simulation_editor_sheet.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/widget_harness.dart';

const _quiet = DioLensSettings(showBubble: false, showNotification: false);
const _doc = r'mutation AddTag($tag: String!) { addTag(tag: $tag) }';

void main() {
  testWidgets('Simulate on a GraphQL request makes a GraphQL rule for the '
      'operation, and later calls get its errors', (tester) async {
    final h = await Harness.start(tester, settings: _quiet);
    await h.send(
      (dio) => dio.post(
        '/graphql',
        data: {
          'query': _doc,
          'variables': {'tag': 'x'},
        },
      ),
    );
    DioLens.open();
    await h.settle();
    await tester.tap(find.textContaining('AddTag', findRichText: true).first);
    await h.settle();
    await tester.tap(find.text('Simulate'));
    await h.settle();

    expect(find.byType(SimulationEditorSheet), findsOneWidget);
    expect(find.text('This operation'), findsOneWidget);
    expect(find.text('Any mutation'), findsOneWidget);
    expect(find.text('Any GraphQL request'), findsOneWidget);

    await tester.tap(find.text('Save'));
    await h.settle();

    final rule = DioLens.simulations.value.rules.single;
    expect(rule.kind, DioLensSimulationKind.graphql);
    expect(rule.match.operationType, 'mutation');
    expect(rule.match.operationName, 'AddTag');
    expect(rule.behavior, DioLensSimulationBehavior.mockResponse);
    expect(rule.graphqlErrors.single.code, 'INTERNAL_SERVER_ERROR');

    final calls = h.adapter.requests.length;
    late dynamic data;
    await h.send((dio) async {
      final res = await dio.post<dynamic>('/graphql', data: {'query': _doc});
      data = res.data;
      return res;
    });
    expect(h.adapter.requests.length, calls, reason: 'answered by the rule');
    expect(data, {
      'data': null,
      'errors': [
        {
          'message': 'Simulated error',
          'extensions': {'code': 'INTERNAL_SERVER_ERROR'},
        },
      ],
    });
  });

  testWidgets('switching a rule to HTTP drops the operation', (tester) async {
    final h = await Harness.start(tester, settings: _quiet);
    await h.send((dio) => dio.post('/graphql', data: {'query': _doc}));
    DioLens.open();
    await h.settle();
    await tester.tap(find.textContaining('AddTag', findRichText: true).first);
    await h.settle();
    await tester.tap(find.text('Simulate'));
    await h.settle();

    await tester.tap(find.text('HTTP'));
    await tester.pump();
    expect(find.text('This operation'), findsNothing);
    expect(find.text('This endpoint'), findsOneWidget);
    await tester.tap(find.text('Save'));
    await h.settle();
    final rule = DioLens.simulations.value.rules.single;
    expect(rule.kind, DioLensSimulationKind.http);
    expect(rule.match.isGraphQL, isFalse);
    expect(rule.graphqlErrors, isEmpty);
  });

  // ---- every editor flow -------------------------------------------------

  Finder editorScroll() => find
      .descendant(
        of: find.byType(SimulationEditorSheet),
        matching: find.byType(Scrollable),
      )
      .first;

  Future<void> scrollTo(WidgetTester tester, Finder f) =>
      tester.scrollUntilVisible(f, 200, scrollable: editorScroll());

  /// A text field by its text, hint or label.
  Finder field({String? text, String? hint, String? label}) =>
      find.byWidgetPredicate(
        (w) =>
            w is TextField &&
            (text == null || w.controller?.text == text) &&
            (hint == null || w.decoration?.hintText == hint) &&
            (label == null || w.decoration?.labelText == label),
      );

  Future<void> tapIn(WidgetTester tester, Harness h, Finder f) async {
    await scrollTo(tester, f);
    await tester.tap(f);
    await h.settle();
  }

  /// Opens Simulate on a captured `query Users` request.
  Future<Harness> openUsers(
    WidgetTester tester, {
    List<DioLensSimulationRule> simulations = const [],
    Object? data,
    String label = 'Users',
  }) async {
    final h = await Harness.start(
      tester,
      settings: _quiet,
      simulations: simulations,
      size: const Size(420, 3000),
    );
    await h.send(
      (dio) => dio.post(
        '/graphql',
        data:
            data ??
            {
              'query': r'query Users($first: Int) { users(first: $first) }',
              'variables': {'first': 2, 'after': 'c1'},
            },
      ),
    );
    DioLens.open();
    await h.settle();
    await tester.tap(find.textContaining(label, findRichText: true).first);
    await h.settle();
    await tester.tap(find.text('Simulate'));
    await h.settle();
    return h;
  }

  Future<DioLensSimulationRule> save(WidgetTester tester, Harness h) async {
    final before = {for (final r in DioLens.simulations.value.rules) r.id};
    await tester.tap(find.text('Save'));
    await h.settle();
    expect(find.byType(SimulationEditorSheet), findsNothing);
    return DioLens.simulations.value.rules.firstWhere(
      (r) => !before.contains(r.id),
    );
  }

  testWidgets('U1 the three presets set the match', (tester) async {
    final h = await openUsers(tester);
    expect(find.text('Any query'), findsOneWidget);

    await tapIn(tester, h, find.text('Any query'));
    expect(
      field(text: 'Users'),
      findsNothing,
      reason: 'the name field is cleared',
    );
    var rule = await save(tester, h);
    expect(rule.match.operationType, 'query');
    expect(rule.match.operationName, isNull);
    expect(rule.match.graphqlOnly, isTrue);
    expect(rule.name, 'query *');
  });

  testWidgets('U1b Any GraphQL request matches every operation', (
    tester,
  ) async {
    final h = await openUsers(tester);
    await tapIn(tester, h, find.text('Any GraphQL request'));
    final rule = await save(tester, h);
    expect(rule.match.operationType, isNull);
    expect(rule.match.operationName, isNull);
    expect(rule.match.graphqlOnly, isTrue);
    expect(rule.match.path, '/graphql');
  });

  testWidgets('U2 operation type and name by hand, and suggestions', (
    tester,
  ) async {
    final h = await openUsers(
      tester,
      simulations: [
        DioLensSimulationRule.graphql(
          id: 'old',
          match: const DioLensSimulationMatch(
            host: 'elsewhere.example.com',
            path: '/gql',
            graphqlOnly: true,
            operationName: 'Orders',
          ),
        ),
      ],
    );
    await tapIn(tester, h, find.text('mutation'));
    await tapIn(tester, h, find.text('Any'));
    final name = field(text: 'Users');
    await scrollTo(tester, name);
    await tester.enterText(name, 'GetUser ');
    await h.settle();
    expect(
      find.text('Matches GraphQL · api.example.com/graphql'),
      findsNothing,
    );
    // The other rule's name is offered.
    await tapIn(tester, h, find.widgetWithText(ActionChip, 'Orders'));
    await tapIn(tester, h, find.text('mutation'));
    final rule = await save(tester, h);
    expect(rule.match.operationType, 'mutation');
    expect(rule.match.operationName, 'Orders');
  });

  testWidgets('U2b clearing the name matches any operation', (tester) async {
    final h = await openUsers(tester);
    final name = field(text: 'Users');
    await scrollTo(tester, name);
    await tester.enterText(name, '  ');
    await h.settle();
    final rule = await save(tester, h);
    expect(rule.match.operationName, isNull);
    expect(rule.match.operationType, 'query');
  });

  testWidgets('U3 errors: add, edit, pick a code, path, remove', (
    tester,
  ) async {
    final h = await openUsers(tester);
    await tapIn(tester, h, find.text('Add error'));
    expect(find.text('Error 2'), findsOneWidget);
    final messages = field(label: 'Message');
    await scrollTo(tester, messages.last);
    await tester.enterText(messages.last, 'No access');
    await h.settle();
    final codes = field(label: 'Code');
    await tester.enterText(codes.last, 'FORBIDDEN');
    await h.settle();
    final paths = field(label: 'Path');
    await scrollTo(tester, paths.last);
    await tester.enterText(paths.last, 'users.1');
    await h.settle();
    expect(
      find.textContaining('"FORBIDDEN"'),
      findsOneWidget,
      reason: 'preview',
    );

    // The first error: remove it.
    await tapIn(tester, h, find.byTooltip('Remove error').first);
    expect(find.text('Error 2'), findsNothing);
    final rule = await save(tester, h);
    expect(rule.graphqlErrors, [
      const DioLensGraphQLError(
        message: 'No access',
        code: 'FORBIDDEN',
        path: 'users.1',
      ),
    ]);
  });

  testWidgets('U3b a code chip sets the code', (tester) async {
    final h = await openUsers(tester);
    await tapIn(tester, h, find.text('UNAUTHENTICATED').first);
    final rule = await save(tester, h);
    expect(rule.graphqlErrors.single.code, 'UNAUTHENTICATED');
  });

  testWidgets('U4 data only: remove every error, type the data', (
    tester,
  ) async {
    final h = await openUsers(tester);
    await tapIn(tester, h, find.byTooltip('Remove error'));
    expect(
      find.text('No errors: the response carries only data'),
      findsOneWidget,
    );
    expect(find.text('Partial data'), findsNothing);
    expect(
      find.textContaining('With errors the data is sent as null'),
      findsNothing,
    );
    expect(find.text('Body type'), findsNothing, reason: 'JSON only');
    final data = find.descendant(
      of: find.byKey(const ValueKey('graphql-data')),
      matching: find.byType(TextField),
    );
    await scrollTo(tester, data);
    await tester.enterText(data, '{"users": [1, 2]}');
    await h.settle();
    final rule = await save(tester, h);
    expect(rule.graphqlErrors, isEmpty);
    expect(rule.body, '{"users": [1, 2]}');
    expect(rule.graphqlResponseBody(), contains('"users"'));

    // And the answer.
    late Response<dynamic> res;
    await h.send((dio) async {
      return res = await dio.post<dynamic>(
        '/graphql',
        data: {'query': 'query Users { users }'},
      );
    });
    expect(res.data, {
      'data': {
        'users': [1, 2],
      },
    });
  });

  testWidgets('U5 partial data sends data and errors', (tester) async {
    final h = await openUsers(tester);
    final data = find.descendant(
      of: find.byKey(const ValueKey('graphql-data')),
      matching: find.byType(TextField),
    );
    await scrollTo(tester, data);
    await tester.enterText(data, '{"users": []}');
    await h.settle();
    expect(
      find.textContaining('With errors the data is sent as null'),
      findsOneWidget,
    );
    await tapIn(
      tester,
      h,
      find.descendant(
        of: find.widgetWithText(SettingsRow, 'Partial data'),
        matching: find.byType(DioLensSwitch),
      ),
    );
    expect(
      find.textContaining('With errors the data is sent as null'),
      findsNothing,
    );
    final rule = await save(tester, h);
    expect(rule.graphqlPartial, isTrue);

    late Response<dynamic> res;
    await h.send((dio) async {
      return res = await dio.post<dynamic>(
        '/graphql',
        data: {'query': 'query Users { users }'},
      );
    });
    expect(res.data['data'], {'users': <dynamic>[]});
    expect(res.data['errors'], hasLength(1));
  });

  testWidgets('U6 another status for the GraphQL answer', (tester) async {
    final h = await openUsers(tester);
    await tapIn(tester, h, find.text('401'));
    final rule = await save(tester, h);
    expect(rule.statusCode, 401);
    expect(rule.buildsGraphQLResponse, isTrue);
  });

  testWidgets('U7 Real response: variables and Send as', (tester) async {
    final h = await openUsers(tester);
    expect(find.text('GraphQL variables'), findsNothing, reason: 'mocked');
    await tapIn(tester, h, find.text('Real response'));
    expect(find.text('GraphQL variables'), findsOneWidget);
    expect(find.text('Errors'), findsNothing);

    // The original variables are listed.
    await tapIn(tester, h, find.text('Original variables'));
    expect(find.text('"c1"'), findsOneWidget);
    await tapIn(tester, h, find.bySemanticsLabel('Remove after'));

    await tapIn(tester, h, find.text('Add variable'));
    final names = field(hint: 'Name');
    await tester.enterText(names.last, 'first');
    final values = field(hint: 'Value');
    // iOS must not turn "u2" into “u2”.
    for (final f in [names.last, values.last]) {
      final w = tester.widget<TextField>(f);
      expect(w.smartQuotesType, SmartQuotesType.disabled);
      expect(w.smartDashesType, SmartDashesType.disabled);
      expect(w.autocorrect, isFalse);
    }
    await tester.enterText(values.last, '10');
    await h.settle();

    // Send as GET: the URL by default; then the body.
    await tapIn(tester, h, find.text('Keep the app’s method'));
    await tester.tap(find.text('GET').last);
    await h.settle();
    expect(find.text('Default (URL)'), findsOneWidget);
    expect(find.textContaining('Apollo-Require-Preflight'), findsOneWidget);
    await tapIn(tester, h, find.text('In the body'));
    expect(find.textContaining('Sent as a JSON body'), findsOneWidget);

    final rule = await save(tester, h);
    expect(rule.behavior, DioLensSimulationBehavior.realResponse);
    expect(rule.request.variables.map((e) => (e.name, e.op, e.value)), [
      ('after', DioLensHeaderOp.remove, ''),
      ('first', DioLensHeaderOp.set, '10'),
    ]);
    expect(
      rule.request.sendAs,
      const DioLensGraphQLSendAs(
        method: 'GET',
        transport: DioLensGraphQLTransport.body,
      ),
    );

    // The next call goes out as a GET with a JSON body and the new variables.
    await h.send(
      (dio) => dio.post(
        '/graphql',
        data: {
          'query': 'query Users { users }',
          'variables': {'first': 2, 'after': 'c1'},
        },
      ),
    );
    final sent = h.adapter.requests.last;
    expect(sent.method, 'GET');
    expect(h.adapter.bodies.last, contains('"first":10'));
    expect(h.adapter.bodies.last, isNot(contains('after')));
  });

  testWidgets(
    'U7b Keep removes Send as; a rule that changes nothing is not saved',
    (tester) async {
      final h = await openUsers(tester);
      await tapIn(tester, h, find.text('Real response'));
      await tapIn(tester, h, find.text('Keep the app’s method'));
      await tester.tap(find.text('PUT').last);
      await h.settle();
      expect(find.text('Default (Body)'), findsOneWidget);
      await tapIn(tester, h, find.text('PUT').first);
      await tester.tap(find.text('Keep the app’s method').last);
      await h.settle();
      // Nothing changes any more: Save explains instead of saving.
      await tester.tap(find.text('Save'));
      await h.settle();
      expect(find.byType(SimulationEditorSheet), findsOneWidget);
      expect(
        find.text('Change the request, the status, a header or add a delay'),
        findsWidgets,
      );
      expect(DioLens.simulations.value.rules, isEmpty);
    },
  );

  testWidgets('U8 an upload cannot be sent in the URL', (tester) async {
    final h = await openUsers(
      tester,
      label: 'Upload',
      data: FormData.fromMap({
        'operations':
            r'{"query":"mutation Upload($f: Upload!) { up(f: $f) }",'
            r'"variables":{"f":null}}',
        'map': '{"0":["variables.f"]}',
        '0': MultipartFile.fromString('hi', filename: 'a.txt'),
      }),
    );
    await tapIn(tester, h, find.text('Real response'));
    await tapIn(tester, h, find.text('Keep the app’s method'));
    await tester.tap(find.text('GET').last);
    await h.settle();
    expect(find.text('In the URL'), findsNothing);
    expect(find.text('Default (Body)'), findsOneWidget);
    expect(find.textContaining('Files are sent in the body'), findsOneWidget);
  });

  testWidgets('U9 an HTTP request can get a GraphQL rule', (tester) async {
    final h = await Harness.start(tester, settings: _quiet);
    await h.send((dio) => dio.get('/v1/orders'));
    DioLens.open();
    await h.settle();
    await tester.tap(find.textContaining('/v1/orders', findRichText: true));
    await h.settle();
    await tester.tap(find.text('Simulate'));
    await h.settle();
    expect(find.text('This endpoint'), findsOneWidget);
    await tester.tap(find.text('GraphQL'));
    await h.settle();
    expect(find.text('This endpoint'), findsNothing);
    expect(find.text('This operation'), findsNothing, reason: 'no operation');
    await tapIn(tester, h, find.text('mutation'));
    final rule = await save(tester, h);
    expect(rule.kind, DioLensSimulationKind.graphql);
    expect(rule.match.graphqlOnly, isTrue);
    expect(rule.match.operationType, 'mutation');
  });

  testWidgets('U10 HTTP, then GraphQL again, restores the operation', (
    tester,
  ) async {
    final h = await openUsers(tester);
    await tester.tap(find.text('HTTP'));
    await h.settle();
    await tester.tap(find.text('GraphQL'));
    await h.settle();
    final rule = await save(tester, h);
    expect(rule.match.operationName, 'Users');
    expect(rule.match.operationType, 'query');
  });

  testWidgets('U11 a client name keeps the operation', (tester) async {
    final h = await openUsers(tester);
    await tapIn(tester, h, find.text('Advanced'));
    final client = field(hint: 'Any client');
    await scrollTo(tester, client);
    await tester.enterText(client, 'main');
    await h.settle();
    final rule = await save(tester, h);
    expect(rule.match.client, 'main');
    expect(rule.match.operationName, 'Users');
    expect(rule.match.graphqlOnly, isTrue);
  });

  testWidgets('U12 editing a saved GraphQL rule shows its settings, and '
      'the list shows its outcome', (tester) async {
    final h = await Harness.start(
      tester,
      settings: _quiet,
      simulations: [
        DioLensSimulationRule.graphql(
          id: 'r',
          match: const DioLensSimulationMatch(
            host: 'api.example.com',
            path: '/graphql',
            graphqlOnly: true,
            operationType: 'mutation',
            operationName: 'AddTag',
          ),
          errors: const [DioLensGraphQLError(message: 'x', code: 'BAD')],
        ),
      ],
    );
    DioLens.open();
    await h.settle();
    await tester.tap(find.text('Simulations'));
    await h.settle();
    expect(find.text('GQL ERROR'), findsOneWidget);
    await tester.tap(find.textContaining('AddTag', findRichText: true).first);
    await h.settle();
    expect(find.byType(SimulationEditorSheet), findsOneWidget);
    expect(find.text('BAD'), findsWidgets);
    expect(field(text: 'AddTag'), findsOneWidget);
    await tapIn(tester, h, find.text('Partial data'));
    expect(find.text('Preview'), findsOneWidget);
  });
}
