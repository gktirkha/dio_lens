import 'dart:convert';
import 'dart:math';

import 'package:dio/dio.dart';
import 'package:dio_lens/dio_lens.dart';
import 'package:dio_lens/src/core/enums/request_state.dart';
import 'package:dio_lens/src/core/runtime/dio_lens_runtime.dart';
import 'package:dio_lens/src/core/storage/dio_lens_store.dart';
import 'package:dio_lens/src/features/simulation/data/dio_lens_simulation_store.dart';
import 'package:dio_lens/src/features/simulation/domain/utils/simulation_labels.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/fake_adapter.dart';
import '../helpers/memory_storage.dart';

/// Every simulation case, one test each: behaviors and their options,
/// status, headers, bodies, delays, limits, matching and gating.
const _quiet = DioLensSettings(showBubble: false, showNotification: false);
const _host = 'api.example.com';

Future<void> _drain() =>
    Future<void>.delayed(const Duration(milliseconds: 150));

/// What a call ended with: the response, or the DioException.
typedef Outcome = ({Response<dynamic>? response, DioException? error});

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  tearDown(() => DioLensRuntime.current = null);

  late FakeAdapter adapter;
  late Dio dio;

  /// Sets Dio Lens up with [rules] and a Dio whose real server answers with
  /// [real] (default `200 {"v":41}` with `cache-control`).
  Future<void> setUpWith(
    List<DioLensSimulationRule> rules, {
    DioLensSettings settings = _quiet,
    ResponseBody Function()? real,
    BaseOptions? options,
  }) async {
    DioLens.init(
      navigatorKey: GlobalKey(),
      storage: MemoryStorage(),
      uiMode: DioLensMode.enabled,
      consoleMode: DioLensMode.disabled,
      settings: settings,
      simulations: rules,
    );
    adapter = FakeAdapter(
      (_) async =>
          real?.call() ??
          ResponseBody.fromString(
            '{"v":41}',
            200,
            headers: {
              Headers.contentTypeHeader: [Headers.jsonContentType],
              'cache-control': ['max-age=300'],
              'x-real': ['yes'],
            },
          ),
    );
    dio = Dio(options ?? BaseOptions(baseUrl: 'https://$_host'))
      ..httpClientAdapter = adapter;
    dio.interceptors.add(DioLensInterceptor(dio: dio));
    await DioLensRuntime.current!.simulations.ready;
  }

  Future<Outcome> call(
    String path, {
    String method = 'GET',
    Object? data,
    Options? options,
    CancelToken? cancelToken,
  }) async {
    try {
      final r = await dio.request<dynamic>(
        path,
        data: data,
        options: (options ?? Options()).copyWith(method: method),
        cancelToken: cancelToken,
      );
      return (response: r, error: null);
    } on DioException catch (e) {
      return (response: e.response, error: e);
    }
  }

  DioLensSimulationRule rule({
    String path = '/v1/a',
    String method = 'GET',
    DioLensSimulationBehavior behavior = DioLensSimulationBehavior.httpError,
    int? status,
    DioLensSimulatedBodyType bodyType = DioLensSimulatedBodyType.none,
    String body = '',
    List<DioLensHeaderEdit> headers = const [],
    DioLensSimulationDelay? delay,
    DioLensSimulationLimit limit = const DioLensSimulationLimit(),
    DioLensNetworkFailure failure = DioLensNetworkFailure.connectionTimeout,
    bool waitForTimeout = false,
    DioLensMalformedBody malformed = DioLensMalformedBody.invalidJson,
    bool corrupt = false,
    DioLensSimulationMatch? match,
    bool enabled = true,
    String id = 'r1',
  }) => DioLensSimulationRule(
    id: id,
    name: 'Rule $id',
    enabled: enabled,
    match: match ?? DioLensSimulationMatch.endpoint(method, _host, path),
    behavior: behavior,
    statusCode: status,
    bodyType: bodyType,
    body: body,
    responseHeaders: headers,
    delay: delay,
    limit: limit,
    networkFailure: failure,
    waitForTimeout: waitForTimeout,
    malformedBody: malformed,
    corruptRealResponse: corrupt,
  );

  Future<RequestListLike> lastCaptured() async {
    await _drain();
    final store = DioLensRuntime.current!.store;
    final summary = store.requests.first;
    return (summary: summary, full: (await store.getRequest(summary.id))!);
  }

  // ------------------------------------------------------------ HTTP error

  group('HTTP error', () {
    for (final status in [
      400,
      401,
      403,
      404,
      409,
      422,
      429,
      500,
      502,
      503,
      504,
    ]) {
      test('chip status $status is a badResponse with that code', () async {
        await setUpWith([rule(status: status)]);
        final o = await call('/v1/a');
        expect(o.error?.type, DioExceptionType.badResponse);
        expect(o.response?.statusCode, status);
        expect(o.response?.statusMessage, statusReason(status));
        expect(adapter.requests, isEmpty);
      });
    }

    test('custom status 418', () async {
      await setUpWith([rule(status: 418)]);
      final o = await call('/v1/a');
      expect(o.response?.statusCode, 418);
      expect(o.response?.statusMessage, "I'm a teapot");
    });

    test('no status set defaults to 500', () async {
      await setUpWith([rule()]);
      expect((await call('/v1/a')).response?.statusCode, 500);
    });

    test('no body: empty data, no Content-Type', () async {
      await setUpWith([rule(status: 503)]);
      final o = await call('/v1/a');
      expect(o.response?.data, anyOf(isNull, ''));
      expect(o.response?.headers.value(Headers.contentTypeHeader), isNull);
      expect(o.response?.headers.value(Headers.contentLengthHeader), '0');
    });

    for (final (type, body, contentType, data) in [
      (
        DioLensSimulatedBodyType.json,
        '{"error":"down"}',
        'application/json',
        {'error': 'down'},
      ),
      (DioLensSimulatedBodyType.text, 'down', 'text/plain', 'down'),
      (
        DioLensSimulatedBodyType.html,
        '<h1>Down</h1>',
        'text/html',
        '<h1>Down</h1>',
      ),
    ]) {
      test('${type.name} body with its Content-Type', () async {
        await setUpWith([rule(status: 400, bodyType: type, body: body)]);
        final o = await call('/v1/a');
        expect(o.response?.data, data);
        expect(
          o.response?.headers.value(Headers.contentTypeHeader),
          startsWith(contentType),
        );
        expect(
          o.response?.headers.value(Headers.contentLengthHeader),
          '${utf8.encode(body).length}',
        );
      });
    }

    test('validateStatus decides: an accepted 503 is a success', () async {
      await setUpWith(
        [rule(status: 503)],
        options: BaseOptions(
          baseUrl: 'https://$_host',
          validateStatus: (s) => s != null && s < 600,
        ),
      );
      final o = await call('/v1/a');
      expect(o.error, isNull);
      expect(o.response?.statusCode, 503);
      final c = await lastCaptured();
      expect(c.full.validStatus, isTrue);
    });

    test('request body is drained and never sent', () async {
      await setUpWith([rule(method: 'POST', status: 500)]);
      final o = await call('/v1/a', method: 'POST', data: {'a': 1});
      expect(o.response?.statusCode, 500);
      expect(adapter.requests, isEmpty);
    });
  });

  // ------------------------------------------------------------ Mock response

  group('Mock response', () {
    for (final status in [200, 201, 202]) {
      test('$status with a JSON body is a success', () async {
        await setUpWith([
          rule(
            behavior: DioLensSimulationBehavior.mockResponse,
            status: status,
            bodyType: DioLensSimulatedBodyType.json,
            body: '{"id":42}',
          ),
        ]);
        final o = await call('/v1/a');
        expect(o.error, isNull);
        expect(o.response?.statusCode, status);
        expect(o.response?.data, {'id': 42});
      });
    }

    for (final status in [204, 304]) {
      test('$status sends no body or content headers', () async {
        await setUpWith(
          [
            rule(
              behavior: DioLensSimulationBehavior.mockResponse,
              status: status,
              bodyType: DioLensSimulatedBodyType.json,
              body: '{"ignored":true}',
            ),
          ],
          options: BaseOptions(
            baseUrl: 'https://$_host',
            validateStatus: (s) => s != null && s < 400,
          ),
        );
        final o = await call('/v1/a');
        expect(o.response?.statusCode, status);
        expect(o.response?.data, anyOf(isNull, ''));
        expect(o.response?.headers.value(Headers.contentTypeHeader), isNull);
      });
    }

    test('text and HTML bodies arrive as strings', () async {
      for (final type in [
        DioLensSimulatedBodyType.text,
        DioLensSimulatedBodyType.html,
      ]) {
        await setUpWith([
          rule(
            behavior: DioLensSimulationBehavior.mockResponse,
            status: 200,
            bodyType: type,
            body: 'hello',
          ),
        ]);
        expect((await call('/v1/a')).response?.data, 'hello', reason: '$type');
      }
    });

    test('a 4xx mock is a badResponse', () async {
      await setUpWith([
        rule(
          behavior: DioLensSimulationBehavior.mockResponse,
          status: 404,
          bodyType: DioLensSimulatedBodyType.json,
          body: '{}',
        ),
      ]);
      expect((await call('/v1/a')).error?.type, DioExceptionType.badResponse);
    });

    test('no status set defaults to 200', () async {
      await setUpWith([
        rule(
          behavior: DioLensSimulationBehavior.mockResponse,
          bodyType: DioLensSimulatedBodyType.json,
          body: '{}',
        ),
      ]);
      expect((await call('/v1/a')).response?.statusCode, 200);
    });
  });

  // ------------------------------------------------------------ Network failure

  group('Network failure', () {
    for (final (failure, type) in [
      (
        DioLensNetworkFailure.connectionTimeout,
        DioExceptionType.connectionTimeout,
      ),
      (DioLensNetworkFailure.sendTimeout, DioExceptionType.sendTimeout),
      (DioLensNetworkFailure.receiveTimeout, DioExceptionType.receiveTimeout),
      (DioLensNetworkFailure.connectionError, DioExceptionType.connectionError),
      (DioLensNetworkFailure.badCertificate, DioExceptionType.badCertificate),
      (DioLensNetworkFailure.cancel, DioExceptionType.cancel),
    ]) {
      test('${failure.name} throws $type and is captured failed', () async {
        await setUpWith([
          rule(
            method: 'POST',
            behavior: DioLensSimulationBehavior.networkFailure,
            failure: failure,
          ),
        ]);
        final o = await call('/v1/a', method: 'POST', data: {'x': 1});
        expect(o.error?.type, type);
        expect(o.response, isNull);
        expect(adapter.requests, isEmpty);
        final c = await lastCaptured();
        expect(c.summary.state, RequestState.failed);
        expect(c.full.errorType, type);
        expect(c.summary.simulation?.effect, networkFailureLabel(failure).chip);
      });
    }

    for (final (failure, option) in [
      (DioLensNetworkFailure.connectionTimeout, 'connect'),
      (DioLensNetworkFailure.sendTimeout, 'send'),
      (DioLensNetworkFailure.receiveTimeout, 'receive'),
    ]) {
      test('${failure.name} waits for the $option timeout', () async {
        await setUpWith([
          rule(
            method: 'POST',
            behavior: DioLensSimulationBehavior.networkFailure,
            failure: failure,
            waitForTimeout: true,
          ),
        ]);
        const t = Duration(milliseconds: 250);
        final watch = Stopwatch()..start();
        final o = await call(
          '/v1/a',
          method: 'POST',
          data: {'x': 1},
          options: Options(
            sendTimeout: option == 'send' ? t : null,
            receiveTimeout: option == 'receive' ? t : null,
          ),
        );
        if (option == 'connect') {
          // connectTimeout lives on BaseOptions; without one it fails at once.
          expect(watch.elapsedMilliseconds, lessThan(200));
        } else {
          expect(watch.elapsedMilliseconds, greaterThanOrEqualTo(230));
        }
        expect(o.error, isNotNull);
      });
    }

    test('connection timeout waits for BaseOptions.connectTimeout', () async {
      await setUpWith(
        [
          rule(
            behavior: DioLensSimulationBehavior.networkFailure,
            waitForTimeout: true,
          ),
        ],
        options: BaseOptions(
          baseUrl: 'https://$_host',
          connectTimeout: const Duration(milliseconds: 250),
        ),
      );
      final watch = Stopwatch()..start();
      final o = await call('/v1/a');
      expect(watch.elapsedMilliseconds, greaterThanOrEqualTo(230));
      expect(o.error?.type, DioExceptionType.connectionTimeout);
    });

    test('"fail immediately" ignores the request timeout', () async {
      await setUpWith([
        rule(
          behavior: DioLensSimulationBehavior.networkFailure,
          failure: DioLensNetworkFailure.receiveTimeout,
        ),
      ]);
      final watch = Stopwatch()..start();
      await call(
        '/v1/a',
        options: Options(receiveTimeout: const Duration(seconds: 2)),
      );
      expect(watch.elapsedMilliseconds, lessThan(500));
    });

    test('the app cancelling while waiting cancels the call', () async {
      await setUpWith([
        rule(
          behavior: DioLensSimulationBehavior.networkFailure,
          failure: DioLensNetworkFailure.receiveTimeout,
          waitForTimeout: true,
        ),
      ]);
      final token = CancelToken();
      final pending = call(
        '/v1/a',
        cancelToken: token,
        options: Options(receiveTimeout: const Duration(seconds: 5)),
      );
      await Future<void>.delayed(const Duration(milliseconds: 100));
      token.cancel('user left');
      final o = await pending;
      expect(o.error?.type, DioExceptionType.cancel);
    });
  });

  // ------------------------------------------------------------ Malformed body

  group('Malformed body, made up', () {
    test('invalid JSON fails to parse', () async {
      await setUpWith([
        rule(behavior: DioLensSimulationBehavior.malformedBody, status: 200),
      ]);
      final o = await call('/v1/a');
      expect(o.error, isNotNull);
      expect(adapter.requests, isEmpty);
    });

    test('truncated JSON fails to parse', () async {
      await setUpWith([
        rule(
          behavior: DioLensSimulationBehavior.malformedBody,
          malformed: DioLensMalformedBody.truncated,
          status: 200,
        ),
      ]);
      expect((await call('/v1/a')).error, isNotNull);
    });

    test('empty body arrives as no data', () async {
      await setUpWith([
        rule(
          behavior: DioLensSimulationBehavior.malformedBody,
          malformed: DioLensMalformedBody.empty,
          status: 200,
        ),
      ]);
      final o = await call('/v1/a');
      expect(o.error, isNull);
      expect(o.response?.data, anyOf(isNull, ''));
      expect(o.response?.headers.value(Headers.contentLengthHeader), '0');
    });

    test('HTML instead of JSON arrives as a string', () async {
      await setUpWith([
        rule(
          behavior: DioLensSimulationBehavior.malformedBody,
          malformed: DioLensMalformedBody.html,
          status: 200,
        ),
      ]);
      final o = await call('/v1/a');
      expect(o.response?.data, isA<String>());
      expect(o.response?.data, contains('<html>'));
      expect(
        o.response?.headers.value(Headers.contentTypeHeader),
        startsWith('text/html'),
      );
    });

    test('with an error status, the error path gets the broken body', () async {
      await setUpWith([
        rule(
          behavior: DioLensSimulationBehavior.malformedBody,
          malformed: DioLensMalformedBody.html,
          status: 500,
        ),
      ]);
      final o = await call('/v1/a');
      expect(o.error?.type, DioExceptionType.badResponse);
      expect(o.response?.statusCode, 500);
      expect(o.response?.data, contains('502 Bad Gateway'));
    });
  });

  group('Malformed body, corrupting the real response', () {
    test('invalid JSON: the real body with a broken end', () async {
      await setUpWith([
        rule(behavior: DioLensSimulationBehavior.malformedBody, corrupt: true),
      ]);
      final o = await call('/v1/a');
      expect(adapter.requests, hasLength(1));
      expect(o.error, isNotNull);
    });

    test('truncated: half of the real body', () async {
      await setUpWith(
        [
          rule(
            behavior: DioLensSimulationBehavior.malformedBody,
            malformed: DioLensMalformedBody.truncated,
            corrupt: true,
          ),
        ],
        real: () => ResponseBody.fromString(
          'abcdefgh',
          200,
          headers: {
            Headers.contentTypeHeader: ['text/plain'],
          },
        ),
      );
      final o = await call('/v1/a');
      expect(o.response?.data, 'abcd');
      expect(o.response?.headers.value(Headers.contentLengthHeader), '4');
    });

    test('empty: nothing of the real body', () async {
      await setUpWith([
        rule(
          behavior: DioLensSimulationBehavior.malformedBody,
          malformed: DioLensMalformedBody.empty,
          corrupt: true,
        ),
      ]);
      final o = await call('/v1/a');
      expect(adapter.requests, hasLength(1));
      expect(o.response?.data, anyOf(isNull, ''));
    });

    test('HTML: replaces the body and its Content-Type', () async {
      await setUpWith([
        rule(
          behavior: DioLensSimulationBehavior.malformedBody,
          malformed: DioLensMalformedBody.html,
          corrupt: true,
        ),
      ]);
      final o = await call('/v1/a');
      expect(o.response?.data, contains('<html>'));
      expect(
        o.response?.headers.value(Headers.contentTypeHeader),
        startsWith('text/html'),
      );
      expect(o.response?.headers.value('x-real'), 'yes', reason: 'kept');
    });

    test('keep real status, or override it', () async {
      await setUpWith([
        rule(
          behavior: DioLensSimulationBehavior.malformedBody,
          malformed: DioLensMalformedBody.empty,
          corrupt: true,
        ),
      ], real: () => ResponseBody.fromString('{}', 201));
      expect((await call('/v1/a')).response?.statusCode, 201);

      await setUpWith([
        rule(
          behavior: DioLensSimulationBehavior.malformedBody,
          malformed: DioLensMalformedBody.empty,
          corrupt: true,
          status: 502,
        ),
      ]);
      expect((await call('/v1/a')).response?.statusCode, 502);
    });
  });

  // ------------------------------------------------------------ Real response

  group('Real response', () {
    test('a replay is marked only by a rule that fires on it', () async {
      await setUpWith([
        rule(
          behavior: DioLensSimulationBehavior.realResponse,
          headers: const [DioLensHeaderEdit(name: 'X-Sim', value: '1')],
        ),
      ]);
      await call('/v1/a');
      final first = await lastCaptured();
      expect(first.summary.simulation, isNotNull);

      final runtime = DioLensRuntime.current!;
      runtime.simulations.setEnabled('r1', false);
      await runtime.replayer.replay(first.full);
      final off = await lastCaptured();
      expect(off.summary.id, isNot(first.summary.id));
      expect(off.summary.simulation, isNull);
      expect(off.full.simulation, isNull);

      runtime.simulations.setEnabled('r1', true);
      await runtime.replayer.replay(first.full);
      final on = await lastCaptured();
      expect(on.summary.id, isNot(off.summary.id));
      expect(on.summary.simulation?.ruleId, 'r1');
    });

    test(
      'keep real status: body, status and headers untouched, only late',
      () async {
        await setUpWith([
          rule(
            behavior: DioLensSimulationBehavior.realResponse,
            delay: const DioLensSimulationDelay.fixed(
              Duration(milliseconds: 200),
            ),
          ),
        ]);
        final watch = Stopwatch()..start();
        final o = await call('/v1/a');
        expect(watch.elapsedMilliseconds, greaterThanOrEqualTo(190));
        expect(adapter.requests, hasLength(1));
        expect(o.response?.statusCode, 200);
        expect(o.response?.data, {'v': 41});
        expect(o.response?.headers.value('cache-control'), 'max-age=300');
        final c = await lastCaptured();
        expect(c.summary.simulation?.effect, '+0.2 s');
      },
    );

    test('status override keeps the real body', () async {
      await setUpWith([
        rule(behavior: DioLensSimulationBehavior.realResponse, status: 500),
      ]);
      final o = await call('/v1/a');
      expect(o.error?.type, DioExceptionType.badResponse);
      expect(o.response?.statusCode, 500);
      expect(o.response?.data, {'v': 41});
    });

    test('a 304 override on a real call', () async {
      await setUpWith(
        [rule(behavior: DioLensSimulationBehavior.realResponse, status: 304)],
        options: BaseOptions(
          baseUrl: 'https://$_host',
          validateStatus: (s) => s != null && s < 400,
        ),
      );
      expect((await call('/v1/a')).response?.statusCode, 304);
    });
  });

  // ------------------------------------------------------------ Response headers

  group('Response headers', () {
    final cases =
        <(String, List<DioLensHeaderEdit>, Map<String, List<String>?>)>[
          (
            'set adds a header',
            const [DioLensHeaderEdit(name: 'Retry-After', value: '30')],
            {
              'retry-after': ['30'],
            },
          ),
          (
            'set replaces every value',
            const [DioLensHeaderEdit(name: 'Cache-Control', value: 'no-store')],
            {
              'cache-control': ['no-store'],
            },
          ),
          (
            'add keeps the existing value',
            const [
              DioLensHeaderEdit(
                name: 'Cache-Control',
                op: DioLensHeaderOp.add,
                value: 'private',
              ),
            ],
            {
              'cache-control': ['max-age=300', 'private'],
            },
          ),
          (
            'remove drops it',
            const [
              DioLensHeaderEdit(
                name: 'Cache-Control',
                op: DioLensHeaderOp.remove,
              ),
            ],
            {'cache-control': null},
          ),
          (
            'names are case-insensitive',
            const [
              DioLensHeaderEdit(name: 'X-REAL', op: DioLensHeaderOp.remove),
            ],
            {'x-real': null},
          ),
          (
            'disabled edits are skipped',
            const [
              DioLensHeaderEdit(
                name: 'Cache-Control',
                op: DioLensHeaderOp.remove,
                enabled: false,
              ),
            ],
            {
              'cache-control': ['max-age=300'],
            },
          ),
          (
            'edits apply in order',
            const [
              DioLensHeaderEdit(name: 'A', value: '1'),
              DioLensHeaderEdit(name: 'A', op: DioLensHeaderOp.add, value: '2'),
              DioLensHeaderEdit(name: 'B', value: 'x'),
              DioLensHeaderEdit(name: 'B', op: DioLensHeaderOp.remove),
            ],
            {
              'a': ['1', '2'],
              'b': null,
            },
          ),
        ];
    for (final (name, edits, expected) in cases) {
      test('on a real response: $name', () async {
        await setUpWith([
          rule(
            behavior: DioLensSimulationBehavior.realResponse,
            headers: edits,
          ),
        ]);
        final headers = (await call('/v1/a')).response!.headers;
        expected.forEach((k, v) => expect(headers[k], v, reason: k));
      });
    }

    test('on a made-up response: start empty, plus the overrides', () async {
      await setUpWith([
        rule(
          status: 401,
          bodyType: DioLensSimulatedBodyType.json,
          body: '{}',
          headers: const [
            DioLensHeaderEdit(
              name: 'WWW-Authenticate',
              value: 'Bearer realm="api"',
            ),
            DioLensHeaderEdit(name: 'Content-Type', value: 'text/plain'),
          ],
        ),
      ]);
      final h = (await call('/v1/a')).response!.headers;
      expect(h.value('www-authenticate'), 'Bearer realm="api"');
      expect(h.value('content-type'), 'text/plain', reason: 'overrides auto');
      expect(h['cache-control'], isNull, reason: 'nothing from the server');
    });

    test('header changes are recorded on the captured request', () async {
      await setUpWith([
        rule(
          status: 503,
          headers: const [
            DioLensHeaderEdit(name: 'Retry-After', value: '30'),
            DioLensHeaderEdit(name: 'X-A', op: DioLensHeaderOp.remove),
          ],
        ),
      ]);
      await call('/v1/a');
      final c = await lastCaptured();
      expect(c.full.simulation?.headerChanges, ['+ Retry-After: 30', '− X-A']);
      expect(c.full.responseHeaders['retry-after'], '30');
    });
  });

  // ------------------------------------------------------------ Delay

  group('Delay', () {
    test('applies to made-up responses too', () async {
      await setUpWith([
        rule(
          status: 500,
          delay: const DioLensSimulationDelay.fixed(
            Duration(milliseconds: 200),
          ),
        ),
      ]);
      final watch = Stopwatch()..start();
      await call('/v1/a');
      expect(watch.elapsedMilliseconds, greaterThanOrEqualTo(190));
    });

    test('a range waits between min and max', () async {
      await setUpWith([
        rule(
          status: 500,
          delay: const DioLensSimulationDelay(
            min: Duration(milliseconds: 150),
            max: Duration(milliseconds: 300),
          ),
        ),
      ]);
      for (var i = 0; i < 3; i++) {
        final watch = Stopwatch()..start();
        await call('/v1/a');
        expect(watch.elapsedMilliseconds, inInclusiveRange(140, 450));
      }
    });

    test('cancelling during the delay cancels the call', () async {
      await setUpWith([
        rule(
          status: 500,
          delay: const DioLensSimulationDelay.fixed(Duration(seconds: 5)),
        ),
      ]);
      final token = CancelToken();
      final pending = call('/v1/a', cancelToken: token);
      await Future<void>.delayed(const Duration(milliseconds: 100));
      token.cancel();
      expect((await pending).error?.type, DioExceptionType.cancel);
    });
  });

  // ------------------------------------------------------------ Apply

  group('Apply', () {
    test('always fires on every request', () async {
      await setUpWith([rule(status: 500)]);
      for (var i = 0; i < 5; i++) {
        expect((await call('/v1/a')).response?.statusCode, 500);
      }
      expect(DioLensRuntime.current!.simulations.ruleById('r1')!.hits, 5);
    });

    test(
      'next N: N fakes, then real calls; turning it on again restarts',
      () async {
        await setUpWith([
          rule(status: 500, limit: const DioLensSimulationLimit.next(3)),
        ]);
        final codes = [
          for (var i = 0; i < 4; i++)
            (await call('/v1/a')).response?.statusCode,
        ];
        expect(codes, [500, 500, 500, 200]);
        final simulations = DioLensRuntime.current!.simulations;
        expect(simulations.ruleById('r1')!.enabled, isFalse);
        simulations.setEnabled('r1', true);
        expect(simulations.ruleById('r1')!.limit.remaining, 3);
        expect((await call('/v1/a')).response?.statusCode, 500);
      },
    );

    test('percent: only some requests, counted only when they fire', () {
      final store = DioLensSimulationStore(
        store: DioLensStore(
          storage: MemoryStorage.new,
          initialSettings: _quiet,
        ),
        allowed: () => true,
        random: Random(7),
      );
      return store.ready.then((_) {
        store.save(
          rule(status: 500, limit: const DioLensSimulationLimit.percent(30)),
        );
        final uri = Uri.parse('https://$_host/v1/a');
        var fired = 0;
        for (var i = 0; i < 1000; i++) {
          if (store.take('GET', uri) != null) fired++;
        }
        expect(fired, inInclusiveRange(240, 360));
        expect(store.ruleById('r1')!.hits, fired);
      });
    });

    test('100% always fires', () async {
      await setUpWith([
        rule(status: 500, limit: const DioLensSimulationLimit.percent(100)),
      ]);
      for (var i = 0; i < 5; i++) {
        expect((await call('/v1/a')).response?.statusCode, 500);
      }
    });
  });

  // ------------------------------------------------------------ Matching

  group('Matching', () {
    final base = Uri.parse('https://$_host/v1/users/42?page=2');

    test('this request: method, host, path and exact query', () {
      final m = DioLensSimulationMatch.request(
        'GET',
        _host,
        '/v1/users/42',
        query: 'page=2',
      );
      expect(m.matches('GET', base), isTrue);
      expect(m.matches('GET', base.replace(query: 'page=3')), isFalse);
      expect(m.matches('GET', base.replace(query: '')), isFalse);
      expect(m.matches('POST', base), isFalse);
    });

    test('this endpoint: any query', () {
      final m = DioLensSimulationMatch.endpoint('GET', _host, '/v1/users/42');
      expect(m.matches('GET', base), isTrue);
      expect(m.matches('GET', base.replace(query: '')), isTrue);
      expect(m.matches('GET', base.replace(path: '/v1/users/43')), isFalse);
    });

    test('this path, any method', () {
      const m = DioLensSimulationMatch(host: _host, path: '/v1/users/42');
      for (final method in ['GET', 'POST', 'PUT', 'PATCH', 'DELETE', 'QUERY']) {
        expect(m.matches(method, base), isTrue, reason: method);
      }
    });

    test('whole host: every path and method, not other hosts', () {
      final m = DioLensSimulationMatch.host(_host);
      expect(m.matches('DELETE', Uri.parse('https://$_host/x/y/z')), isTrue);
      expect(m.matches('GET', Uri.parse('https://$_host')), isTrue);
      expect(
        m.matches('GET', Uri.parse('https://other.example.com/')),
        isFalse,
      );
    });

    test('hosts and methods are case-insensitive', () {
      final m = DioLensSimulationMatch.endpoint('get', 'API.Example.com', '/a');
      expect(m.matches('GET', Uri.parse('https://api.example.com/a')), isTrue);
    });

    test('* matches exactly one segment', () {
      final m = DioLensSimulationMatch.endpoint('GET', _host, '/v1/users/*');
      expect(m.matches('GET', base), isTrue);
      expect(
        m.matches('GET', base.replace(path: '/v1/users/42/orders')),
        isFalse,
      );
      expect(m.matches('GET', base.replace(path: '/v1/users')), isFalse);
    });

    test('IDs as wildcards: numbers and UUIDs, not words', () {
      expect(DioLensSimulationMatch.wildcardIds('/v1/users/42'), '/v1/users/*');
      expect(
        DioLensSimulationMatch.wildcardIds(
          '/v1/a/3F2A1B2C-1111-2222-3333-444455556666/b',
        ),
        '/v1/a/*/b',
      );
      expect(DioLensSimulationMatch.wildcardIds('/v1/me'), '/v1/me');
      expect(DioLensSimulationMatch.wildcardIds('/v2/abc123'), '/v2/abc123');
    });

    test('overlap: shared requests, or none', () {
      final a = DioLensSimulationMatch.endpoint('GET', _host, '/v1/users/*');
      final b = DioLensSimulationMatch.endpoint('GET', _host, '/v1/users/42');
      final c = DioLensSimulationMatch.endpoint('POST', _host, '/v1/users/42');
      final d = DioLensSimulationMatch.host('other.example.com');
      expect(a.overlaps(b), isTrue);
      expect(b.overlaps(c), isFalse);
      expect(DioLensSimulationMatch.host(_host).overlaps(c), isTrue);
      expect(a.overlaps(d), isFalse);
    });

    test('priority: request > endpoint > pattern > any method > host', () {
      final ranked = [
        DioLensSimulationMatch.request(
          'GET',
          _host,
          '/v1/users/42',
          query: 'p',
        ),
        DioLensSimulationMatch.endpoint('GET', _host, '/v1/users/42'),
        DioLensSimulationMatch.endpoint('GET', _host, '/v1/users/*'),
        const DioLensSimulationMatch(host: _host, path: '/v1/users/*'),
        DioLensSimulationMatch.host(_host),
      ].map((m) => m.specificity).toList();
      expect(ranked, orderedEquals([...ranked]..sort((a, b) => b - a)));
      expect(ranked.toSet(), hasLength(ranked.length));
    });

    test('equally specific: the newest rule wins', () async {
      await setUpWith([
        rule(status: 501, id: 'old').copyWith(createdAt: DateTime(2026)),
        rule(status: 502, id: 'new').copyWith(createdAt: DateTime(2027)),
      ]);
      expect((await call('/v1/a')).response?.statusCode, 502);
    });

    test('a disabled rule never fires; the next match does', () async {
      await setUpWith([
        rule(status: 503, id: 'off', enabled: false),
        DioLensSimulationRule.httpError(
          id: 'host',
          match: DioLensSimulationMatch.host(_host),
          statusCode: 502,
        ),
      ]);
      expect((await call('/v1/a')).response?.statusCode, 502);
    });
  });

  // ------------------------------------------------------------ Switches

  group('Switches and gating', () {
    test('pause then resume', () async {
      await setUpWith([rule(status: 500)]);
      await DioLens.pauseSimulations(true);
      expect((await call('/v1/a')).response?.statusCode, 200);
      await DioLens.pauseSimulations(false);
      expect((await call('/v1/a')).response?.statusCode, 500);
    });

    test('rules added and removed at runtime apply at once', () async {
      await setUpWith(const []);
      expect((await call('/v1/a')).response?.statusCode, 200);
      await DioLens.addSimulation(rule(status: 418));
      expect((await call('/v1/a')).response?.statusCode, 418);
      await DioLens.setSimulationEnabled('r1', false);
      expect((await call('/v1/a')).response?.statusCode, 200);
      await DioLens.setSimulationEnabled('r1', true);
      await DioLens.removeSimulation('r1');
      expect((await call('/v1/a')).response?.statusCode, 200);
    });

    test('allowed in debug only by default (tests run in debug)', () async {
      await setUpWith([rule(status: 500)]);
      expect(DioLensRuntime.current!.isSimulationAllowed, isTrue);
      expect((await call('/v1/a')).response?.statusCode, 500);
    });

    test('UI mode off: no simulation even if allowed', () async {
      DioLens.init(
        navigatorKey: GlobalKey(),
        storage: MemoryStorage(),
        uiMode: DioLensMode.disabled,
        consoleMode: DioLensMode.disabled,
        settings: _quiet.copyWith(allowSimulation: DioLensMode.enabled),
        simulations: [rule(status: 500)],
      );
      adapter = FakeAdapter();
      dio = Dio(BaseOptions(baseUrl: 'https://$_host'))
        ..httpClientAdapter = adapter;
      dio.interceptors.add(DioLensInterceptor(dio: dio));
      expect(DioLensRuntime.current!.isSimulationAllowed, isFalse);
      expect((await call('/v1/a')).response?.statusCode, 200);
    });

    test(
      'allowSimulation is code only: settings can never change it',
      () async {
        await setUpWith([
          rule(status: 500),
        ], settings: _quiet.copyWith(allowSimulation: DioLensMode.disabled));
        await DioLens.updateSettings(
          DioLens.settings.value.copyWith(allowSimulation: DioLensMode.enabled),
        );
        expect(DioLens.settings.value.isSimulationAllowed, isFalse);
        expect((await call('/v1/a')).response?.statusCode, 200);
      },
    );

    test(
      'without the Dio passed to the interceptor, nothing is simulated',
      () async {
        await setUpWith([rule(status: 500)]);
        final plain = Dio(BaseOptions(baseUrl: 'https://$_host'))
          ..httpClientAdapter = FakeAdapter();
        plain.interceptors.add(DioLensInterceptor());
        final r = await plain.get<dynamic>('/v1/a');
        expect(r.statusCode, 200);
      },
    );

    test('console logs prefix simulated calls', () async {
      final logs = <String>[];
      DioLens.init(
        navigatorKey: GlobalKey(),
        storage: MemoryStorage(),
        uiMode: DioLensMode.enabled,
        consoleMode: DioLensMode.enabled,
        settings: _quiet,
        simulations: [rule(status: 503)],
      );
      final d = Dio(BaseOptions(baseUrl: 'https://$_host'))
        ..httpClientAdapter = FakeAdapter();
      d.interceptors.add(
        DioLensInterceptor(dio: d, logPrint: (o) => logs.add('$o')),
      );
      await DioLensRuntime.current!.simulations.ready;
      await d
          .get<dynamic>('/v1/a')
          .catchError(
            (Object _) => Response<dynamic>(requestOptions: RequestOptions()),
          );
      expect(logs.join('\n'), contains('[simulated: Rule r1]'));
    });
  });
}

typedef RequestListLike = ({dynamic summary, dynamic full});
