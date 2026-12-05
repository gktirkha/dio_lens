import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:dio_lens/dio_lens.dart';
import 'package:dio_lens/src/core/runtime/dio_lens_runtime.dart';
import 'package:dio_lens/src/features/simulation/data/simulation_transfer.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/fake_adapter.dart';
import '../helpers/memory_storage.dart';

const _quiet = DioLensSettings(showBubble: false, showNotification: false);
const _host = 'api.example.com';

Future<void> drain() => Future<void>.delayed(const Duration(milliseconds: 150));

final _png = Uint8List.fromList([0x89, 0x50, 0x4E, 0x47, 1, 2, 3, 4]);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  tearDown(() => DioLensRuntime.current = null);

  late FakeAdapter adapter;
  late Dio dio;

  Future<void> setUp0(
    List<DioLensSimulationRule> rules, {
    DioLensSettings settings = _quiet,
    FakeAdapter? fake,
  }) async {
    DioLens.init(
      navigatorKey: GlobalKey(),
      storage: MemoryStorage(),
      uiMode: DioLensMode.enabled,
      consoleMode: DioLensMode.disabled,
      settings: settings,
      simulations: rules,
    );
    adapter = fake ?? FakeAdapter();
    dio = Dio(BaseOptions(baseUrl: 'https://$_host'))
      ..httpClientAdapter = adapter;
    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (o, h) {
          o.headers['Authorization'] = 'Bearer secret';
          h.next(o);
        },
      ),
    );
    dio.interceptors.add(DioLensInterceptor(dio: dio));
    await DioLensRuntime.current!.simulations.ready;
  }

  Future<dynamic> lastCaptured() async {
    await drain();
    final store = DioLensRuntime.current!.store;
    return (await store.getRequest(store.requests.first.id))!;
  }

  DioLensSimulationRule rewrite(
    String path,
    DioLensRequestRewrite request, {
    String method = 'GET',
  }) => DioLensSimulationRule.rewrite(
    id: 'rw',
    name: 'Rewrite',
    match: DioLensSimulationMatch.endpoint(method, _host, path),
    request: request,
  );

  group('request rewriting', () {
    test('redirects to another host, keeping path and query', () async {
      await setUp0([
        rewrite(
          '/v1/users',
          const DioLensRequestRewrite(
            redirectScheme: 'http',
            redirectHost: '10.0.2.2',
            redirectPort: 8080,
          ),
        ),
      ]);
      await dio.get<dynamic>('/v1/users', queryParameters: {'page': 2});
      expect(
        adapter.requests.single.uri.toString(),
        'http://10.0.2.2:8080/v1/users?page=2',
      );
      final req = await lastCaptured();
      // The capture keeps the request as the app made it.
      expect(req.uri.toString(), 'https://$_host/v1/users?page=2');
      final sent = req.simulation!.sentAs!;
      expect(sent.uri.toString(), 'http://10.0.2.2:8080/v1/users?page=2');
      expect(sent.changes, ['→ 10.0.2.2:8080']);
    });

    test('rewrites a path prefix and a whole path with captures', () async {
      await setUp0([
        rewrite(
          '/v1/users/*',
          const DioLensRequestRewrite(
            path: DioLensPathRewrite(
              mode: DioLensPathRewriteMode.whole,
              to: r'/v2/people/$1/profile',
            ),
          ),
        ),
      ]);
      await dio.get<dynamic>('/v1/users/42');
      expect(adapter.requests.single.uri.path, '/v2/people/42/profile');

      const prefix = DioLensPathRewrite(from: '/v1/', to: '/v2/');
      expect(prefix.apply('/v1/orders/9'), '/v2/orders/9');
      expect(prefix.apply('/v3/x'), '/v3/x');
    });

    test('edits query parameters and request headers', () async {
      await setUp0([
        rewrite(
          '/v1/feed',
          const DioLensRequestRewrite(
            query: [
              DioLensHeaderEdit(name: 'page', value: '999'),
              DioLensHeaderEdit(name: 'locale', op: DioLensHeaderOp.remove),
              DioLensHeaderEdit(
                name: 'tag',
                value: 'b',
                op: DioLensHeaderOp.add,
              ),
            ],
            headers: [
              DioLensHeaderEdit(
                name: 'authorization',
                op: DioLensHeaderOp.remove,
              ),
              DioLensHeaderEdit(name: 'Accept-Language', value: 'ar'),
            ],
          ),
        ),
      ]);
      await dio.get<dynamic>(
        '/v1/feed',
        queryParameters: {'page': 1, 'locale': 'en', 'tag': 'a'},
      );
      final sent = adapter.requests.single;
      expect(sent.uri.queryParametersAll, {
        'page': ['999'],
        'tag': ['a', 'b'],
      });
      expect(
        sent.headers.keys.map((k) => k.toLowerCase()),
        isNot(contains('authorization')),
      );
      expect(sent.headers['Accept-Language'], 'ar');
      final req = await lastCaptured();
      // The app's own headers are kept in the capture.
      expect(req.requestHeaders['Authorization'], 'Bearer secret');
      expect(req.simulation!.sentAs!.changes, [
        '+ page=999',
        '− locale',
        '+ tag=b',
        '− authorization',
        '+ Accept-Language: ar',
      ]);
    });

    test('replaces the body and the method', () async {
      await setUp0([
        rewrite(
          '/v1/signup',
          const DioLensRequestRewrite(
            method: 'PUT',
            body: DioLensSimulatedBody(text: '{"email":"not-an-email"}'),
          ),
          method: 'POST',
        ),
      ]);
      await dio.post<dynamic>('/v1/signup', data: {'email': 'a@b.co'});
      expect(adapter.requests.single.method, 'PUT');
      expect(adapter.bodies.single, '{"email":"not-an-email"}');
      expect(
        adapter.requests.single.headers[Headers.contentTypeHeader],
        startsWith('application/json'),
      );
      final req = await lastCaptured();
      expect(req.method, 'POST');
      expect(req.requestBody, {'email': 'a@b.co'});
      expect(req.simulation!.sentAs!.bodyReplaced, isTrue);
      expect(req.simulation!.sentAs!.body, '{"email":"not-an-email"}');
    });

    test('is ignored for made-up responses', () async {
      await setUp0([
        DioLensSimulationRule(
          id: 'e',
          name: 'Error',
          match: DioLensSimulationMatch.endpoint('GET', _host, '/x'),
          statusCode: 500,
          request: const DioLensRequestRewrite(redirectHost: 'other.host'),
        ),
      ]);
      await expectLater(dio.get<dynamic>('/x'), throwsA(isA<DioException>()));
      expect(adapter.requests, isEmpty);
      final req = await lastCaptured();
      expect(req.simulation!.sentAs, isNull);
    });

    test('a rewrite alone is enough for a real-response rule', () {
      final r = rewrite(
        '/x',
        const DioLensRequestRewrite(redirectHost: 'staging.example.com'),
      );
      expect(r.changesSomething, isTrue);
      expect(
        rewrite('/x', const DioLensRequestRewrite()).changesSomething,
        isFalse,
      );
    });
  });

  group('form and file bodies', () {
    test('mock URL-encoded form', () async {
      await setUp0([
        DioLensSimulationRule.mockResponse(
          id: 'f',
          match: DioLensSimulationMatch.endpoint('GET', _host, '/form'),
          bodyType: DioLensSimulatedBodyType.urlEncoded,
          formFields: const [
            DioLensFormField.text('a', '1 2'),
            DioLensFormField.text('tags[]', 'x'),
            DioLensFormField.text('tags[]', 'y'),
            DioLensFormField.text('off', 'z', enabled: false),
          ],
        ),
      ]);
      final res = await dio.get<String>(
        '/form',
        options: Options(responseType: ResponseType.plain),
      );
      expect(res.data, 'a=1+2&tags%5B%5D=x&tags%5B%5D=y');
      expect(
        res.headers.value(Headers.contentTypeHeader),
        'application/x-www-form-urlencoded',
      );
    });

    test('mock multipart form with several files under one key', () async {
      await setUp0([
        DioLensSimulationRule.mockResponse(
          id: 'm',
          statusCode: 201,
          match: DioLensSimulationMatch.endpoint('POST', _host, '/upload'),
          bodyType: DioLensSimulatedBodyType.multipart,
          formFields: [
            const DioLensFormField.text('album', 'summer'),
            DioLensFormField.files('photos[]', [
              DioLensFormFile(fileName: 'a.png', bytes: _png),
              DioLensFormFile(fileName: 'b.jpg', bytes: _png),
            ]),
          ],
        ),
      ]);
      final res = await dio.post<String>(
        '/upload',
        options: Options(responseType: ResponseType.plain),
      );
      expect(res.statusCode, 201);
      final type = res.headers.value(Headers.contentTypeHeader)!;
      expect(type, startsWith('multipart/form-data; boundary='));
      final body = res.data!;
      expect('name="photos[]"'.allMatches(body).length, 2);
      expect(body, contains('filename="a.png"'));
      expect(body, contains('content-type: image/jpeg'));
      expect(body, contains('summer'));
    });

    test('mock raw file body uses the file type', () async {
      await setUp0([
        DioLensSimulationRule.mockResponse(
          id: 'img',
          match: DioLensSimulationMatch.endpoint('GET', _host, '/avatar'),
          bodyType: DioLensSimulatedBodyType.file,
          bodyFile: DioLensFormFile(fileName: 'avatar.png', bytes: _png),
        ),
      ]);
      final res = await dio.get<List<int>>(
        '/avatar',
        options: Options(responseType: ResponseType.bytes),
      );
      expect(res.data, _png);
      expect(res.headers.value(Headers.contentTypeHeader), 'image/png');
      expect(res.headers.value(Headers.contentLengthHeader), '${_png.length}');
    });

    test('rule JSON round-trips files, rewrites and fields', () {
      final rule = DioLensSimulationRule(
        id: 'x',
        name: 'X',
        match: DioLensSimulationMatch.endpoint('POST', _host, '/p'),
        behavior: DioLensSimulationBehavior.realResponse,
        request: DioLensRequestRewrite(
          redirectHost: 'h',
          redirectPort: 81,
          path: const DioLensPathRewrite(from: '/a', to: '/b'),
          query: const [DioLensHeaderEdit(name: 'q', value: '1')],
          body: DioLensSimulatedBody(
            type: DioLensSimulatedBodyType.multipart,
            fields: [
              const DioLensFormField(key: 'k', value: 'v', description: 'note'),
              DioLensFormField.file('f', _png, fileName: 'f.png'),
            ],
          ),
          method: 'PATCH',
        ),
        bodyType: DioLensSimulatedBodyType.file,
        bodyFile: DioLensFormFile(fileName: 'z.pdf', bytes: _png),
      );
      final back = DioLensSimulationRule.fromJson(
        jsonDecode(jsonEncode(rule.toJson())) as Map<String, dynamic>,
      );
      expect(back, rule);
      expect(back.bodyFile!.contentType, 'application/pdf');

      final noFiles = DioLensSimulationRule.fromJson(
        jsonDecode(jsonEncode(rule.toJson(withBytes: false)))
            as Map<String, dynamic>,
      );
      expect(noFiles.missingFiles, ['z.pdf', 'f.png']);
      expect(noFiles.needsAttention, isTrue);
      expect(noFiles.bodyFile!.size, _png.length);
    });
  });

  group('import and export', () {
    DioLensSimulationRule withAuth(String id) => DioLensSimulationRule(
      id: id,
      name: 'Rule $id',
      match: DioLensSimulationMatch.endpoint('GET', _host, '/$id'),
      statusCode: 401,
      responseHeaders: const [
        DioLensHeaderEdit(name: 'Set-Cookie', value: 'session=abc'),
        DioLensHeaderEdit(name: 'Retry-After', value: '30'),
      ],
      request: const DioLensRequestRewrite(
        headers: [DioLensHeaderEdit(name: 'Authorization', value: 'Bearer x')],
        query: [DioLensHeaderEdit(name: 'token', value: 't')],
      ),
      hits: 7,
    );

    test('export masks redacted values and drops counters', () async {
      await setUp0([withAuth('a'), withAuth('b')]);
      final file = await DioLens.exportSimulations(ids: ['a']);
      expect(file.kind, DioLensExportKind.simulations);
      expect(file.ruleCount, 1);
      expect(file.fileName, startsWith('dio_lens_simulations_'));
      final doc = jsonDecode(file.text) as Map<String, dynamic>;
      expect(doc['kind'], 'dio_lens.simulations');
      expect(doc['format'], 1);
      final rule = (doc['rules'] as List).single as Map<String, dynamic>;
      expect(rule.containsKey('hits'), isFalse);
      expect(rule.containsKey('created_at'), isFalse);
      final text = file.text;
      expect(text, isNot(contains('session=abc')));
      expect(text, isNot(contains('Bearer x')));
      expect(text, contains('"30"'));
      expect(text, contains('[REDACTED]'));
    });

    test('import: new, same, replaces, invalid, conflict modes', () async {
      await setUp0([withAuth('a')]);
      final existing = DioLensRuntime.current!.simulations;
      final plain = SimulationTransfer.encode([
        withAuth('a'), // same
        withAuth('b'), // new
        withAuth('a').copyWith(id: 'c', statusCode: 799), // invalid
      ], exportedAt: DateTime(2026));
      final preview = SimulationTransfer.preview(
        SimulationTransfer.decode(plain),
        existing: existing.state.value.rules,
      );
      expect(preview.rows.map((r) => r.kind), [
        SimulationImportKind.same,
        SimulationImportKind.added,
        SimulationImportKind.invalid,
      ]);
      expect(preview.rows.last.reason, 'Status 799 is outside 100–599');

      final changed = SimulationTransfer.encode([
        withAuth('a').copyWith(statusCode: 403),
      ], exportedAt: DateTime(2026));
      final keep = await DioLens.importSimulations(
        changed,
        onConflict: DioLensImportConflict.keepBoth,
        hosts: {_host: 'api.dev.example.com'},
      );
      expect(keep.added, 1);
      final rules = existing.state.value.rules;
      expect(rules.first.name, 'Rule a (imported)');
      expect(rules.first.id, isNot('a'));
      expect(rules.first.match.host, 'api.dev.example.com');
      expect(rules.first.enabled, isFalse);
      expect(rules.first.hits, 0);

      final replaced = await DioLens.importSimulations(changed, enable: true);
      expect(replaced.replaced, 1);
      expect(existing.ruleById('a')!.statusCode, 403);
      expect(existing.ruleById('a')!.enabled, isTrue);

      final skipped = await DioLens.importSimulations(
        SimulationTransfer.encode([
          withAuth('a').copyWith(statusCode: 404),
        ], exportedAt: DateTime(2026)),
        onConflict: DioLensImportConflict.skip,
      );
      expect(skipped.skipped, 1);
      expect(existing.ruleById('a')!.statusCode, 403);
    });

    test('redacted imports need attention and stay off', () async {
      await setUp0(const []);
      final masked = (await DioLens.exportSimulations()).text;
      expect(masked, contains('"rules": []'));
      final doc = SimulationTransfer.encode(
        [withAuth('z')],
        exportedAt: DateTime(2026),
        redactHeader: (h) => h.toLowerCase() == 'authorization',
      );
      await DioLens.importSimulations(doc, enable: true);
      final rule = DioLensRuntime.current!.simulations.ruleById('z')!;
      expect(rule.redactedValues, 1);
      expect(rule.enabled, isFalse);
    });

    test('exports drop Remove values and unused body data', () {
      final rule = DioLensSimulationRule(
        id: 't',
        name: 'T',
        match: DioLensSimulationMatch.endpoint('GET', _host, '/t'),
        behavior: DioLensSimulationBehavior.mockResponse,
        statusCode: 200,
        bodyType: DioLensSimulatedBodyType.file,
        bodyFile: DioLensFormFile(fileName: 'a.png', bytes: _png),
        formFields: [DioLensFormField.file('old', _png, fileName: 'o.png')],
        body: 'stale text',
        request: const DioLensRequestRewrite(
          headers: [
            DioLensHeaderEdit(
              name: 'Authorization',
              op: DioLensHeaderOp.remove,
              value: 'Bearer real-token',
            ),
          ],
        ),
      );
      expect(rule.fileBytes, _png.length);
      final text = jsonEncode(SimulationTransfer.ruleJson(rule));
      expect(text, isNot(contains('real-token')));
      expect(text, isNot(contains('o.png')));
      expect(text, isNot(contains('stale text')));
      expect(text, contains('a.png'));
    });

    test('rejects documents that are not exports', () {
      expect(
        () => SimulationTransfer.decode('{"orders": [1]}'),
        throwsA(
          isA<FormatException>().having(
            (e) => e.message,
            'message',
            'Not a Dio Lens simulations file',
          ),
        ),
      );
      expect(
        () => SimulationTransfer.decode(
          '{"format": 2, "kind": "dio_lens.simulations", "rules": []}',
        ),
        throwsA(
          isA<FormatException>().having(
            (e) => e.message,
            'message',
            contains('newer Dio Lens (format 2)'),
          ),
        ),
      );
      expect(
        () => SimulationTransfer.decode('{"a": '),
        throwsA(
          isA<FormatException>().having(
            (e) => e.message,
            'message',
            startsWith('Invalid JSON'),
          ),
        ),
      );
      expect(
        DioLensSimulationRule.listFromJson(
          SimulationTransfer.encode([
            withAuth('q'),
          ], exportedAt: DateTime(2026)),
        ).single.id,
        'q',
      );
    });

    test('import is refused when simulation is not allowed', () async {
      DioLens.init(
        navigatorKey: GlobalKey(),
        storage: MemoryStorage(),
        uiMode: DioLensMode.enabled,
        settings: const DioLensSettings(allowSimulation: DioLensMode.disabled),
      );
      expect(() => DioLens.importSimulations('{}'), throwsStateError);
    });
  });
}
