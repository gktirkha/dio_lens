import 'package:dio/dio.dart';
import 'package:dio_lens/dio_lens.dart';
import 'package:dio_lens/src/features/console/data/dio_lens_console_logger.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  RequestOptions request() => RequestOptions(
    path: '/v1/items',
    baseUrl: 'https://api.example.com',
    method: 'POST',
    headers: {'authorization': 'secret', 'accept': 'application/json'},
    queryParameters: {'page': 1, 'token': 'secret'},
    data: {'name': 'Item', 'password': 'secret'},
    extra: {'app': 'test'},
  );

  List<String> capture({
    required bool showState,
    DioLensSettings settings = const DioLensSettings(),
  }) {
    final lines = <String>[];
    final logger = DioLensConsoleLogger(
      settings: DioLensConsoleSettings(showStateInHeader: showState),
      logPrint: (Object line) => lines.add(line.toString()),
    );
    final options = request();
    final responseHeaders = Headers.fromMap({
      'content-type': ['application/json'],
    });

    logger.logRequest(options, settings);
    logger.logResponse(
      Response<dynamic>(
        requestOptions: options,
        statusCode: 201,
        headers: responseHeaders,
        data: {'ok': true},
      ),
      settings,
    );
    logger.logError(
      DioException(
        requestOptions: options,
        response: Response<dynamic>(
          requestOptions: options,
          statusCode: 500,
          headers: responseHeaders,
          data: {'message': 'failed'},
        ),
        type: DioExceptionType.badResponse,
        message: 'failed',
      ),
      settings,
    );
    return lines;
  }

  test('prefixes every section header with the state', () {
    final logs = capture(showState: true).join('\n');

    expect(logs, contains('[REQUEST] ║ POST'));
    expect(logs, contains('[REQUEST] ║ Query Parameters'));
    expect(logs, contains('[REQUEST] ║ Headers'));
    expect(logs, contains('[REQUEST] ║ Extras'));
    expect(logs, contains('[REQUEST] ║ Request Body'));
    expect(logs, contains('[RESPONSE] ║ POST'));
    expect(logs, contains('[RESPONSE] ║ Headers'));
    expect(logs, contains('[RESPONSE] ║ Body'));
    expect(logs, contains('[ERROR] ║ DioError'));
    expect(logs, contains('[ERROR] ║ Response Headers'));
  });

  test('omits state labels from every section header', () {
    final logs = capture(showState: false).join('\n');

    expect(logs, isNot(contains('[REQUEST]')));
    expect(logs, isNot(contains('[RESPONSE]')));
    expect(logs, isNot(contains('[ERROR]')));
    expect(logs, contains('Query Parameters'));
    expect(logs, contains('Request Body'));
    expect(logs, contains('Response Headers'));
  });

  test('masks secrets when console is a redaction target', () {
    for (final targets in [
      <DioLensRedactionTarget>{},
      {DioLensRedactionTarget.console},
      {DioLensRedactionTarget.ui, DioLensRedactionTarget.external},
      DioLensSettings.allRedactionTargets,
    ]) {
      final masked = targets.contains(DioLensRedactionTarget.console);
      final logs = capture(
        showState: true,
        settings: DioLensSettings(redactionTargets: targets),
      ).join('\n');
      expect(logs.contains('secret'), !masked, reason: '$targets');
      expect(logs.contains('[REDACTED]'), masked, reason: '$targets');
    }
  });

  group('GraphQL', () {
    const document = '''query Users(\$first: Int) {
              users(first: \$first) {
                id
              }
            }''';

    List<String> log({Object? data, Map<String, dynamic> extra = const {}}) {
      final lines = <String>[];
      final logger = DioLensConsoleLogger(
        logPrint: (Object line) => lines.add(line.toString()),
      );
      final options = RequestOptions(
        path: '/graphql',
        baseUrl: 'https://api.example.com',
        method: 'POST',
        data: {
          'query': document,
          'operationName': 'Users',
          'variables': {'first': 15, 'password': 'secret'},
        },
        extra: extra,
      );
      const settings = DioLensSettings(
        redactionTargets: {DioLensRedactionTarget.console},
      );
      logger.logRequest(options, settings);
      logger.logResponse(
        Response<dynamic>(
          requestOptions: options,
          statusCode: 200,
          data:
              data ??
              {
                'data': {
                  'users': [
                    {
                      'id': 'u1',
                      'page': {'next': true, 'cursor': 'u1'},
                    },
                  ],
                },
              },
        ),
        settings,
      );
      return lines;
    }

    test('prints the operation, variables and document inside the box', () {
      final lines = log(
        extra: {
          'gql.operationName': 'Users',
          'gql.operationType': 'query',
          'gql.retries': 1,
          'gql.keys': Object(),
          'api': 'demo',
        },
      );
      final logs = lines.join('\n');
      expect(logs, contains('[REQUEST] ║ POST ║ query Users ║ retry #1'));
      expect(logs, contains('[RESPONSE] ║ POST ║ query Users ║ Status: 200'));
      expect(logs, contains('╟ operation: query Users'));
      expect(
        logs,
        contains('╟ variables: {"first":15,"password":"[REDACTED]"}'),
      );
      expect(logs, contains('╟ api: demo'));
      expect(logs, isNot(contains('gql.')));
      expect(logs, isNot(contains('Request Body')));
      expect(
        lines,
        containsAll([
          '║ query Users(\$first: Int) {',
          '║   users(first: \$first) {',
          '║ }',
        ]),
      );
      for (final line in lines.where((l) => l.isNotEmpty)) {
        expect(line, matches(RegExp('^[║╔╟╚]')), reason: line);
      }
    });

    test('recognises a GraphQL body without dio_graphql', () {
      final logs = log().join('\n');
      expect(logs, contains('[REQUEST] ║ POST ║ query Users '));
      expect(logs, contains('╟ operation: query Users'));
    });

    test('nested response maps close once and print as JSON', () {
      final lines = log();
      expect(lines.where((l) => l.trim() == '║'), isNotEmpty);
      final body = lines.skipWhile((l) => !l.contains('Body')).join('\n');
      expect(body, contains('"page": {"next":true,"cursor":"u1"}'));
      final opens = '{'.allMatches(body).length;
      final closes = '}'.allMatches(body).length;
      expect(closes, opens);
    });

    test('lists GraphQL errors before the body', () {
      final logs = log(
        data: {
          'data': null,
          'errors': [
            {
              'message': 'Not signed in',
              'path': ['me'],
              'locations': [
                {'line': 2, 'column': 3},
              ],
              'extensions': {'code': 'UNAUTHENTICATED'},
            },
          ],
        },
      ).join('\n');
      expect(logs, contains('[RESPONSE] ║ GraphQL errors · 1'));
      expect(logs, contains('╟ [UNAUTHENTICATED] Not signed in'));
      expect(logs, contains('║   path: me  at 2:3'));
      expect(
        logs.indexOf('GraphQL errors'),
        lessThan(logs.indexOf('[RESPONSE] ║ Body')),
      );
    });
  });
}
