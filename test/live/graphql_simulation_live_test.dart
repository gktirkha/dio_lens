// Every GraphQL simulation case, against the dio_gql_demo server (Yoga on
// localhost:4000). Skipped unless DIO_LENS_LIVE_GQL is set:
//
//   DIO_LENS_LIVE_GQL=1 flutter test test/live
//
// The server's `echo` field reports how the request arrived (method, URL or
// body, content type, headers), so "Send as" is checked end to end.
import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:dio_lens/dio_lens.dart';
import 'package:dio_lens/src/core/runtime/dio_lens_runtime.dart';
import 'package:dio_lens/src/features/request_detail/domain/entities/request_detail_entity.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/memory_storage.dart';

const _quiet = DioLensSettings(showBubble: false, showNotification: false);
const _base = 'http://localhost:4000';

const _user = r'query User($id: ID!) { user(id: $id) { id name } }';
const _users =
    r'query Users($first: Int) { users(first: $first) { edges { node { id } } } }';
const _byRole =
    r'query ByRole($roles: [Role!]!) { usersByRole(roles: $roles) { id role } }';
const _ping = 'mutation Ping { ping }';
const _echoQ = 'query Echo { echo }';
const _echoM = 'mutation EchoM { echo }';
const _anon = '{ me { id } }';
const _upload =
    r'mutation Upload($userId: ID!, $file: Upload!) { uploadAvatar(userId: $userId, file: $file) { filename size } }';

DioLensSimulationMatch _m({
  String? type,
  String? name,
  String path = '/graphql',
}) => DioLensSimulationMatch(
  host: 'localhost',
  path: path,
  graphqlOnly: true,
  operationType: type,
  operationName: name,
);

DioLensSimulationRule _rewrite(
  DioLensSimulationMatch match,
  DioLensRequestRewrite request, {
  int? status,
}) => DioLensSimulationRule.rewrite(
  id: 'rw',
  match: match,
  request: request,
  statusCode: status,
).copyWith(kind: DioLensSimulationKind.graphql);

void main() {
  final live = Platform.environment['DIO_LENS_LIVE_GQL'] != null;
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() => HttpOverrides.global = null);
  tearDown(() => DioLensRuntime.current = null);

  late Dio dio;

  Future<void> start(List<DioLensSimulationRule> rules) async {
    DioLens.init(
      navigatorKey: GlobalKey(),
      storage: MemoryStorage(),
      uiMode: DioLensMode.enabled,
      consoleMode: DioLensMode.disabled,
      settings: _quiet,
      simulations: rules,
    );
    dio = Dio(
      BaseOptions(
        baseUrl: _base,
        connectTimeout: const Duration(seconds: 5),
        validateStatus: (_) => true,
      ),
    );
    dio.interceptors.add(DioLensInterceptor(dio: dio));
    await DioLensRuntime.current!.simulations.ready;
  }

  Future<Response<dynamic>> gql(
    String doc, {
    Map<String, dynamic>? variables,
    String? name,
    String path = '/graphql',
    Map<String, dynamic> extra = const {},
  }) => dio.post<dynamic>(
    path,
    data: {'query': doc, 'operationName': ?name, 'variables': ?variables},
    options: Options(extra: extra),
  );

  /// The last captured request, in full.
  Future<RequestDetailEntity> last() async {
    await Future<void>.delayed(const Duration(milliseconds: 30));
    final store = DioLensRuntime.current!.store;
    return (await store.getRequest(store.requests.first.id))!;
  }

  bool simulated(RequestDetailEntity r) => r.simulation != null;
  Map<String, dynamic> echoOf(Response<dynamic> r) =>
      ((r.data as Map)['data'] as Map)['echo'] as Map<String, dynamic>;

  group('live: matching', skip: !live, () {
    test('M1 this operation: only query User is answered', () async {
      await start([
        DioLensSimulationRule.graphql(
          id: 'a',
          match: _m(type: 'query', name: 'User'),
          data: '{"user":{"id":"fake","name":"Fake"}}',
        ),
      ]);
      final hit = await gql(_user, variables: {'id': 'u1'});
      expect(hit.data, {
        'data': {
          'user': {'id': 'fake', 'name': 'Fake'},
        },
      });
      final r = await last();
      expect(simulated(r), isTrue);
      expect(r.graphql?.name, 'User');

      final miss = await gql(_users, variables: {'first': 1});
      expect((miss.data as Map)['data'], contains('users'));
      expect(simulated(await last()), isFalse);
    });

    test('M2 any query: queries answered, mutations real', () async {
      await start([
        DioLensSimulationRule.graphql(
          id: 'a',
          match: _m(type: 'query'),
          data: '{"x":1}',
        ),
      ]);
      expect((await gql(_users)).data, {
        'data': {'x': 1},
      });
      expect((await gql(_anon)).data, {
        'data': {'x': 1},
      }, reason: 'anonymous queries are queries');
      expect((await gql(_ping)).data, {
        'data': {'ping': true},
      });
    });

    test('M3 any mutation: mutations answered, queries real', () async {
      await start([
        DioLensSimulationRule.graphql(
          id: 'a',
          match: _m(type: 'mutation'),
          data: '{"ping":false}',
        ),
      ]);
      expect((await gql(_ping)).data, {
        'data': {'ping': false},
      });
      expect(
        ((await gql(_user, variables: {'id': 'u1'})).data as Map)['data'],
        {
          'user': {'id': 'u1', 'name': 'User 1'},
        },
      );
    });

    test('M4 any GraphQL: a non-GraphQL call to the path stays real', () async {
      await start([
        DioLensSimulationRule.graphql(
          id: 'a',
          match: _m(),
          data: '{"any":true}',
        ),
      ]);
      expect((await gql(_users)).data, {
        'data': {'any': true},
      });
      expect((await gql(_ping)).data, {
        'data': {'any': true},
      });
      final plain = await dio.get<dynamic>('/graphql');
      expect(
        plain.data,
        isNot({
          'data': {'any': true},
        }),
      );
      expect(simulated(await last()), isFalse);
    });

    test('M5 a name rule skips anonymous operations', () async {
      await start([
        DioLensSimulationRule.graphql(
          id: 'a',
          match: _m(name: 'Me'),
          data: '{"me":null}',
        ),
      ]);
      final res = await gql(_anon);
      // The real server: `me` needs a token.
      expect(res.data['errors'][0]['extensions']['code'], 'UNAUTHENTICATED');
      expect(simulated(await last()), isFalse);
    });

    test('M6 the most specific rule wins: name, then type, then any', () async {
      await start([
        DioLensSimulationRule.graphql(
          id: 'any',
          match: _m(),
          data: '{"w":"any"}',
        ),
        DioLensSimulationRule.graphql(
          id: 'type',
          match: _m(type: 'query'),
          data: '{"w":"type"}',
        ),
        DioLensSimulationRule.graphql(
          id: 'name',
          match: _m(type: 'query', name: 'User'),
          data: '{"w":"name"}',
        ),
      ]);
      Future<String> winner(String doc) async =>
          ((await gql(doc, variables: {'id': 'u1'})).data as Map)['data']['w']
              as String;
      expect(await winner(_user), 'name');
      expect(await winner(_users), 'type');
      expect(await winner(_ping), 'any');
    });

    test('M7 a disabled rule does nothing', () async {
      await start([
        DioLensSimulationRule.graphql(
          id: 'a',
          match: _m(),
          data: '{}',
        ).copyWith(enabled: false),
      ]);
      expect(((await gql(_ping)).data as Map)['data'], {'ping': true});
    });

    test('M8 a rule for another client does nothing', () async {
      await start([
        DioLensSimulationRule.graphql(
          id: 'a',
          match: _m().copyWith(client: 'someone-else'),
          data: '{}',
        ),
      ]);
      expect(((await gql(_ping)).data as Map)['data'], {'ping': true});
    });

    test('M9 an operation sent in the URL (GET) is matched', () async {
      await start([
        DioLensSimulationRule.graphql(
          id: 'a',
          match: _m(name: 'User'),
          data: '{"user":null}',
        ),
      ]);
      final res = await dio.get<dynamic>(
        '/graphql',
        queryParameters: {
          'query': _user,
          'operationName': 'User',
          'variables': '{"id":"u1"}',
        },
      );
      expect(res.data, {
        'data': {'user': null},
      });
    });

    test('M10 a multipart upload is matched by its operation', () async {
      await start([
        DioLensSimulationRule.graphql(
          id: 'a',
          match: _m(type: 'mutation', name: 'Upload'),
          errors: const [
            DioLensGraphQLError(message: 'Too big', code: 'PAYLOAD_TOO_LARGE'),
          ],
        ),
      ]);
      final res = await dio.post<dynamic>('/graphql', data: _uploadForm());
      expect(res.data['errors'][0]['extensions'], {
        'code': 'PAYLOAD_TOO_LARGE',
      });
      expect(res.data['data'], isNull);
    });

    test("M11 dio_graphql's key names on /alt", () async {
      await start([
        DioLensSimulationRule.graphql(
          id: 'a',
          match: _m(name: 'Users', path: '/alt'),
          data: '{"users":[]}',
          errors: const [DioLensGraphQLError(message: 'Slow', code: 'SLOW')],
          partial: true,
        ),
      ]);
      final res = await dio.post<dynamic>(
        '/alt',
        data: {'doc': _users, 'op': 'Users'},
        options: Options(
          extra: {
            'gql.operationType': 'query',
            'gql.operationName': 'Users',
            'gql.keyNames': {
              'query': 'doc',
              'operationName': 'op',
              'variables': 'vars',
              'data': 'result',
              'errors': 'problems',
              'errorCode': 'reason',
            },
          },
        ),
      );
      expect(res.data, {
        'result': {'users': []},
        'problems': [
          {
            'message': 'Slow',
            'extensions': {'reason': 'SLOW'},
          },
        ],
      });
    });
  });

  group('live: made-up answers', skip: !live, () {
    Future<Response<dynamic>> answer(DioLensSimulationRule rule) async {
      await start([rule]);
      return gql(_user, variables: {'id': 'u1'});
    }

    test('O1 data only', () async {
      final res = await answer(
        DioLensSimulationRule.graphql(
          id: 'a',
          match: _m(name: 'User'),
          data: '{"user":{"id":"9"}}',
        ),
      );
      expect(res.statusCode, 200);
      expect(res.data, {
        'data': {
          'user': {'id': '9'},
        },
      });
      expect((await last()).graphqlResult?.status.name, 'success');
    });

    test('O2 one error: data is null, code and path are kept', () async {
      final res = await answer(
        DioLensSimulationRule.graphql(
          id: 'a',
          match: _m(name: 'User'),
          data: '{"user":{"id":"9"}}',
          errors: const [
            DioLensGraphQLError(
              message: 'Nope',
              code: 'FORBIDDEN',
              path: 'user.0.name',
            ),
          ],
        ),
      );
      expect(res.data, {
        'data': null,
        'errors': [
          {
            'message': 'Nope',
            'path': ['user', 0, 'name'],
            'extensions': {'code': 'FORBIDDEN'},
          },
        ],
      });
      expect((await last()).graphqlResult?.status.name, 'error');
    });

    test('O3 several errors, one without a code', () async {
      final res = await answer(
        DioLensSimulationRule.graphql(
          id: 'a',
          match: _m(name: 'User'),
          errors: const [
            DioLensGraphQLError(message: 'A', code: 'UNAUTHENTICATED'),
            DioLensGraphQLError(message: 'B'),
          ],
        ),
      );
      expect(res.data['errors'], [
        {
          'message': 'A',
          'extensions': {'code': 'UNAUTHENTICATED'},
        },
        {'message': 'B'},
      ]);
      expect((await last()).graphqlResult?.errors, hasLength(2));
    });

    test('O4 partial: data and errors', () async {
      final res = await answer(
        DioLensSimulationRule.graphql(
          id: 'a',
          match: _m(name: 'User'),
          data: '{"user":{"id":"9","name":null}}',
          errors: const [
            DioLensGraphQLError(message: 'No name', path: 'user.name'),
          ],
          partial: true,
        ),
      );
      expect(res.data['data'], {
        'user': {'id': '9', 'name': null},
      });
      expect(res.data['errors'], hasLength(1));
      expect((await last()).graphqlResult?.status.name, 'partial');
    });

    test('O5 another HTTP status with errors', () async {
      final res = await answer(
        DioLensSimulationRule.graphql(
          id: 'a',
          match: _m(name: 'User'),
          statusCode: 500,
          errors: const [
            DioLensGraphQLError(message: 'Down', code: 'INTERNAL_SERVER_ERROR'),
          ],
        ),
      );
      expect(res.statusCode, 500);
      expect(res.data['errors'][0]['message'], 'Down');
    });

    test('O6 empty data and no errors', () async {
      final res = await answer(
        DioLensSimulationRule.graphql(
          id: 'a',
          match: _m(name: 'User'),
        ),
      );
      expect(res.statusCode, 200);
      expect(res.data, {'data': null});
    });

    test('O7 response headers and a delay', () async {
      final watch = Stopwatch()..start();
      final res = await answer(
        DioLensSimulationRule.graphql(
          id: 'a',
          match: _m(name: 'User'),
          data: '{}',
          responseHeaders: const [
            DioLensHeaderEdit(name: 'X-Sim', value: 'yes'),
          ],
          delay: const DioLensSimulationDelay.fixed(
            Duration(milliseconds: 300),
          ),
        ),
      );
      expect(watch.elapsedMilliseconds, greaterThanOrEqualTo(300));
      expect(res.headers.value('x-sim'), 'yes');
      expect(res.headers.value('content-type'), contains('json'));
    });
  });

  group('live: other behaviors on a GraphQL rule', skip: !live, () {
    DioLensSimulationRule gqlRule(DioLensSimulationRule r) =>
        r.copyWith(kind: DioLensSimulationKind.graphql);

    test('B1 HTTP error', () async {
      await start([
        gqlRule(
          DioLensSimulationRule.httpError(
            id: 'a',
            match: _m(name: 'User'),
            statusCode: 503,
          ),
        ),
      ]);
      final res = await gql(_user, variables: {'id': 'u1'});
      expect(res.statusCode, 503);
      expect(simulated(await last()), isTrue);
    });

    test('B2 network failure', () async {
      await start([
        gqlRule(
          DioLensSimulationRule(
            id: 'a',
            name: 'a',
            match: _m(name: 'User'),
            behavior: DioLensSimulationBehavior.networkFailure,
            networkFailure: DioLensNetworkFailure.connectionError,
            waitForTimeout: false,
          ),
        ),
      ]);
      await expectLater(
        gql(_user, variables: {'id': 'u1'}),
        throwsA(
          isA<DioException>().having(
            (e) => e.type,
            'type',
            DioExceptionType.connectionError,
          ),
        ),
      );
    });

    test('B3 malformed body', () async {
      await start([
        gqlRule(
          DioLensSimulationRule(
            id: 'a',
            name: 'a',
            match: _m(name: 'User'),
            behavior: DioLensSimulationBehavior.malformedBody,
            statusCode: 200,
          ),
        ),
      ]);
      Object? data;
      try {
        data = (await gql(_user, variables: {'id': 'u1'})).data;
      } on DioException {
        data = null;
      }
      expect(data, isNot(isA<Map<String, dynamic>>()));
      final r = await last();
      expect(simulated(r), isTrue);
      expect(r.state.name, 'failed', reason: 'Dio cannot decode it');

      final plain = await dio.post<String>(
        '/graphql',
        data: {
          'query': _user,
          'variables': {'id': 'u1'},
        },
        options: Options(responseType: ResponseType.plain),
      );
      expect(() => jsonDecode(plain.data!), throwsFormatException);
      expect((await last()).graphqlResult?.status.name, 'invalid');
    });

    test('B4 real answer with another status', () async {
      await start([
        _rewrite(_m(name: 'User'), const DioLensRequestRewrite(), status: 500),
      ]);
      final res = await gql(_user, variables: {'id': 'u1'});
      expect(res.statusCode, 500);
      expect(res.data['data']['user']['id'], 'u1', reason: 'the real body');
    });
  });

  group('live: how often', skip: !live, () {
    test('A1 next 2, then real', () async {
      await start([
        DioLensSimulationRule.graphql(
          id: 'a',
          match: _m(type: 'mutation'),
          data: '{"ping":false}',
        ).copyWith(limit: const DioLensSimulationLimit.next(2)),
      ]);
      final got = [
        for (var i = 0; i < 3; i++)
          ((await gql(_ping)).data as Map)['data']['ping'],
      ];
      expect(got, [false, false, true]);
    });

    test('A2 0% never, 100% always', () async {
      await start([
        DioLensSimulationRule.graphql(
          id: 'a',
          match: _m(name: 'Ping'),
          data: '{"ping":false}',
        ).copyWith(limit: const DioLensSimulationLimit.percent(0)),
      ]);
      expect(((await gql(_ping)).data as Map)['data']['ping'], true);
      await start([
        DioLensSimulationRule.graphql(
          id: 'a',
          match: _m(name: 'Ping'),
          data: '{"ping":false}',
        ).copyWith(limit: const DioLensSimulationLimit.percent(100)),
      ]);
      expect(((await gql(_ping)).data as Map)['data']['ping'], false);
    });
  });

  group('live: request rewrites', skip: !live, () {
    test('R1 set a variable', () async {
      await start([
        _rewrite(
          _m(name: 'User'),
          const DioLensRequestRewrite(
            variables: [DioLensHeaderEdit(name: 'id', value: '"u2"')],
          ),
        ),
      ]);
      final res = await gql(_user, variables: {'id': 'u1'});
      expect(res.data['data']['user']['id'], 'u2');
      final r = await last();
      expect(simulated(r), isTrue);
      expect(r.simulation?.sentAs, isNotNull);
    });

    test('R1b an unquoted value is sent as a string', () async {
      await start([
        _rewrite(
          _m(name: 'User'),
          const DioLensRequestRewrite(
            variables: [DioLensHeaderEdit(name: 'id', value: 'u3')],
          ),
        ),
      ]);
      expect(
        (await gql(_user, variables: {'id': 'u1'})).data['data']['user']['id'],
        'u3',
      );
    });

    test('R2 remove a variable: the server default applies', () async {
      await start([
        _rewrite(
          _m(name: 'Users'),
          const DioLensRequestRewrite(
            variables: [
              DioLensHeaderEdit(name: 'first', op: DioLensHeaderOp.remove),
            ],
          ),
        ),
      ]);
      final edges =
          (await gql(
                _users,
                variables: {'first': 1},
              )).data['data']['users']['edges']
              as List;
      expect(edges.length, greaterThan(1));
    });

    test('R3 add a list variable the app did not send', () async {
      await start([
        _rewrite(
          _m(name: 'ByRole'),
          const DioLensRequestRewrite(
            variables: [DioLensHeaderEdit(name: 'roles', value: '["ADMIN"]')],
          ),
        ),
      ]);
      final res = await gql(_byRole);
      final users = res.data['data']['usersByRole'] as List;
      expect(users, isNotEmpty);
      expect(users.every((u) => u['role'] == 'ADMIN'), isTrue);
    });

    for (final method in DioLensGraphQLSendAs.methods) {
      test('R4 Send as $method, default transport', () async {
        await start([
          _rewrite(
            _m(),
            DioLensRequestRewrite(sendAs: DioLensGraphQLSendAs(method: method)),
          ),
        ]);
        final res = await gql(_echoQ);
        expect(res.statusCode, 200);
        if (method == 'HEAD') return; // no body comes back
        final echo = echoOf(res);
        final inUrl = method == 'GET';
        expect(echo['method'], method);
        expect(echo['in'], inUrl ? 'url' : 'body');
        if (inUrl) {
          expect(
            echo['headers'],
            containsPair('apollo-require-preflight', 'true'),
          );
        } else {
          expect(echo['contentType'], contains('application/json'));
        }
      });
    }

    test('R5 Send as POST in the URL', () async {
      await start([
        _rewrite(
          _m(),
          const DioLensRequestRewrite(
            sendAs: DioLensGraphQLSendAs(
              transport: DioLensGraphQLTransport.url,
            ),
          ),
        ),
      ]);
      final echo = echoOf(await gql(_echoM));
      expect(echo['method'], 'POST');
      expect(echo['in'], 'url');
    });

    test('R6 Send as DELETE in the URL, with variables', () async {
      await start([
        _rewrite(
          _m(name: 'User'),
          const DioLensRequestRewrite(
            variables: [DioLensHeaderEdit(name: 'id', value: '"u2"')],
            sendAs: DioLensGraphQLSendAs(
              method: 'DELETE',
              transport: DioLensGraphQLTransport.url,
            ),
          ),
        ),
      ]);
      final res = await gql(_user, variables: {'id': 'u1'});
      expect(res.data['data']['user']['id'], 'u2');
    });

    test('R7 a GET in the URL re-sent as a PATCH body', () async {
      await start([
        _rewrite(
          _m(),
          const DioLensRequestRewrite(
            sendAs: DioLensGraphQLSendAs(method: 'PATCH'),
          ),
        ),
      ]);
      final res = await dio.get<dynamic>(
        '/graphql',
        queryParameters: {'query': _echoQ},
      );
      final echo = echoOf(res);
      expect(echo['method'], 'PATCH');
      expect(echo['in'], 'body');
    });

    test('R8 a variable edit on a GET in the URL stays in the URL', () async {
      await start([
        _rewrite(
          _m(name: 'User'),
          const DioLensRequestRewrite(
            variables: [DioLensHeaderEdit(name: 'id', value: '"u2"')],
          ),
        ),
      ]);
      final res = await dio.get<dynamic>(
        '/graphql',
        queryParameters: {
          'query': _user,
          'operationName': 'User',
          'variables': '{"id":"u1"}',
        },
      );
      expect(res.data['data']['user']['id'], 'u2');
    });

    test('R9 an upload sent as PUT keeps its files', () async {
      await start([
        _rewrite(
          _m(name: 'Upload'),
          const DioLensRequestRewrite(
            sendAs: DioLensGraphQLSendAs(method: 'PUT'),
          ),
        ),
      ]);
      final res = await dio.post<dynamic>('/graphql', data: _uploadForm());
      expect(res.data['errors'], isNull, reason: '${res.data}');
      expect(res.data['data']['uploadAvatar'], {
        'filename': 'a.txt',
        'size': 5,
      });
    });

    test('R10 an upload asked to go in the URL still sends its body', () async {
      await start([
        _rewrite(
          _m(name: 'Upload'),
          const DioLensRequestRewrite(
            sendAs: DioLensGraphQLSendAs(method: 'GET'),
          ),
        ),
      ]);
      final res = await dio.post<dynamic>('/graphql', data: _uploadForm());
      expect(res.statusCode, isNot(500));
    });

    test('R11 header and variable edits together', () async {
      await start([
        _rewrite(
          _m(),
          const DioLensRequestRewrite(
            headers: [DioLensHeaderEdit(name: 'X-Test', value: 'on')],
            variables: [DioLensHeaderEdit(name: 'unused', value: '1')],
          ),
        ),
      ]);
      final echo = echoOf(await gql(_echoQ));
      expect(echo['headers'], containsPair('x-test', 'on'));
    });

    test('R12 a text/plain body is re-sent as JSON', () async {
      await start([
        _rewrite(
          _m(),
          const DioLensRequestRewrite(
            sendAs: DioLensGraphQLSendAs(method: 'PUT'),
          ),
        ),
      ]);
      final res = await dio.post<dynamic>(
        '/graphql',
        data: jsonEncode({'query': _echoQ}),
        options: Options(contentType: 'text/plain'),
      );
      final echo = echoOf(res);
      expect(echo['method'], 'PUT');
      expect(echo['contentType'], contains('application/json'));
    });

    test("R13 /alt: rewrites use dio_graphql's key names", () async {
      await start([
        _rewrite(
          _m(name: 'User', path: '/alt'),
          const DioLensRequestRewrite(
            variables: [DioLensHeaderEdit(name: 'id', value: '"u2"')],
            sendAs: DioLensGraphQLSendAs(method: 'GET'),
          ),
        ),
      ]);
      final res = await dio.post<dynamic>(
        '/alt',
        data: {
          'doc': _user,
          'op': 'User',
          'vars': {'id': 'u1'},
        },
        options: Options(
          extra: {
            'gql.operationType': 'query',
            'gql.operationName': 'User',
            'gql.keyNames': {
              'query': 'doc',
              'operationName': 'op',
              'variables': 'vars',
            },
          },
        ),
      );
      expect(res.data['result']['user']['id'], 'u2', reason: '${res.data}');
    });
  });
}

FormData _uploadForm() => FormData.fromMap({
  'operations': jsonEncode({
    'query': _upload,
    'operationName': 'Upload',
    'variables': {'userId': 'u1', 'file': null},
  }),
  'map': jsonEncode({
    '0': ['variables.file'],
  }),
  '0': MultipartFile.fromString('hello', filename: 'a.txt'),
});
