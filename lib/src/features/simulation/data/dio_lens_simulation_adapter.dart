import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:dio/dio.dart';

import '../../graphql/data/graphql_request_reader.dart';
import '../../graphql/domain/entities/graphql_info_entity.dart';
import '../../graphql/domain/entities/graphql_payload.dart';
import '../domain/entities/dio_lens_simulation_rule.dart';
import '../domain/entities/request_simulation_entity.dart';
import '../domain/utils/simulation_labels.dart';
import 'dio_lens_simulation_store.dart';
import 'simulated_body_encoder.dart';

/// Wraps a Dio's [HttpClientAdapter] and applies simulation rules to matching
/// requests. A simulated request still goes through Dio's own pipeline: the
/// app's interceptors, the transformer (so a malformed body fails to parse as
/// a real one would) and `validateStatus`.
class DioLensSimulationAdapter implements HttpClientAdapter {
  /// Wraps [inner]; [store] gives the rules, or null when Dio Lens is not set
  /// up.
  DioLensSimulationAdapter(this.inner, {required this._store, Random? random})
    : _random = random ?? Random();

  /// The app's own adapter, which makes the real calls.
  final HttpClientAdapter inner;

  final DioLensSimulationStore? Function() _store;
  final Random _random;

  /// Key of the [RequestSimulationEntity] put in `RequestOptions.extra` when
  /// a rule fires.
  static const String extraKey = 'dio_lens_simulation';

  /// Key of the client name put in `RequestOptions.extra` by the
  /// interceptor, for rules that match one client.
  static const String clientKey = 'dio_lens_client';

  /// Wraps [dio]'s adapter once; later calls keep the existing wrapper.
  static void install(
    Dio dio, {
    required DioLensSimulationStore? Function() store,
  }) {
    if (dio.httpClientAdapter is DioLensSimulationAdapter) return;
    dio.httpClientAdapter = DioLensSimulationAdapter(
      dio.httpClientAdapter,
      store: store,
    );
  }

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    final store = _store();
    if (store == null || !store.isAllowed) {
      return inner.fetch(options, requestStream, cancelFuture);
    }
    // Await only while loading: once loaded, rules are read synchronously.
    if (!store.isLoaded) await store.ready;
    final graphql = GraphQLRequestReader.info(options);
    final rule = store.take(
      options.method,
      options.uri,
      client: options.extra[clientKey] as String?,
      operation: graphql == null
          ? null
          : (type: graphql.type, name: graphql.name),
    );
    if (rule == null) return inner.fetch(options, requestStream, cancelFuture);

    var record = RequestSimulationEntity(
      ruleId: rule.id,
      ruleName: rule.name,
      behavior: rule.behavior.name,
      effect: simulationChips(rule).join(' · '),
      headerChanges: headerChangeLabels(rule.responseHeaders),
    );
    options.extra[extraKey] = record;

    // The request the server gets: rewritten when the rule changes it.
    var sent = options;
    var sentStream = requestStream;
    if (rule.callsServer && !rule.request.isEmpty) {
      final rewritten = await rewriteRequest(rule, options, requestStream);
      sent = rewritten.options;
      sentStream = rewritten.stream;
      options.extra[extraKey] = record = record.withSentAs(rewritten.sentAs);
    }

    if (rule.delay case final delay?) {
      await _wait(_pick(delay), options, cancelFuture);
    }

    return switch (rule.behavior) {
      DioLensSimulationBehavior.networkFailure => _fail(
        rule,
        options,
        requestStream,
        cancelFuture,
      ),
      DioLensSimulationBehavior.realResponse => _real(
        rule,
        sent,
        sentStream,
        cancelFuture,
      ),
      DioLensSimulationBehavior.malformedBody when rule.corruptRealResponse =>
        _corrupt(rule, sent, sentStream, cancelFuture),
      _ => _madeUp(rule, options, requestStream, keys: graphql?.keys),
    };
  }

  @override
  void close({bool force = false}) => inner.close(force: force);

  Duration _pick(DioLensSimulationDelay delay) {
    if (!delay.isRange) return delay.min;
    final span = delay.max.inMilliseconds - delay.min.inMilliseconds;
    return delay.min + Duration(milliseconds: _random.nextInt(span + 1));
  }

  Future<void> _wait(
    Duration duration,
    RequestOptions options,
    Future<void>? cancelFuture,
  ) async {
    if (duration <= Duration.zero) return;
    final timer = Future<void>.delayed(duration);
    if (cancelFuture == null) return timer;
    var cancelled = false;
    await Future.any([timer, cancelFuture.then((_) => cancelled = true)]);
    if (cancelled) {
      throw DioException.requestCancelled(
        requestOptions: options,
        reason: options.cancelToken?.cancelError?.error,
      );
    }
  }

  Future<ResponseBody> _fail(
    DioLensSimulationRule rule,
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    await _drain(requestStream);
    final failure = rule.networkFailure;
    Duration? timeout;
    if (failure.isTimeout) {
      timeout = switch (failure) {
        DioLensNetworkFailure.connectionTimeout => options.connectTimeout,
        DioLensNetworkFailure.sendTimeout => options.sendTimeout,
        _ => options.receiveTimeout,
      };
      if (rule.waitForTimeout && timeout != null && timeout > Duration.zero) {
        await _wait(timeout, options, cancelFuture);
      }
    }
    final shown = timeout ?? Duration.zero;
    throw switch (failure) {
      DioLensNetworkFailure.connectionTimeout => DioException.connectionTimeout(
        timeout: shown,
        requestOptions: options,
      ),
      DioLensNetworkFailure.sendTimeout => DioException.sendTimeout(
        timeout: shown,
        requestOptions: options,
      ),
      DioLensNetworkFailure.receiveTimeout => DioException.receiveTimeout(
        timeout: shown,
        requestOptions: options,
      ),
      DioLensNetworkFailure.connectionError => DioException.connectionError(
        requestOptions: options,
        reason: "Failed host lookup: '${options.uri.host}' (simulated).",
      ),
      DioLensNetworkFailure.badCertificate => DioException.badCertificate(
        requestOptions: options,
      ),
      DioLensNetworkFailure.cancel => DioException.requestCancelled(
        requestOptions: options,
        reason: 'Cancelled by a Dio Lens simulation.',
      ),
    };
  }

  Future<ResponseBody> _real(
    DioLensSimulationRule rule,
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    final response = await inner.fetch(options, requestStream, cancelFuture);
    final status = rule.statusCode;
    if (status == 204 || status == 304) {
      // These statuses have no body: the real one is dropped.
      await response.stream.drain<void>();
      final headers = {...response.headers}
        ..removeWhere(
          (k, _) =>
              k.toLowerCase() == Headers.contentTypeHeader ||
              k.toLowerCase() == Headers.contentLengthHeader,
        );
      return ResponseBody.fromBytes(
        const [],
        status!,
        statusMessage: statusReason(status),
        headers: applyHeaderEdits(headers, rule.responseHeaders),
      );
    }
    if (status != null) {
      response
        ..statusCode = status
        ..statusMessage = statusReason(status);
    }
    response.headers = applyHeaderEdits(response.headers, rule.responseHeaders);
    return response;
  }

  Future<ResponseBody> _corrupt(
    DioLensSimulationRule rule,
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    final response = await inner.fetch(options, requestStream, cancelFuture);
    final builder = BytesBuilder(copy: false);
    await for (final chunk in response.stream) {
      builder.add(chunk);
    }
    final real = builder.takeBytes();
    final List<int> bytes;
    var headers = response.headers;
    switch (rule.malformedBody) {
      case DioLensMalformedBody.invalidJson:
        final cut = real.isEmpty ? 0 : max(1, real.length - 1);
        bytes = [...real.take(cut), ...utf8.encode(', "')];
      case DioLensMalformedBody.truncated:
        bytes = real.take(real.length ~/ 2).toList();
      case DioLensMalformedBody.empty:
        bytes = const [];
      case DioLensMalformedBody.html:
        bytes = utf8.encode(malformedBodyLabel(rule.malformedBody).body);
        headers = {
          ...headers,
          Headers.contentTypeHeader: ['text/html; charset=utf-8'],
        };
    }
    headers = {
      ...headers,
      Headers.contentLengthHeader: ['${bytes.length}'],
    };
    final status = rule.statusCode ?? response.statusCode;
    return ResponseBody.fromBytes(
      bytes,
      status,
      statusMessage: rule.statusCode == null
          ? response.statusMessage
          : statusReason(status),
      headers: applyHeaderEdits(headers, rule.responseHeaders),
    );
  }

  Future<ResponseBody> _madeUp(
    DioLensSimulationRule rule,
    RequestOptions options,
    Stream<Uint8List>? requestStream, {
    GraphQLKeyNames? keys,
  }) async {
    await _drain(requestStream);
    final malformed = rule.behavior == DioLensSimulationBehavior.malformedBody;
    final status =
        rule.statusCode ??
        (rule.behavior == DioLensSimulationBehavior.httpError ? 500 : 200);
    final List<int> body;
    final String? contentType;
    if (malformed) {
      body = utf8.encode(malformedBodyLabel(rule.malformedBody).body);
      contentType = rule.malformedBody == DioLensMalformedBody.html
          ? 'text/html; charset=utf-8'
          : 'application/json; charset=utf-8';
    } else if (rule.buildsGraphQLResponse) {
      final k = keys ?? const GraphQLKeyNames();
      body = utf8.encode(
        rule.graphqlResponseBody(
          dataKey: k.data,
          errorsKey: k.errors,
          errorCodeKey: k.errorCode,
        ),
      );
      contentType = 'application/json; charset=utf-8';
    } else {
      final encoded = await encodeSimulatedBody(rule.responseBody);
      body = encoded.bytes;
      contentType = encoded.contentType;
    }
    final noBody = status == 204 || status == 304;
    final bytes = noBody ? const <int>[] : body;
    final headers = <String, List<String>>{
      if (contentType != null && !noBody)
        Headers.contentTypeHeader: [contentType],
      if (!noBody) Headers.contentLengthHeader: ['${bytes.length}'],
    };
    return ResponseBody.fromBytes(
      bytes,
      status,
      statusMessage: statusReason(status),
      headers: applyHeaderEdits(headers, rule.responseHeaders),
    );
  }

  /// The request [rule] sends instead of [options]: redirected, with its
  /// path, query, headers, body and method changed. [options] is left as the
  /// app made it, so the captured request stays the original.
  static Future<
    ({
      RequestOptions options,
      Stream<Uint8List>? stream,
      RequestSentAsEntity sentAs,
    })
  >
  rewriteRequest(
    DioLensSimulationRule rule,
    RequestOptions options,
    Stream<Uint8List>? requestStream,
  ) async {
    final rw = rule.request;
    final uri = options.uri;
    var target = rw.applyToUri(uri, pattern: rule.match.path);

    final headers = <String, dynamic>{...options.headers};
    var stream = requestStream;
    Object? shownBody;
    String? bodyType;
    var bodyReplaced = rw.body != null;
    String? graphqlMethod;
    if (rule.isGraphQL && rw.changesGraphQL && rw.body == null) {
      if (graphqlResend(rule, options, uri: target) case final resend?) {
        graphqlMethod = resend.method;
        if (resend.query case final query?) {
          target = Uri(
            scheme: target.scheme,
            host: target.host,
            port: target.hasPort ? target.port : null,
            path: target.path,
            queryParameters: query.isEmpty ? null : query,
          );
        }
        if (resend.json case final json?) {
          await _drain(requestStream);
          final bytes = utf8.encode(jsonEncode(json));
          stream = Stream.value(Uint8List.fromList(bytes));
          shownBody = json;
          bodyType = Headers.jsonContentType;
          bodyReplaced = true;
          _setHeader(headers, Headers.contentTypeHeader, bodyType);
          _setHeader(headers, Headers.contentLengthHeader, '${bytes.length}');
        } else if (resend.query != null) {
          // The operation moved to the URL: no body is sent.
          await _drain(requestStream);
          stream = null;
          bodyReplaced = true;
          _setHeader(headers, Headers.contentTypeHeader, null);
          _setHeader(headers, Headers.contentLengthHeader, null);
          // Servers with CSRF prevention (Apollo) refuse a GET without it.
          _setHeader(headers, 'Apollo-Require-Preflight', 'true');
        }
      }
    }
    if (rw.body case final body?) {
      await _drain(requestStream);
      final encoded = await encodeSimulatedBody(body);
      stream = Stream.value(encoded.bytes);
      shownBody = encoded.display;
      bodyType = encoded.contentType;
      _setHeader(headers, Headers.contentTypeHeader, bodyType);
      _setHeader(
        headers,
        Headers.contentLengthHeader,
        '${encoded.bytes.length}',
      );
    }
    for (final edit in enabledEdits(rw.headers)) {
      final name = edit.name.trim();
      switch (edit.op) {
        case DioLensHeaderOp.remove:
          _setHeader(headers, name, null);
        case DioLensHeaderOp.set:
          _setHeader(headers, name, edit.value);
        case DioLensHeaderOp.add:
          final existing = _header(headers, name);
          _setHeader(
            headers,
            name,
            existing == null ? edit.value : '$existing, ${edit.value}',
          );
      }
    }
    final method =
        graphqlMethod ??
        ((rw.method ?? '').trim().isEmpty
            ? options.method
            : rw.method!.trim().toUpperCase());
    final sent = options.copyWith(
      method: method,
      baseUrl: '',
      path: target.toString(),
      queryParameters: {},
      headers: headers,
    );
    return (
      options: sent,
      stream: stream,
      sentAs: RequestSentAsEntity(
        method: method,
        uri: target,
        headers: {
          for (final e in headers.entries)
            if (e.value != null)
              e.key: e.value is List
                  ? (e.value as List).join(', ')
                  : '${e.value}',
        },
        body: shownBody,
        contentType: bodyType,
        bodyReplaced: bodyReplaced,
        changes: rw.changes,
      ),
    );
  }

  /// How a GraphQL [rule] re-sends [options]: the method, and either the
  /// query parameters to send (the operation in the URL, no body) or the JSON
  /// body to send (the operation in the body; the URL keeps its other
  /// parameters). [uri] is the URL sent, after the rule's other changes;
  /// [options]' own by default. Null when [options] carries no readable GraphQL payload.
  /// A multipart upload keeps its body: only the method changes, and its
  /// variables stay as sent.
  static ({
    String method,
    Map<String, String>? query,
    Map<String, dynamic>? json,
  })?
  graphqlResend(
    DioLensSimulationRule rule,
    RequestOptions options, {
    Uri? uri,
  }) {
    final rw = rule.request;
    final keys =
        GraphQLRequestReader.info(options)?.keys ?? const GraphQLKeyNames();
    final payload = GraphQLRequestReader.payload(options, keys: keys);
    if (payload == null) return null;
    final method = (rw.sendAs?.method ?? options.method).toUpperCase();
    if (payload.transport == GraphQLTransport.multipart) {
      return (method: method, query: null, json: null);
    }

    final variables = <String, dynamic>{...?payload.variables};
    for (final edit in enabledEdits(rw.variables)) {
      final name = edit.name.trim();
      if (edit.op == DioLensHeaderOp.remove) {
        variables.remove(name);
      } else {
        variables[name] = _jsonValue(edit.value);
      }
    }
    final transport =
        rw.sendAs?.effectiveTransport ??
        (payload.transport == GraphQLTransport.url
            ? DioLensGraphQLTransport.url
            : DioLensGraphQLTransport.body);

    // The URL's own parameters, without the GraphQL ones.
    final params = <String, String>{
      for (final e in (uri ?? options.uri).queryParameters.entries)
        if (e.key != keys.query &&
            e.key != keys.operationName &&
            e.key != keys.variables)
          e.key: e.value,
    };
    final name = payload.operationName;
    if (transport == DioLensGraphQLTransport.url) {
      return (
        method: method,
        query: {
          ...params,
          keys.query: payload.document,
          if (name != null && name.isNotEmpty) keys.operationName: name,
          if (variables.isNotEmpty) keys.variables: jsonEncode(variables),
        },
        json: null,
      );
    }
    return (
      method: method,
      // The URL loses the operation, keeping any other parameter.
      query: payload.transport == GraphQLTransport.url ? params : null,
      json: {
        keys.query: payload.document,
        if (name != null && name.isNotEmpty) keys.operationName: name,
        if (variables.isNotEmpty) keys.variables: variables,
      },
    );
  }

  /// [text] read as JSON; plain text when it is not JSON.
  static Object? _jsonValue(String text) {
    try {
      return jsonDecode(text);
    } on FormatException {
      return text;
    }
  }

  static String? _header(Map<String, dynamic> headers, String name) {
    for (final e in headers.entries) {
      if (e.key.toLowerCase() == name.toLowerCase() && e.value != null) {
        return e.value is List ? (e.value as List).join(', ') : '${e.value}';
      }
    }
    return null;
  }

  /// Sets [name] case-insensitively; null removes it.
  static void _setHeader(
    Map<String, dynamic> headers,
    String name,
    String? value,
  ) {
    headers.removeWhere((k, _) => k.toLowerCase() == name.toLowerCase());
    if (value != null) headers[name] = value;
  }

  static Future<void> _drain(Stream<Uint8List>? stream) async {
    if (stream == null) return;
    await stream.drain<void>();
  }

  /// [headers] (lower-case names) with [edits] applied in order.
  static Map<String, List<String>> applyHeaderEdits(
    Map<String, List<String>> headers,
    List<DioLensHeaderEdit> edits,
  ) {
    final out = <String, List<String>>{
      for (final e in headers.entries) e.key.toLowerCase(): [...e.value],
    };
    for (final edit in enabledEdits(edits)) {
      final name = edit.name.trim().toLowerCase();
      switch (edit.op) {
        case DioLensHeaderOp.remove:
          out.remove(name);
        case DioLensHeaderOp.set:
          out[name] = [edit.value];
        case DioLensHeaderOp.add:
          (out[name] ??= []).add(edit.value);
      }
    }
    return out;
  }
}
