import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:dio_lens/dio_lens.dart';
import 'package:dio_lens/src/features/console/data/dio_lens_console_logger.dart';
import 'package:dio_lens/src/features/export/data/utils/export_builder.dart';
import 'package:dio_lens/src/features/graphql/domain/entities/graphql_info_entity.dart';
import 'package:dio_lens/src/features/graphql/domain/utils/graphql_variable_redactor.dart';
import 'package:dio_lens/src/features/request_detail/domain/entities/request_detail_entity.dart';
import 'package:dio_lens/src/features/settings/domain/utils/request_redactor.dart';
import 'package:dio_lens/src/features/share/domain/utils/share_content_builder.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/entities.dart';

const _mask = RequestRedactor.mask;

const _graphql = GraphQLInfoEntity(
  type: 'mutation',
  name: 'SignIn',
  source: GraphQLSource.dioGraphql,
);

RequestDetailEntity _gql({
  Object? body,
  String url = 'https://api.example.com/graphql',
  String method = 'POST',
  String contentType = 'application/json',
  Object? response,
  bool hasFileUpload = false,
}) => request(
  'g1',
  method: method,
  url: url,
  requestBody: body,
  requestContentType: body == null ? null : contentType,
  responseBody: response,
  responseContentType: 'application/json',
).copyWith(graphql: _graphql, hasFileUpload: hasFileUpload);

const _doc =
    'mutation SignIn(\$input: SignInInput!) { signIn(input: \$input) }';

Object? _mask1(Object? body) => GraphQLVariableRedactor.body(
  body,
  keys: const GraphQLKeyNames(),
  isRedacted: (name) => const ['password', 'token'].contains(name),
  mask: _mask,
);

void main() {
  group('GraphQLVariableRedactor', () {
    test('masks at any depth in a JSON body', () {
      final masked =
          _mask1({
                'query': _doc,
                'variables': {
                  'input': {'email': 'a@b.c', 'password': 'hunter2'},
                  'devices': [
                    {'token': 't1', 'name': 'phone'},
                  ],
                },
              })!
              as Map;
      expect(masked['variables'], {
        'input': {'email': 'a@b.c', 'password': _mask},
        'devices': [
          {'token': _mask, 'name': 'phone'},
        ],
      });
      expect(masked['query'], _doc);
    });

    test('returns the same body when nothing matches', () {
      final body = {
        'query': _doc,
        'variables': {'email': 'a@b.c'},
      };
      expect(identical(_mask1(body), body), isTrue);
      const text = '{"query":"{ me { id } }"}';
      expect(identical(_mask1(text), text), isTrue);
    });

    test('masks JSON text, form fields and multipart operations', () {
      final text =
          _mask1(
                jsonEncode({
                  'query': _doc,
                  'variables': {'password': 'hunter2'},
                }),
              )!
              as String;
      expect(text, isNot(contains('hunter2')));
      expect(text, contains(_mask));

      final form =
          _mask1(
                Uri(
                  queryParameters: {
                    'query': _doc,
                    'variables': '{"password":"hunter2"}',
                  },
                ).query,
              )!
              as String;
      expect(Uri.splitQueryString(form)['variables'], '{"password":"$_mask"}');

      final multipart =
          _mask1({
                'operations': jsonEncode({
                  'query': _doc,
                  'variables': {'password': 'hunter2', 'file': null},
                }),
                'map': '{"0":["variables.file"]}',
                '0': 'a.txt (3 bytes)',
              })!
              as Map;
      expect(multipart['operations'], isNot(contains('hunter2')));
      expect(multipart['0'], 'a.txt (3 bytes)');
    });

    test('masks the variables URL parameter and keeps the rest', () {
      final uri = GraphQLVariableRedactor.uri(
        Uri.parse(
          'https://api.example.com/graphql?query=%7B+me+%7D'
          '&variables=%7B%22token%22%3A%22t1%22%7D&page=2',
        ),
        keys: const GraphQLKeyNames(),
        isRedacted: (name) => name == 'token',
        mask: _mask,
      );
      expect(uri.queryParameters['variables'], '{"token":"$_mask"}');
      expect(uri.query, startsWith('query=%7B+me+%7D&'));
      expect(uri.queryParameters['page'], '2');
    });
  });

  group('RequestRedactor', () {
    final signIn = _gql(
      body: {
        'query': _doc,
        'variables': {
          'input': {'email': 'a@b.c', 'Password': 'hunter2'},
        },
      },
    );

    test('masks redacted variables, case-insensitively, per target', () {
      const settings = DioLensSettings(
        redactionTargets: {DioLensRedactionTarget.external},
      );
      final external = RequestRedactor.redact(
        signIn,
        settings,
        target: DioLensRedactionTarget.external,
      );
      expect(jsonEncode(external.requestBody), isNot(contains('hunter2')));
      expect(RequestRedactor.redact(signIn, settings), signIn);
    });

    test('leaves requests that are not GraphQL alone', () {
      final plain = signIn.copyWith(graphql: null);
      expect(RequestRedactor.redact(plain, const DioLensSettings()), plain);
    });

    test('the setting round-trips and has defaults', () {
      expect(const DioLensSettings().redactedVariables, [
        'password',
        'token',
        'secret',
      ]);
      final back = DioLensSettings.fromJson(
        jsonDecode(
          jsonEncode(
            const DioLensSettings(redactedVariables: ['pin']).toJson(),
          ),
        ) as Map<String, dynamic>,
      );
      expect(back.redactedVariables, ['pin']);
    });
  });

  group('cURL', () {
    test('multipart is sent as -F parts with files read by name', () {
      final r =
          _gql(
            body: {
              'operations':
                  '{"query":"mutation Up(\$f: Upload!) { up(f: \$f) }"}',
              'map': '{"0":["variables.f"]}',
              '0': "it's.txt (3 bytes)",
            },
            contentType: 'multipart/form-data; boundary=abc',
            hasFileUpload: true,
          ).copyWith(
            requestHeaders: {
              'content-type': 'multipart/form-data; boundary=abc',
              'x-client': 'demo',
            },
          );
      final curl = r.curl;
      expect(curl, contains("-F 'map={\"0\":[\"variables.f\"]}'"));
      expect(curl, contains(r"-F '0=@it'\''s.txt'"));
      expect(curl, isNot(contains('boundary=abc')));
      expect(curl, contains("-H 'x-client: demo'"));
      expect(curl, isNot(contains(' -d ')));
    });

    test('quotes in a JSON body are escaped for the shell', () {
      final curl = _gql(body: {'query': "{ search(q: \"it's\") }"}).curl;
      expect(curl, contains(r"it'\''s"));
    });
  });

  final answered = _gql(
    body: {
      'query': _doc,
      'variables': {'password': 'hunter2'},
    },
    response: {
      'data': {'signIn': null},
      'errors': [
        {
          'message': 'Wrong password',
          'path': ['signIn'],
          'extensions': {'code': 'UNAUTHENTICATED'},
        },
      ],
    },
  );

  group('exports', () {
    Map<String, dynamic> export(DioLensExportFormat format) => jsonDecode(
      utf8.decode(
        ExportBuilder.build(
          format,
          [answered],
          const DioLensSettings(),
          DateTime(2026),
        ),
      ),
    ) as Map<String, dynamic>;

    test('HAR has a _graphql field and masks variables', () {
      final har = export(DioLensExportFormat.har);
      final entry = (har['log']['entries'] as List).single as Map;
      expect(entry['_graphql'], {
        'operation': 'mutation SignIn',
        'type': 'mutation',
        'name': 'SignIn',
        'result': 'partial',
        'errors': [
          {
            'message': 'Wrong password',
            'code': 'UNAUTHENTICATED',
            'path': ['signIn'],
          },
        ],
      });
      expect(jsonEncode(har), isNot(contains('hunter2')));
    });

    test('JSON includes graphql and masks variables', () {
      final json = export(DioLensExportFormat.json);
      final r = (json['requests'] as List).single as Map;
      expect(r['graphql'], isA<Map>());
      expect(jsonEncode(json), isNot(contains('hunter2')));
    });
  });

  test('share has the operation, result and errors', () {
    final report = ShareContentBuilder.build(answered, const DioLensSettings());
    expect(report.subject, startsWith('POST mutation SignIn'));
    expect(report.text, contains('Operation: mutation SignIn'));
    expect(report.text, contains('Result: Partial: data with 1 error'));
    expect(
      report.text,
      contains('- [UNAUTHENTICATED] Wrong password (path: signIn)'),
    );
    expect(report.text, isNot(contains('hunter2')));
  });

  test('console masks variables, also in a GET URL, and sums up', () {
    final lines = <String>[];
    final logger = DioLensConsoleLogger(logPrint: (o) => lines.add('$o'));
    final options = RequestOptions(
      path: 'https://api.example.com/graphql',
      method: 'GET',
      queryParameters: {
        'query': '{ me { id } }',
        'variables': '{"token":"t1","id":1}',
      },
      extra: {'gql.operationType': 'query', 'gql.operationName': 'Me'},
    );
    logger.logRequest(options, const DioLensSettings());
    logger.logResponse(
      Response<dynamic>(
        requestOptions: options,
        statusCode: 200,
        data: {
          'data': {'me': null},
          'errors': [
            {
              'message': 'Denied',
              'path': ['me'],
              'extensions': {'code': 'FORBIDDEN'},
            },
          ],
        },
      ),
      const DioLensSettings(),
    );
    final logs = lines.join('\n');
    expect(logs, isNot(contains('t1')));
    expect(logs, contains('· PARTIAL (1 error: FORBIDDEN at me)'));
  });
}
