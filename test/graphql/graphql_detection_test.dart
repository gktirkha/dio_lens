import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:dio_lens/src/core/enums/request_state.dart';
import 'package:dio_lens/src/features/graphql/domain/entities/graphql_info_entity.dart';
import 'package:dio_lens/src/features/graphql/domain/entities/graphql_payload.dart';
import 'package:dio_lens/src/features/graphql/domain/entities/graphql_result.dart';
import 'package:dio_lens/src/features/graphql/domain/utils/graphql_detector.dart';
import 'package:dio_lens/src/features/request_detail/domain/entities/request_detail_entity.dart';
import 'package:dio_lens/src/features/request_home/data/mappers/request_list_item_mapper.dart';
import 'package:dio_lens/src/features/request_home/domain/entities/request_list_item_entity.dart';
import 'package:dio_lens/src/interceptor/request_capture.dart';
import 'package:dio_lens/src/interceptor/request_replayer.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/fake_adapter.dart';

const doc = r'query GetUser($id: ID!) { user(id: $id) { id name } }';
final endpoint = Uri.parse('https://api.example.com/graphql');

GraphQLPayload? read(Object? body, {String? type, Uri? uri}) =>
    GraphQLPayload.read(uri: uri ?? endpoint, body: body, contentType: type);

void main() {
  group('payload: every way a request can carry GraphQL', () {
    test('JSON object body', () {
      final p = read({
        'query': doc,
        'operationName': 'GetUser',
        'variables': {'id': '42'},
      }, type: 'application/json')!;
      expect(p.transport, GraphQLTransport.json);
      expect(p.operationName, 'GetUser');
      expect(p.variables, {'id': '42'});
    });

    test('JSON in a string body (text/plain, dio_graphql form-encoded)', () {
      final body = jsonEncode({
        'query': doc,
        'variables': {'id': 1},
      });
      for (final type in ['text/plain', 'application/x-www-form-urlencoded']) {
        final p = read(body, type: type)!;
        expect(p.transport, GraphQLTransport.text);
        expect(p.variables, {'id': 1});
      }
    });

    test('URL-encoded form fields, captured as a map', () {
      final p = read({
        'query': doc,
        'operationName': 'GetUser',
        'variables': '{"id":"7"}',
      }, type: 'application/x-www-form-urlencoded')!;
      expect(p.transport, GraphQLTransport.form);
      expect(p.variables, {'id': '7'});
    });

    test('URL-encoded form fields, captured as raw text', () {
      final text =
          'query=${Uri.encodeQueryComponent(doc)}'
          '&operationName=GetUser'
          '&variables=${Uri.encodeQueryComponent('{"id":"9"}')}';
      final p = read(text, type: 'application/x-www-form-urlencoded')!;
      expect(p.transport, GraphQLTransport.form);
      expect(p.document, doc);
      expect(p.variables, {'id': '9'});
    });

    test('multipart upload spec: operations, map and deduped files', () {
      final p = read({
        'operations': jsonEncode({
          'query':
              r'mutation Up($a: Upload!, $b: Upload!) { up(a: $a, b: $b) }',
          'variables': {'a': null, 'b': null},
        }),
        'map': jsonEncode({
          '0': ['variables.a', 'variables.b'],
        }),
        '0': 'avatar.png (186368 bytes)',
      }, type: 'multipart/form-data; boundary=x')!;
      expect(p.transport, GraphQLTransport.multipart);
      expect(p.uploads.single.part, '0');
      expect(p.uploads.single.paths, ['variables.a', 'variables.b']);
      expect(p.uploads.single.filename, 'avatar.png');
      expect(p.uploads.single.size, 186368);
    });

    test('multipart without files (forced multipart content type)', () {
      final p = read({
        'operations': jsonEncode({'query': doc}),
        'map': '{}',
      }, type: 'multipart/form-data')!;
      expect(p.transport, GraphQLTransport.multipart);
      expect(p.uploads, isEmpty);
    });

    test('multipart with plain query and variables fields', () {
      final p = read({
        'query': doc,
        'variables': '{"id":"3"}',
      }, type: 'multipart/form-data')!;
      expect(p.transport, GraphQLTransport.form);
      expect(p.variables, {'id': '3'});
    });

    test('GET / QUERY URL parameters', () {
      final uri = endpoint.replace(
        queryParameters: {
          'query': doc,
          'operationName': 'GetUser',
          'variables': '{"id":"5"}',
        },
      );
      final p = read(null, uri: uri)!;
      expect(p.transport, GraphQLTransport.url);
      expect(p.variables, {'id': '5'});
    });

    test('custom key names', () {
      final p = GraphQLPayload.read(
        uri: endpoint,
        body: {
          'q': doc,
          'op': 'GetUser',
          'vars': {'id': 1},
        },
        keys: GraphQLKeyNames.fromJson({
          'query': 'q',
          'operationName': 'op',
          'variables': 'vars',
        }),
      )!;
      expect(p.operationName, 'GetUser');
      expect(p.variables, {'id': 1});
    });

    test('not GraphQL: a REST search that happens to use "query"', () {
      expect(read({'query': 'red shoes'}), isNull);
      expect(read(null, uri: endpoint.replace(query: 'query=shoes')), isNull);
      expect(read('plain text'), isNull);
      expect(read({'a': 1}), isNull);
      expect(read([1, 2]), isNull);
    });
  });

  group('operation from the document', () {
    test('type and name, anonymous, shorthand', () {
      expect(GraphQLDetector.operationOf(doc), (
        type: 'query',
        name: 'GetUser',
      ));
      expect(GraphQLDetector.operationOf('mutation { a }'), (
        type: 'mutation',
        name: null,
      ));
      expect(GraphQLDetector.operationOf(r'query ($id: ID) { a }'), (
        type: 'query',
        name: null,
      ));
      expect(GraphQLDetector.operationOf('{ viewer { id } }'), (
        type: 'query',
        name: null,
      ));
    });

    test('picks operationName among several, skips fragments', () {
      const many = '''
        # a comment with { braces
        fragment F on User { id }
        query A { a { ...F } }
        mutation B(\$f: In = {x: "{"}) @auth { b(f: \$f) }
      ''';
      expect(GraphQLDetector.operationOf(many), (type: 'query', name: 'A'));
      expect(GraphQLDetector.operationOf(many, 'B'), (
        type: 'mutation',
        name: 'B',
      ));
    });
  });

  group('detector', () {
    test('dio_graphql extras win, keys and retries read', () {
      final info = GraphQLDetector.detect(
        extra: {
          'gql.operationType': 'mutation',
          'gql.operationName': 'AddTags',
          'gql.hasUploads': true,
          'gql.retries': 2,
          'gql.keyNames': {'data': 'result', 'errorCode': 'kind'},
          'gql.keys': Object(), // GqlKeys: ignored
        },
        uri: endpoint,
      )!;
      expect(info.source, GraphQLSource.dioGraphql);
      expect(info.label, 'mutation AddTags');
      expect((info.retries, info.hasUploads), (2, true));
      expect(info.keys.data, 'result');
      expect(info.keys.custom, {'data': 'result', 'errorCode': 'kind'});
    });

    test('shape detection fills type and name from the document', () {
      final info = GraphQLDetector.detect(
        extra: const {},
        uri: endpoint,
        body: {'query': 'query Feed { feed { id } }'},
      )!;
      expect(info.source, GraphQLSource.shape);
      expect(info.label, 'query Feed');
    });

    test('other requests are not GraphQL', () {
      expect(
        GraphQLDetector.detect(extra: const {}, uri: endpoint, body: {'a': 1}),
        isNull,
      );
    });
  });

  group('result', () {
    Map<String, dynamic> err(String code, {bool top = false}) => {
      'message': 'm',
      'path': ['viewer', 'plan'],
      'locations': [
        {'line': 1, 'column': 23},
      ],
      if (top) 'code': code else 'extensions': {'code': code},
    };

    test('statuses', () {
      expect(
        GraphQLResult.read({
          'data': {'a': 1},
        })!.status,
        GraphQLStatus.success,
      );
      expect(
        GraphQLResult.read({
          'data': {'a': 1},
          'errors': [err('X')],
        })!.status,
        GraphQLStatus.partial,
      );
      expect(
        GraphQLResult.read({
          'data': null,
          'errors': [err('X')],
        })!.status,
        GraphQLStatus.error,
      );
      expect(GraphQLResult.read({'other': 1})!.status, GraphQLStatus.none);
      expect(
        GraphQLResult.read('<html></html>')!.status,
        GraphQLStatus.invalid,
      );
      expect(GraphQLResult.read(null)!.status, GraphQLStatus.invalid);
      expect(
        GraphQLResult.read('{"data":{"a":1}}')!.status,
        GraphQLStatus.success,
      );
      expect(
        GraphQLResult.read('{"da\n\n${GraphQLResult.truncationMarker} …'),
        isNull,
      );
    });

    test('error fields and code fallback, as dio_graphql reads them', () {
      final e = GraphQLResult.read({
        'errors': [err('FORBIDDEN')],
      })!.errors.single;
      expect(e.code, 'FORBIDDEN');
      expect(e.pathText, 'viewer.plan');
      expect(e.locations.single, (line: 1, column: 23));

      const keys = GraphQLKeyNames(errorCode: 'kind', errors: 'problems');
      String? code(Map<String, dynamic> e) => GraphQLResult.read({
        'problems': [e],
      }, keys: keys)!.errors.single.code;
      expect(
        code({
          'message': 'm',
          'extensions': {'kind': 'A', 'code': 'B'},
        }),
        'A',
      );
      expect(code({'message': 'm', 'kind': 'C'}), 'C');
      expect(
        code({
          'message': 'm',
          'extensions': {'code': 'D'},
        }),
        'D',
      );
    });
  });

  group('capture, storage and replay', () {
    Future<RequestDetailEntity> capture(RequestOptions options) =>
        RequestCapture.pending(
          id: '1',
          startedAt: DateTime(2026, 12, 8),
          options: options,
        );

    test('dio_graphql request captured with its info', () async {
      final r = await capture(
        RequestOptions(
          path: 'https://api.example.com/graphql',
          method: 'POST',
          data: {'query': doc},
          extra: {
            'gql.operationType': 'query',
            'gql.operationName': 'GetUser',
            'gql.keyNames': const GraphQLKeyNames().toMap(),
          },
        ),
      );
      expect(r.graphql?.label, 'query GetUser');
      expect(r.graphql?.source, GraphQLSource.dioGraphql);
    });

    test('multipart FormData is recognised from its fields', () async {
      final r = await capture(
        RequestOptions(
          path: 'https://api.example.com/graphql',
          method: 'POST',
          data: FormData()
            ..fields.add(
              MapEntry(
                'operations',
                jsonEncode({
                  'query': r'mutation Up($f: Upload!) { up(f: $f) }',
                  'variables': {'f': null},
                }),
              ),
            )
            ..fields.add(const MapEntry('map', '{"0":["variables.f"]}'))
            ..files.add(
              MapEntry('0', MultipartFile.fromString('x', filename: 'a.txt')),
            ),
        ),
      );
      expect(r.graphql?.label, 'mutation Up');
      expect(r.graphql?.hasUploads, isTrue);
    });

    test('URL-encoded form map is recognised', () async {
      final r = await capture(
        RequestOptions(
          path: 'https://api.example.com/graphql',
          method: 'POST',
          contentType: Headers.formUrlEncodedContentType,
          data: {'query': doc, 'variables': '{"id":"1"}'},
        ),
      );
      expect(r.graphql?.label, 'query GetUser');
    });

    test('GET request is recognised from its URL', () async {
      final r = await capture(
        RequestOptions(
          path: 'https://api.example.com/graphql',
          queryParameters: {'query': doc},
        ),
      );
      expect(r.graphql?.label, 'query GetUser');
    });

    test('round-trips through storage; list row carries the status', () {
      final r = RequestDetailEntity(
        id: '1',
        method: 'POST',
        uri: endpoint,
        startedAt: DateTime(2026, 12, 8),
        state: RequestState.completed,
        statusCode: 200,
        responseBody: {
          'result': {'a': 1},
          'errors': [
            {'message': 'm'},
          ],
        },
        graphql: const GraphQLInfoEntity(
          type: 'query',
          name: 'A',
          source: GraphQLSource.dioGraphql,
          retries: 1,
          keys: GraphQLKeyNames(data: 'result'),
        ),
      );
      final stored = RequestDetailEntity.fromJson(
        jsonDecode(jsonEncode(r.toJson())) as Map<String, dynamic>,
      );
      expect(stored, r);
      final row = RequestListItemEntity.fromJson(
        jsonDecode(jsonEncode(r.toListItem().toJson())) as Map<String, dynamic>,
      );
      expect(row.graphql, r.graphql);
      expect(row.graphqlStatus, GraphQLStatus.partial);
    });

    test('requests stored before GraphQL support still load', () {
      final old = RequestListItemEntity.fromJson({
        'id': '1',
        'method': 'GET',
        'uri': 'https://a.b/c',
        'started_at': DateTime(2026).toIso8601String(),
        'state': 'completed',
      });
      expect((old.graphql, old.graphqlStatus), (null, null));
    });

    test('replay drops gql.retries and keeps the other extras', () async {
      final adapter = FakeAdapter();
      final dio = Dio()..httpClientAdapter = adapter;
      final replayer = RequestReplayer()
        ..register(
          'r1',
          dio,
          options: RequestOptions(
            path: 'https://api.example.com/graphql',
            method: 'POST',
            data: {'query': doc},
            extra: {'gql.operationType': 'query', 'gql.retries': 1},
          ),
        );
      await replayer.replay(
        RequestDetailEntity(
          id: 'r1',
          method: 'POST',
          uri: endpoint,
          startedAt: DateTime(2026, 12, 8),
          state: RequestState.completed,
        ),
      );
      final sent = adapter.requests.single.extra;
      expect(sent.containsKey('gql.retries'), isFalse);
      expect(sent['gql.operationType'], 'query');
    });
  });
}
