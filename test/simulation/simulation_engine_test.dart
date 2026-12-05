import 'package:dio/dio.dart';
import 'package:dio_lens/dio_lens.dart';
import 'package:dio_lens/src/core/enums/request_state.dart';
import 'package:dio_lens/src/core/runtime/dio_lens_runtime.dart';
import 'package:dio_lens/src/features/simulation/data/dio_lens_simulation_adapter.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/fake_adapter.dart';
import '../helpers/memory_storage.dart';

const _quiet = DioLensSettings(showBubble: false, showNotification: false);
const _host = 'api.example.com';

Future<void> drain() => Future<void>.delayed(const Duration(milliseconds: 150));

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  tearDown(() => DioLensRuntime.current = null);

  late FakeAdapter adapter;
  late Dio dio;
  late MemoryStorage storage;

  Future<void> setUp0({
    List<DioLensSimulationRule> rules = const [],
    DioLensSettings settings = _quiet,
    FakeAdapter? fake,
  }) async {
    storage = MemoryStorage();
    DioLens.init(
      navigatorKey: GlobalKey(),
      storage: storage,
      uiMode: DioLensMode.enabled,
      consoleMode: DioLensMode.disabled,
      settings: settings,
      simulations: rules,
    );
    adapter = fake ?? FakeAdapter();
    dio = Dio(BaseOptions(baseUrl: 'https://$_host'))
      ..httpClientAdapter = adapter;
    dio.interceptors.add(DioLensInterceptor(dio: dio));
    await DioLensRuntime.current!.simulations.ready;
  }

  DioLensSimulationRule rule(
    String path, {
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
    String id = 'r1',
  }) => DioLensSimulationRule(
    id: id,
    name: 'Rule $id',
    match: DioLensSimulationMatch.endpoint(method, _host, path),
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

  Future<RequestDetailLike> captured() async {
    await drain();
    final store = DioLensRuntime.current!.store;
    final summary = store.requests.first;
    final full = await store.getRequest(summary.id);
    return (summary: summary, full: full!);
  }

  test('HTTP error answers without calling the server', () async {
    await setUp0(
      rules: [
        rule(
          '/v1/users/*',
          status: 503,
          bodyType: DioLensSimulatedBodyType.json,
          body: '{"error":"down"}',
          headers: const [DioLensHeaderEdit(name: 'Retry-After', value: '30')],
        ),
      ],
    );
    final error = await dio
        .get<dynamic>('/v1/users/42')
        .then<DioException?>(
          (_) => null,
          onError: (Object e) => e as DioException,
        );
    expect(error!.type, DioExceptionType.badResponse);
    expect(error.response!.statusCode, 503);
    expect(error.response!.data, {'error': 'down'});
    expect(error.response!.headers.value('retry-after'), '30');
    expect(adapter.requests, isEmpty, reason: 'no network call');

    final c = await captured();
    expect(c.summary.simulation?.ruleId, 'r1');
    expect(c.summary.simulation?.effect, '503');
    expect(c.full.statusCode, 503);
    expect(c.full.simulation?.headerChanges, ['+ Retry-After: 30']);
  });

  test('a non-matching request goes to the server untouched', () async {
    await setUp0(rules: [rule('/v1/users/*', status: 500)]);
    final r = await dio.get<dynamic>('/v1/orders');
    expect(r.statusCode, 200);
    expect(adapter.requests, hasLength(1));
    expect((await captured()).summary.simulation, isNull);
  });

  test('mock response returns the body with validateStatus applied', () async {
    await setUp0(
      rules: [
        rule(
          '/v1/me',
          behavior: DioLensSimulationBehavior.mockResponse,
          status: 200,
          bodyType: DioLensSimulatedBodyType.json,
          body: '{"name":""}',
        ),
      ],
    );
    final r = await dio.get<dynamic>('/v1/me');
    expect(r.data, {'name': ''});
    expect(r.headers.value(Headers.contentTypeHeader), contains('json'));
  });

  test('HTML body with a 400 arrives as text', () async {
    await setUp0(
      rules: [
        rule(
          '/v1/login',
          method: 'POST',
          status: 400,
          bodyType: DioLensSimulatedBodyType.html,
          body: '<h1>400</h1>',
        ),
      ],
    );
    final e = await dio
        .post<dynamic>('/v1/login', data: {'a': 1})
        .then<DioException?>(
          (_) => null,
          onError: (Object e) => e as DioException,
        );
    expect(e!.response!.statusCode, 400);
    expect(e.response!.data, '<h1>400</h1>');
  });

  test('network failures throw the matching DioExceptionType', () async {
    for (final (failure, type) in [
      (
        DioLensNetworkFailure.connectionTimeout,
        DioExceptionType.connectionTimeout,
      ),
      (DioLensNetworkFailure.receiveTimeout, DioExceptionType.receiveTimeout),
      (DioLensNetworkFailure.connectionError, DioExceptionType.connectionError),
      (DioLensNetworkFailure.badCertificate, DioExceptionType.badCertificate),
      (DioLensNetworkFailure.cancel, DioExceptionType.cancel),
    ]) {
      await setUp0(
        rules: [
          rule(
            '/v1/feed',
            behavior: DioLensSimulationBehavior.networkFailure,
            failure: failure,
          ),
        ],
      );
      final e = await dio
          .get<dynamic>('/v1/feed')
          .then<DioException?>(
            (_) => null,
            onError: (Object e) => e as DioException,
          );
      expect(e!.type, type, reason: '$failure');
      final c = await captured();
      expect(c.summary.state, RequestState.failed);
      expect(c.summary.simulation?.behavior, 'networkFailure');
    }
  });

  test('a timeout can wait for the request timeout', () async {
    await setUp0(
      rules: [
        rule(
          '/v1/feed',
          behavior: DioLensSimulationBehavior.networkFailure,
          failure: DioLensNetworkFailure.receiveTimeout,
          waitForTimeout: true,
        ),
      ],
    );
    final watch = Stopwatch()..start();
    await dio
        .get<dynamic>(
          '/v1/feed',
          options: Options(receiveTimeout: const Duration(milliseconds: 300)),
        )
        .catchError(
          (Object _) => Response<dynamic>(requestOptions: RequestOptions()),
        );
    expect(watch.elapsedMilliseconds, greaterThanOrEqualTo(280));
  });

  test('malformed JSON fails to parse like a real broken body', () async {
    await setUp0(
      rules: [
        rule('/v1/search', behavior: DioLensSimulationBehavior.malformedBody),
      ],
    );
    final e = await dio
        .get<dynamic>('/v1/search')
        .then<Object?>((_) => null, onError: (Object e) => e);
    expect(e, isA<DioException>());
  });

  test('real response keeps the body but changes status and headers', () async {
    await setUp0(
      fake: FakeAdapter(
        (_) async => ResponseBody.fromString(
          '{"v":41}',
          200,
          headers: {
            Headers.contentTypeHeader: [Headers.jsonContentType],
            'cache-control': ['max-age=300'],
          },
        ),
      ),
      rules: [
        rule(
          '/v1/config',
          behavior: DioLensSimulationBehavior.realResponse,
          status: 203,
          headers: const [
            DioLensHeaderEdit(
              name: 'Cache-Control',
              op: DioLensHeaderOp.remove,
            ),
            DioLensHeaderEdit(name: 'ETag', value: '"v42"'),
          ],
          delay: const DioLensSimulationDelay.fixed(
            Duration(milliseconds: 200),
          ),
        ),
      ],
    );
    final watch = Stopwatch()..start();
    final r = await dio.get<dynamic>('/v1/config');
    expect(watch.elapsedMilliseconds, greaterThanOrEqualTo(190));
    expect(adapter.requests, hasLength(1));
    expect(r.statusCode, 203);
    expect(r.data, {'v': 41});
    expect(r.headers.value('cache-control'), isNull);
    expect(r.headers.value('etag'), '"v42"');
  });

  test('corrupting the real response truncates it', () async {
    await setUp0(
      rules: [
        rule(
          '/v1/a',
          behavior: DioLensSimulationBehavior.malformedBody,
          malformed: DioLensMalformedBody.truncated,
          corrupt: true,
        ),
      ],
    );
    final e = await dio
        .get<dynamic>('/v1/a')
        .then<Object?>((_) => null, onError: (Object e) => e);
    expect(adapter.requests, hasLength(1));
    expect(e, isA<DioException>());
  });

  test('next N turns the rule off after N hits', () async {
    await setUp0(
      rules: [
        rule('/v1/a', status: 500, limit: const DioLensSimulationLimit.next(2)),
      ],
    );
    final simulations = DioLensRuntime.current!.simulations;
    for (var i = 0; i < 3; i++) {
      await dio
          .get<dynamic>('/v1/a')
          .catchError(
            (Object _) => Response<dynamic>(requestOptions: RequestOptions()),
          );
    }
    expect(adapter.requests, hasLength(1), reason: 'third call is real');
    final r = simulations.ruleById('r1')!;
    expect(r.enabled, isFalse);
    expect(r.hits, 2);
    expect(r.limit.remaining, 2, reason: 'reset for the next time it is on');
  });

  test('pause stops every rule without turning them off', () async {
    await setUp0(rules: [rule('/v1/a', status: 500)]);
    await DioLens.pauseSimulations(true);
    final r = await dio.get<dynamic>('/v1/a');
    expect(r.statusCode, 200);
    expect(DioLens.simulations.value.rules.single.enabled, isTrue);
  });

  test('the most specific rule wins, then the newest', () async {
    await setUp0(
      rules: [
        DioLensSimulationRule.httpError(
          id: 'host',
          match: DioLensSimulationMatch.host(_host),
          statusCode: 502,
        ),
        rule('/v1/users/*', status: 503, id: 'path'),
      ],
    );
    final e = await dio
        .get<dynamic>('/v1/users/7')
        .then<DioException?>(
          (_) => null,
          onError: (Object e) => e as DioException,
        );
    expect(e!.response!.statusCode, 503);
    final e2 = await dio
        .get<dynamic>('/v1/other')
        .then<DioException?>(
          (_) => null,
          onError: (Object e) => e as DioException,
        );
    expect(e2!.response!.statusCode, 502);
  });

  test('not allowed in this build: rules never apply', () async {
    await setUp0(
      rules: [rule('/v1/a', status: 500)],
      settings: _quiet.copyWith(allowSimulation: DioLensMode.disabled),
    );
    final r = await dio.get<dynamic>('/v1/a');
    expect(r.statusCode, 200);
    expect(dio.httpClientAdapter, isNot(isA<DioLensSimulationAdapter>()));
  });

  test('rules persist through storage and seeds are added once', () async {
    await setUp0(rules: [rule('/v1/a', status: 500)]);
    DioLensRuntime.current!.simulations.delete('r1');
    await drain();
    final saved = storage.simulationsJson;
    expect(saved?['seeded'], ['r1']);

    // A new init over the same storage doesn't bring the deleted seed back.
    DioLens.init(
      navigatorKey: GlobalKey(),
      storage: storage,
      uiMode: DioLensMode.enabled,
      consoleMode: DioLensMode.disabled,
      settings: _quiet,
      simulations: [rule('/v1/a', status: 500)],
    );
    await DioLensRuntime.current!.simulations.ready;
    expect(DioLens.simulations.value.rules, isEmpty);
  });

  test('rule JSON round-trips', () {
    final r = rule(
      '/v1/users/*',
      status: 503,
      bodyType: DioLensSimulatedBodyType.json,
      body: '{}',
      headers: const [DioLensHeaderEdit(name: 'A', op: DioLensHeaderOp.add)],
      delay: const DioLensSimulationDelay(
        min: Duration(seconds: 1),
        max: Duration(seconds: 3),
      ),
      limit: const DioLensSimulationLimit.percent(30),
    ).copyWith(createdAt: DateTime.utc(2026, 12, 5));
    expect(DioLensSimulationRule.fromJson(r.toJson()), r);
  });

  test('matching', () {
    final m = DioLensSimulationMatch.endpoint('GET', _host, '/v1/users/*');
    expect(
      m.matches('GET', Uri.parse('https://$_host/v1/users/42?x=1')),
      isTrue,
    );
    expect(m.matches('POST', Uri.parse('https://$_host/v1/users/42')), isFalse);
    expect(
      m.matches('GET', Uri.parse('https://$_host/v1/users/42/a')),
      isFalse,
    );
    expect(
      DioLensSimulationMatch.wildcardIds(
        '/v1/users/42/orders/3f2a1b2c-1111-2222-3333-444455556666',
      ),
      '/v1/users/*/orders/*',
    );
    final exact = DioLensSimulationMatch.request(
      'GET',
      _host,
      '/v1/a',
      query: 'p=2',
    );
    expect(exact.matches('GET', Uri.parse('https://$_host/v1/a?p=2')), isTrue);
    expect(exact.matches('GET', Uri.parse('https://$_host/v1/a?p=3')), isFalse);
    expect(exact.specificity, greaterThan(m.specificity));
  });
}

typedef RequestDetailLike = ({dynamic summary, dynamic full});
