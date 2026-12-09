import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:dio_lens/dio_lens.dart';
import 'package:dio_lens/src/core/runtime/dio_lens_runtime.dart';
import 'package:dio_lens/src/features/simulation/data/simulation_transfer.dart';
import 'package:dio_lens/src/features/simulation/domain/utils/simulation_labels.dart';
import 'package:dio_lens/src/features/simulation/presentation/widgets/simulation_widgets.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/fake_adapter.dart';
import '../helpers/memory_storage.dart';

const _quiet = DioLensSettings(showBubble: false, showNotification: false);
const _host = 'api.example.com';

const _usersDoc = r'query Users($first: Int) { users(first: $first) { id } }';
const _addDoc = r'mutation AddTag($tag: String!) { addTag(tag: $tag) }';

DioLensSimulationMatch _gql({String? type, String? name}) =>
    DioLensSimulationMatch(
      host: _host,
      path: '/graphql',
      graphqlOnly: true,
      operationType: type,
      operationName: name,
    );

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  tearDown(() => DioLensRuntime.current = null);

  group('match', () {
    final uri = Uri.parse('https://$_host/graphql');

    test('only GraphQL requests, by type and name', () {
      final m = _gql(type: 'query', name: 'Users');
      expect(m.isGraphQL, isTrue);
      expect(
        m.matches('POST', uri, operation: (type: 'query', name: 'Users')),
        isTrue,
      );
      expect(m.matches('POST', uri), isFalse, reason: 'not GraphQL');
      expect(
        m.matches('POST', uri, operation: (type: 'mutation', name: 'Users')),
        isFalse,
      );
      expect(
        m.matches('POST', uri, operation: (type: 'query', name: 'Me')),
        isFalse,
      );
      expect(
        _gql().matches('GET', uri, operation: (type: 'query', name: null)),
        isTrue,
        reason: 'GraphQL only, any operation',
      );
    });

    test('specificity: name, then type, then GraphQL only, then query', () {
      final name = _gql(name: 'Users').specificity;
      final type = _gql(type: 'query').specificity;
      final only = _gql().specificity;
      final query = const DioLensSimulationMatch(
        host: _host,
        path: '/graphql',
        query: 'a=1',
      ).specificity;
      expect(name, greaterThan(type));
      expect(type, greaterThan(only));
      expect(only, greaterThan(query));
    });

    test('overlaps unless the operations differ', () {
      expect(_gql(name: 'Users').overlaps(_gql(name: 'Me')), isFalse);
      expect(_gql(type: 'query').overlaps(_gql(type: 'mutation')), isFalse);
      expect(_gql(name: 'Users').overlaps(_gql(type: 'query')), isTrue);
      expect(
        _gql(
          name: 'Users',
        ).overlaps(const DioLensSimulationMatch(host: _host, path: '/graphql')),
        isTrue,
        reason: 'an HTTP rule on the path takes GraphQL requests too',
      );
    });

    test('label leads with the operation', () {
      expect(
        _gql(type: 'query', name: 'Users').label,
        'query Users · api.example.com/graphql',
      );
      expect(_gql().operationLabel, 'GraphQL');
      expect(_gql(name: 'Users').operationLabel, '* Users');
    });
  });

  group('rule', () {
    test('a GraphQL answer: data, errors, or both when partial', () {
      const error = DioLensGraphQLError(
        message: 'Not found',
        code: 'NOT_FOUND',
        path: 'users.1.id',
      );
      final data = DioLensSimulationRule.graphql(
        id: 'a',
        match: _gql(),
        data: '{"users":[]}',
      );
      expect(jsonDecode(data.graphqlResponseBody()), {
        'data': {'users': []},
      });

      final failed = data.copyWith(graphqlErrors: [error]);
      expect(jsonDecode(failed.graphqlResponseBody(errorCodeKey: 'kind')), {
        'data': null,
        'errors': [
          {
            'message': 'Not found',
            'path': ['users', 1, 'id'],
            'extensions': {'kind': 'NOT_FOUND'},
          },
        ],
      });

      final partial = failed.copyWith(graphqlPartial: true);
      expect((jsonDecode(partial.graphqlResponseBody()) as Map)['data'], {
        'users': [],
      });
    });

    test('JSON round trip, and 4.0.0 rules load as HTTP', () {
      final rule =
          DioLensSimulationRule.graphql(
            id: 'a',
            match: _gql(type: 'mutation', name: 'AddTag'),
            errors: const [DioLensGraphQLError(message: 'No', code: 'X')],
            partial: true,
          ).copyWith(
            request: const DioLensRequestRewrite(
              variables: [DioLensHeaderEdit(name: 'tag', value: '"x"')],
              sendAs: DioLensGraphQLSendAs(method: 'GET'),
            ),
          );
      expect(DioLensSimulationRule.fromJson(rule.toJson()), rule);

      final old = DioLensSimulationRule.fromJson({
        'id': 'old',
        'name': 'Old',
        'match': {'method': 'GET', 'host': _host, 'path': '/v1'},
        'behavior': 'httpError',
      });
      expect(old.kind, DioLensSimulationKind.http);
      expect(old.match.isGraphQL, isFalse);
      expect(old.toJson().containsKey('kind'), isFalse);
    });

    test('an HTTP rule drops GraphQL parts when trimmed', () {
      final rule = DioLensSimulationRule.graphql(
        id: 'a',
        match: _gql(name: 'Users'),
        errors: const [DioLensGraphQLError(message: 'No')],
      ).copyWith(kind: DioLensSimulationKind.http).trimmed;
      expect(rule.match.isGraphQL, isFalse);
      expect(rule.graphqlErrors, isEmpty);
    });

    test('chips name the GraphQL outcome and changes', () {
      final rule = DioLensSimulationRule.graphql(
        id: 'a',
        match: _gql(),
        errors: const [
          DioLensGraphQLError(message: 'a'),
          DioLensGraphQLError(message: 'b'),
        ],
      );
      expect(simulationChips(rule), ['GQL ERROR ×2']);
      expect(simulationChips(rule.copyWith(graphqlPartial: true)), [
        'PARTIAL ×2',
      ]);
      final rewrite = DioLensSimulationRule.rewrite(
        id: 'b',
        match: _gql(),
        request: const DioLensRequestRewrite(
          variables: [
            DioLensHeaderEdit(name: 'first', value: '1'),
            DioLensHeaderEdit(name: 'after', op: DioLensHeaderOp.remove),
          ],
          sendAs: DioLensGraphQLSendAs(method: 'GET'),
        ),
      ).copyWith(kind: DioLensSimulationKind.graphql);
      expect(simulationChips(rewrite), [r'$first', r'− $after', 'GET · URL']);
    });

    test('exports mask redacted variables', () {
      final rule = DioLensSimulationRule.rewrite(
        id: 'b',
        match: _gql(),
        request: const DioLensRequestRewrite(
          variables: [
            DioLensHeaderEdit(name: 'password', value: '"hunter2"'),
            DioLensHeaderEdit(name: 'first', value: '1'),
          ],
        ),
      ).copyWith(kind: DioLensSimulationKind.graphql);
      bool secret(String name) => name == 'password';
      final json = SimulationTransfer.ruleJson(rule, redactVariable: secret);
      expect(
        ((json['request'] as Map)['variables'] as List).map(
          (e) => (e as Map)['value'],
        ),
        [DioLensSimulationRule.redactedValue, '1'],
      );
      expect(
        SimulationTransfer.redactedCount(
          [rule],
          redactHeader: (_) => false,
          redactQuery: (_) => false,
          redactVariable: secret,
        ),
        1,
      );
    });
  });

  test('Sent as shows the URL with its query decoded', () {
    final uri = Uri.parse('http://localhost:4000/graphql').replace(
      queryParameters: {
        'query': r'query User($id: ID!) { user(id: $id) { id } }',
        'variables': '{"id":"u2"}',
      },
    );
    expect(
      readableUri(uri),
      r'http://localhost:4000/graphql?query=query User($id: ID!) '
      r'{ user(id: $id) { id } }&variables={"id":"u2"}',
    );
    expect(readableUri(Uri.parse('https://a.com/x')), 'https://a.com/x');
    expect(readableUri(Uri.parse('https://a.com/x?bad=%E0')), contains('%E0'));
  });

  group('adapter', () {
    late FakeAdapter adapter;
    late Dio dio;

    Future<void> setUp0(List<DioLensSimulationRule> rules) async {
      DioLens.init(
        navigatorKey: GlobalKey(),
        storage: MemoryStorage(),
        uiMode: DioLensMode.enabled,
        consoleMode: DioLensMode.disabled,
        settings: _quiet,
        simulations: rules,
      );
      adapter = FakeAdapter();
      dio = Dio(BaseOptions(baseUrl: 'https://$_host'))
        ..httpClientAdapter = adapter;
      dio.interceptors.add(DioLensInterceptor(dio: dio));
      await DioLensRuntime.current!.simulations.ready;
    }

    Future<Response<dynamic>> post(
      String doc, {
      Map<String, dynamic>? variables,
      String? name,
      Map<String, dynamic> extra = const {},
    }) => dio.post<dynamic>(
      '/graphql',
      data: {'query': doc, 'operationName': ?name, 'variables': ?variables},
      options: Options(extra: extra),
    );

    test('answers only the matching operation, with GraphQL errors', () async {
      await setUp0([
        DioLensSimulationRule.graphql(
          id: 'a',
          match: _gql(type: 'mutation', name: 'AddTag'),
          errors: const [
            DioLensGraphQLError(message: 'Bad tag', code: 'BAD_USER_INPUT'),
          ],
        ),
      ]);
      final mocked = await post(_addDoc, variables: {'tag': 'x'});
      expect(mocked.data, {
        'data': null,
        'errors': [
          {
            'message': 'Bad tag',
            'extensions': {'code': 'BAD_USER_INPUT'},
          },
        ],
      });
      expect(adapter.requests, isEmpty);

      final real = await post(_usersDoc);
      expect(real.data, {'ok': true}, reason: 'another operation is real');
      expect(adapter.requests, hasLength(1));
    });

    test("uses dio_graphql's key names and operation", () async {
      await setUp0([
        DioLensSimulationRule.graphql(
          id: 'a',
          match: _gql(name: 'Users'),
          data: '{"users":[]}',
          errors: const [DioLensGraphQLError(message: 'Slow', code: 'SLOW')],
          partial: true,
        ),
      ]);
      final res = await post(
        'query { users { id } }',
        extra: {
          'gql.operationType': 'query',
          'gql.operationName': 'Users',
          'gql.keyNames': {
            'data': 'result',
            'errors': 'problems',
            'errorCode': 'kind',
          },
        },
      );
      expect(res.data, {
        'result': {'users': []},
        'problems': [
          {
            'message': 'Slow',
            'extensions': {'kind': 'SLOW'},
          },
        ],
      });
    });

    test('Send as GET moves the operation and variables to the URL', () async {
      await setUp0([
        DioLensSimulationRule.rewrite(
          id: 'a',
          match: _gql(name: 'Users'),
          request: const DioLensRequestRewrite(
            variables: [
              DioLensHeaderEdit(name: 'first', value: '5'),
              DioLensHeaderEdit(name: 'drop', op: DioLensHeaderOp.remove),
            ],
            sendAs: DioLensGraphQLSendAs(method: 'GET'),
          ),
        ).copyWith(kind: DioLensSimulationKind.graphql),
      ]);
      await post(_usersDoc, name: 'Users', variables: {'drop': 1});
      final sent = adapter.requests.single;
      expect(sent.method, 'GET');
      expect(sent.uri.queryParameters['query'], _usersDoc);
      expect(sent.uri.queryParameters['operationName'], 'Users');
      expect(jsonDecode(sent.uri.queryParameters['variables']!), {'first': 5});
      expect(adapter.bodies.single, isEmpty);
      expect(sent.headers['Apollo-Require-Preflight'], 'true');
    });

    test('a GET in the URL can be re-sent as a JSON body', () async {
      await setUp0([
        DioLensSimulationRule.rewrite(
          id: 'a',
          match: _gql(),
          request: const DioLensRequestRewrite(
            sendAs: DioLensGraphQLSendAs(method: 'PUT'),
          ),
        ).copyWith(kind: DioLensSimulationKind.graphql),
      ]);
      await dio.get<dynamic>(
        '/graphql',
        queryParameters: {
          'query': _usersDoc,
          'variables': '{"first":2}',
          'keep': 'me',
        },
      );
      final sent = adapter.requests.single;
      expect(sent.method, 'PUT');
      expect(sent.uri.queryParameters, {'keep': 'me'});
      expect(jsonDecode(adapter.bodies.single), {
        'query': _usersDoc,
        'variables': {'first': 2},
      });
    });
  });
}
