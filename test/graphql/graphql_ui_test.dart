import 'dart:convert';

import 'package:dio_lens/dio_lens.dart';
import 'package:dio_lens/src/core/enums/request_state.dart';
import 'package:dio_lens/src/features/graphql/domain/entities/graphql_info_entity.dart';
import 'package:dio_lens/src/features/graphql/domain/utils/graphql_document.dart';
import 'package:dio_lens/src/features/request_detail/domain/entities/request_detail_entity.dart';
import 'package:dio_lens/src/features/request_detail/presentation/widgets/overview_tab.dart';
import 'package:dio_lens/src/features/request_detail/presentation/widgets/request_tab.dart';
import 'package:dio_lens/src/features/request_detail/presentation/widgets/response_tab.dart';
import 'package:dio_lens/src/features/request_home/data/mappers/request_list_item_mapper.dart';
import 'package:dio_lens/src/features/request_home/domain/entities/request_filter_params.dart';

import 'package:dio_lens/src/features/request_home/presentation/widgets/request_kind_bar.dart';
import 'package:dio_lens/src/features/request_home/presentation/widgets/request_list_tile.dart';
import 'package:dio_lens/src/theme/dio_lens_theme_scope.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

const _doc =
    r'mutation AddTags($id: ID!, $tags: [String!]!) { addTags(id: $id, tags: $tags) { id tags } }';

RequestDetailEntity gqlRequest({
  Object? responseBody,
  int status = 200,
  String type = 'mutation',
  String? name = 'AddTags',
  int retries = 0,
  RequestState state = RequestState.completed,
}) => RequestDetailEntity(
  id: 'g',
  method: 'POST',
  uri: Uri.parse('https://api.example.com/graphql'),
  startedAt: DateTime.now(),
  state: state,
  statusCode: state == RequestState.completed ? status : null,
  requestContentType: 'application/json',
  responseContentType: 'application/json',
  requestBody: {
    'query': _doc,
    'operationName': name,
    'variables': {
      'id': '5031',
      'tags': ['urgent'],
    },
  },
  responseBody: responseBody,
  graphql: GraphQLInfoEntity(
    type: type,
    name: name,
    source: GraphQLSource.dioGraphql,
    retries: retries,
  ),
);

final _partial = {
  'data': {
    'addTags': {'id': '5031', 'tags': <String>[]},
  },
  'errors': [
    {
      'message': 'Tag "urgent" already exists.',
      'path': ['addTags'],
      'locations': [
        {'line': 2, 'column': 3},
      ],
      'extensions': {'code': 'BAD_USER_INPUT'},
    },
    {
      'message': 'Second problem.',
      'extensions': {'code': 'X'},
    },
  ],
};

Future<void> pump(WidgetTester tester, Widget child) async {
  tester.view
    ..physicalSize = const Size(420, 1400)
    ..devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      home: DioLensThemeScope(child: Material(child: child)),
    ),
  );
}

void main() {
  group('document', () {
    test('one-line documents are re-indented', () {
      expect(
        GraphQLDocument.format(
          'query A(\$id: ID!) { user(id: \$id) { id name } }',
        ),
        'query A(\$id: ID!) {\n  user(id: \$id) {\n    id\n    name\n  }\n}',
      );
      const multi = 'query A {\n  a\n}';
      expect(GraphQLDocument.format(multi), multi);
    });

    test('highlight covers every character and finds kinds', () {
      final runs = GraphQLDocument.highlight(GraphQLDocument.format(_doc));
      expect(runs.map((r) => r.$1).join(), GraphQLDocument.format(_doc));
      String kindOf(String text) =>
          runs.firstWhere((r) => r.$1.contains(text)).$2.name;
      expect(kindOf('mutation'), 'keyword');
      expect(kindOf('AddTags'), 'name');
      expect(kindOf(r'$id'), 'variable');
    });
  });

  group('list row', () {
    testWidgets('shows the operation, the tag and host + path', (t) async {
      final item = gqlRequest(responseBody: _partial, retries: 1).toListItem();
      expect(item.graphqlErrorCount, 2);
      await pump(t, RequestListTile(item: item));
      expect(find.text('PARTIAL ×2'), findsOneWidget);
      expect(
        find.textContaining('AddTags', findRichText: true),
        findsOneWidget,
      );
      expect(find.text('api.example.com/graphql · retry #1'), findsOneWidget);
      expect(find.text('/graphql'), findsNothing);
    });

    testWidgets('not GraphQL and anonymous', (t) async {
      final item = gqlRequest(
        responseBody: '<html></html>',
        type: 'query',
        name: null,
      ).toListItem();
      await pump(t, RequestListTile(item: item));
      expect(find.text('NOT GQL'), findsOneWidget);
      expect(
        find.textContaining('anonymous', findRichText: true),
        findsOneWidget,
      );
    });
  });

  group('filters', () {
    final partial = gqlRequest(responseBody: _partial).toListItem();
    final ok = gqlRequest(
      responseBody: {'data': <String, dynamic>{}},
      type: 'query',
      name: 'GetUser',
    ).toListItem();
    final rest = RequestDetailEntity(
      id: 'r',
      method: 'GET',
      uri: Uri.parse('https://api.example.com/v1/users'),
      startedAt: DateTime.now(),
      state: RequestState.completed,
      statusCode: 200,
    ).toListItem();

    test('GQL errors chip', () {
      const f = RequestFilterParams(graphqlErrorsOnly: true);
      expect([partial, ok, rest].where(f.matches), [partial]);
      expect(f.isEmpty, isFalse);
    });

    test('All / HTTP / GQL', () {
      List<Object> shown(DioLensRequestKind kind) => [
        partial,
        ok,
        rest,
      ].where(RequestFilterParams(kind: kind).matches).toList();
      expect(shown(DioLensRequestKind.all), [partial, ok, rest]);
      expect(shown(DioLensRequestKind.http), [rest]);
      expect(shown(DioLensRequestKind.graphql), [partial, ok]);
      expect(
        const RequestFilterParams(kind: DioLensRequestKind.http).isEmpty,
        isFalse,
      );
    });

    testWidgets('kind bar picks a segment', (t) async {
      DioLensRequestKind? picked;
      await pump(
        t,
        RequestKindBar(
          selected: DioLensRequestKind.all,
          onSelected: (k) => picked = k,
        ),
      );
      expect(find.text('HTTP'), findsOneWidget);
      await t.tap(find.text('GQL'));
      expect(picked, DioLensRequestKind.graphql);
    });

    test('operation type', () {
      const f = RequestFilterParams(graphqlTypes: {'query'});
      expect([partial, ok, rest].where(f.matches), [ok]);
    });

    test('search matches graphql and the operation', () {
      bool search(String q, item) =>
          RequestFilterParams(search: q).matches(item);
      expect(search('graphql', ok), isTrue);
      expect(search('graphql', rest), isFalse);
      expect(search('mutation addtags', partial), isTrue);
      expect(search('getuser', ok), isTrue);
    });

    test('failure follows the setting; not GraphQL always fails', () {
      expect(partial.graphqlFailed(), isTrue);
      expect(partial.graphqlFailed(errorsAreFailures: false), isFalse);
      final invalid = gqlRequest(responseBody: 'oops').toListItem();
      expect(invalid.graphqlFailed(errorsAreFailures: false), isTrue);
    });
  });

  group('detail tabs', () {
    testWidgets('Request: document, variables, raw body open', (t) async {
      await pump(t, RequestTab(request: gqlRequest(responseBody: _partial)));
      // Document, variables and raw body are open boxes with a count.
      expect(find.text('Document'), findsOneWidget);
      expect(find.textContaining(RegExp(r'^\d+ lines$')), findsOneWidget);
      // Variables sit in an open box like the raw body, with a key count.
      expect(find.text('Variables'), findsOneWidget);
      expect(find.text('2 keys'), findsOneWidget);
      expect(find.textContaining('5031', findRichText: true), findsWidgets);
      expect(find.text('Raw body'), findsOneWidget);
      expect(find.text('BODY'), findsNothing);
      // The raw body starts open: its "operationName" key is on screen.
      expect(
        find.textContaining('operationName', findRichText: true),
        findsOneWidget,
      );
    });

    testWidgets('Request: redacted variables are masked on screen', (t) async {
      final r = gqlRequest(responseBody: _partial);
      final body = r.requestBody! as Map;
      final secret = r.copyWith(
        requestBody: {
          ...body,
          'variables': {
            'input': {'password': 'hunter2'},
          },
        },
      );
      await pump(t, RequestTab(request: secret));
      expect(find.textContaining('hunter2', findRichText: true), findsNothing);
      expect(
        find.textContaining('[REDACTED]', findRichText: true),
        findsWidgets,
      );

      await pump(
        t,
        RequestTab(
          request: secret,
          settings: const DioLensSettings(redactionTargets: {}),
        ),
      );
      expect(find.textContaining('hunter2', findRichText: true), findsWidgets);
    });

    testWidgets('Response: status, errors, data', (t) async {
      await pump(t, ResponseTab(request: gqlRequest(responseBody: _partial)));
      expect(find.text('Partial ×2'), findsOneWidget);
      expect(find.text('Partial: data with 2 errors'), findsOneWidget);
      expect(find.text('ERRORS · 2'), findsOneWidget);
      expect(find.text('BAD_USER_INPUT'), findsOneWidget);
      expect(find.text('PATH  addTags', findRichText: true), findsOneWidget);
      expect(find.text('AT  line:col 2:3', findRichText: true), findsOneWidget);
      expect(find.text('Data'), findsOneWidget);
      expect(find.text('1 key'), findsOneWidget);
      expect(find.text('Raw body'), findsOneWidget);
      // The raw body starts open: its "errors" key is on screen.
      expect(find.textContaining('"errors"', findRichText: true), findsWidgets);
    });

    testWidgets('Response: a body that is not GraphQL is shown', (t) async {
      await pump(
        t,
        ResponseTab(request: gqlRequest(responseBody: '<h1>Sign in</h1>')),
      );
      expect(find.text('Not GraphQL'), findsOneWidget);
      expect(find.text('BODY'), findsOneWidget);
      expect(find.text('<h1>Sign in</h1>'), findsOneWidget);
    });

    testWidgets('Overview: GraphQL box and status', (t) async {
      await pump(t, OverviewTab(request: gqlRequest(responseBody: _partial)));
      expect(find.text('GRAPHQL'), findsOneWidget);
      expect(find.text('mutation AddTags'), findsOneWidget);
      expect(find.text('BAD_USER_INPUT, X'), findsOneWidget);
      expect(find.text('200 · 2 GraphQL errors'), findsOneWidget);
    });
  });

  test('setting defaults on and round-trips', () {
    expect(const DioLensSettings().graphqlErrorsAreFailures, isTrue);
    final off = const DioLensSettings().copyWith(
      graphqlErrorsAreFailures: false,
    );
    final back = DioLensSettings.fromJson(
      jsonDecode(jsonEncode(off.toJson())) as Map<String, dynamic>,
    );
    expect(back.graphqlErrorsAreFailures, isFalse);
  });
}
