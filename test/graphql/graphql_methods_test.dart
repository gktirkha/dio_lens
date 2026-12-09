import 'package:dio_lens/dio_lens.dart';
import 'package:dio_lens/src/core/utils/http_methods.dart';
import 'package:dio_lens/src/features/graphql/domain/entities/graphql_info_entity.dart';
import 'package:dio_lens/src/features/graphql/domain/entities/graphql_result.dart';
import 'package:dio_lens/src/features/graphql/domain/utils/graphql_detector.dart';
import 'package:dio_lens/src/features/request_detail/domain/entities/request_detail_entity.dart';
import 'package:dio_lens/src/features/request_home/presentation/widgets/request_home_header.dart';
import 'package:dio_lens/src/features/settings/domain/utils/request_redactor.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/entities.dart';

const _url = 'https://api.example.com/graphql';
const _echo = 'mutation Echo { echo }';

GraphQLInfoEntity? _detect({Object? body, String url = _url}) =>
    GraphQLDetector.detect(
      extra: const {},
      uri: Uri.parse(url),
      body: body,
      contentType: body == null ? null : 'application/json',
    );

RequestDetailEntity _gql({
  required String method,
  Object? body,
  String url = _url,
  Object? response,
}) =>
    request(
      'm1',
      method: method,
      url: url,
      requestBody: body,
      requestContentType: body == null ? null : 'application/json',
      responseBody: response,
      responseContentType: 'application/json',
    ).copyWith(
      graphql: _detect(body: body, url: url),
    );

void main() {
  // GraphQL over HTTP requires only POST; dio_graphql 1.6.0 sends any method
  // with the operation in the URL or the body. Detection reads the shape, so
  // the method never matters.
  group('detection with any method', () {
    test('a body is read whatever the method', () {
      final info = _detect(body: {'query': _echo});
      expect(info?.type, 'mutation');
      expect(info?.name, 'Echo');
      expect(_detect(body: '{"query":"{ echo }"}')?.type, 'query');
    });

    test('with no body the URL is read, even for a mutation', () {
      final url = Uri.parse(_url)
          .replace(queryParameters: {'query': _echo, 'operationName': 'Echo'});
      final info = _detect(url: '$url');
      expect(info?.type, 'mutation');
      expect(info?.name, 'Echo');
    });

    for (final method in httpMethods) {
      test('$method requests are GraphQL', () {
        final inUrl = Uri.parse(_url)
            .replace(queryParameters: {'query': '{ echo }'});
        expect(_gql(method: method, body: {'query': _echo}).graphql, isNotNull);
        expect(_gql(method: method, url: '$inUrl').graphql, isNotNull);
      });
    }
  });

  group('HEAD responses', () {
    test('an empty body is "no body", not a broken answer', () {
      final head = GraphQLResult.read('', method: 'head');
      expect(head?.status, GraphQLStatus.none);
      expect(head?.headResponse, isTrue);
      expect(head?.summary, 'No body: a HEAD response never has one');
      expect(GraphQLResult.read(null, method: 'HEAD')?.headResponse, isTrue);
    });

    test('from dio_graphql it is still a failure: dio_graphql throws', () {
      final head = GraphQLResult.read('', method: 'HEAD', fromDioGraphql: true);
      expect(head?.status, GraphQLStatus.invalid);
      expect(head?.summary, endsWith('so dio_graphql throws'));
      final url = Uri.parse(_url)
          .replace(queryParameters: {'query': '{ echo }'});
      final fromPackage = _gql(method: 'HEAD', url: '$url', response: '')
          .copyWith(
            graphql: const GraphQLInfoEntity(
              type: 'query',
              source: GraphQLSource.dioGraphql,
            ),
          );
      expect(fromPackage.graphqlFailed(), isTrue);
    });

    test('other methods with an empty body are still not GraphQL', () {
      expect(
        GraphQLResult.read('', method: 'GET')?.status,
        GraphQLStatus.invalid,
      );
      expect(GraphQLResult.read('')?.status, GraphQLStatus.invalid);
    });

    test('a HEAD request is not marked failed', () {
      final url = Uri.parse(_url)
          .replace(queryParameters: {'query': '{ echo }'});
      final head = _gql(method: 'HEAD', url: '$url', response: '');
      expect(head.graphqlResult?.headResponse, isTrue);
      expect(head.graphqlFailed(), isFalse);
      expect(
        _gql(method: 'GET', url: '$url', response: '').graphqlFailed(),
        isTrue,
      );
    });
  });

  group('cURL', () {
    test('HEAD uses -I, which does not wait for a body', () {
      final r = _gql(method: 'HEAD', url: '$_url?query=%7B%20echo%20%7D');
      expect(r.curl, startsWith("curl -I '$_url?query="));
    });

    test('a GET with a body sends it', () {
      final curl = _gql(method: 'GET', body: {'query': '{ echo }'}).curl;
      expect(curl, startsWith("curl -X GET '$_url'"));
      expect(curl, contains("-d '{\"query\":\"{ echo }\"}'"));
    });

    test('a POST in the URL has no -d', () {
      final curl = _gql(
        method: 'POST',
        url: '$_url?query=%7B%20echo%20%7D',
      ).curl;
      expect(curl, startsWith('curl -X POST'));
      expect(curl, isNot(contains('-d ')));
    });
  });

  group('redaction', () {
    const settings = DioLensSettings();
    const vars = '{"input":{"password":"hunter2"}}';

    test('variables in the body of a PUT are masked', () {
      final put = _gql(
        method: 'PUT',
        body: {
          'query': _echo,
          'variables': {
            'input': {'password': 'hunter2'},
          },
        },
      );
      final masked = RequestRedactor.redact(put, settings);
      expect('${masked.requestBody}', isNot(contains('hunter2')));
      expect('${masked.requestBody}', contains(RequestRedactor.mask));
    });

    test('variables in the URL of a POST are masked', () {
      final url = Uri.parse(_url)
          .replace(queryParameters: {'query': _echo, 'variables': vars});
      final masked = RequestRedactor.redact(
        _gql(method: 'POST', url: '$url'),
        settings,
      );
      expect(
        masked.uri.queryParameters['variables'],
        isNot(contains('hunter2')),
      );
      expect(masked.uri.queryParameters['query'], _echo);
    });
  });

  test('filters and editors offer every method', () {
    expect(httpMethods, [
      'GET',
      'POST',
      'PUT',
      'PATCH',
      'DELETE',
      'QUERY',
      'HEAD',
      'OPTIONS',
    ]);
    expect(RequestHomeHeader.filterMethods, httpMethods);
  });
}
