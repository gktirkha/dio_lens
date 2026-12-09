import 'dart:convert';

import 'package:flutter/foundation.dart';

import 'dio_lens_graphql_simulation.dart';
import 'dio_lens_request_rewrite.dart';
import 'dio_lens_simulated_body.dart';

export 'dio_lens_graphql_simulation.dart';
export 'dio_lens_request_rewrite.dart';
export 'dio_lens_simulated_body.dart';

/// The GraphQL operation of a request, as matched by
/// [DioLensSimulationMatch]: `query` or `mutation`, and the name, null when
/// anonymous.
typedef DioLensGraphQLOperation = ({String type, String? name});

/// What a simulation rule does to a matching request.
enum DioLensSimulationBehavior {
  /// Calls the server for real; the delay, status and response headers can
  /// change on top.
  realResponse,

  /// Answers with an HTTP error, without calling the server.
  httpError,

  /// Fails without a response: a timeout, no connection, a bad certificate or
  /// a cancel.
  networkFailure,

  /// Answers with a broken body: invalid JSON, a truncated or empty body, or
  /// HTML where JSON was expected.
  malformedBody,

  /// Answers with a made-up response, without calling the server.
  mockResponse,
}

/// How a simulated request fails in [DioLensSimulationBehavior.networkFailure].
enum DioLensNetworkFailure {
  /// The server didn't accept the connection in time.
  connectionTimeout,

  /// The upload took too long.
  sendTimeout,

  /// The server was too slow to answer.
  receiveTimeout,

  /// Offline, or a DNS failure.
  connectionError,

  /// The TLS certificate was rejected.
  badCertificate,

  /// The request was cancelled.
  cancel;

  /// Whether this is one of the timeouts.
  bool get isTimeout =>
      this == connectionTimeout ||
      this == sendTimeout ||
      this == receiveTimeout;
}

/// The broken body of [DioLensSimulationBehavior.malformedBody].
enum DioLensMalformedBody {
  /// JSON that stops in the middle of a value.
  invalidJson,

  /// A body cut off part way.
  truncated,

  /// No body at all.
  empty,

  /// An HTML error page where JSON was expected.
  html,
}

/// How a header edit changes a header.
enum DioLensHeaderOp {
  /// Adds the header, or replaces every value it already has.
  set,

  /// Adds one more value, keeping the others.
  add,

  /// Drops the header.
  remove,
}

/// One change to the response headers of a simulated request.
@immutable
class DioLensHeaderEdit {
  /// Creates a header edit.
  const DioLensHeaderEdit({
    required this.name,
    this.op = DioLensHeaderOp.set,
    this.value = '',
    this.enabled = true,
  });

  /// Reads an edit written by [toJson].
  factory DioLensHeaderEdit.fromJson(Map<String, dynamic> json) =>
      DioLensHeaderEdit(
        name: json['name'] as String? ?? '',
        op: _enumByName(
          DioLensHeaderOp.values,
          json['op'],
          DioLensHeaderOp.set,
        ),
        value: json['value'] as String? ?? '',
        enabled: json['enabled'] as bool? ?? true,
      );

  /// Header name; matched case-insensitively.
  final String name;

  /// What the edit does.
  final DioLensHeaderOp op;

  /// The value set or added; unused by [DioLensHeaderOp.remove].
  final String value;

  /// Whether the edit applies; disabled edits stay in the rule.
  final bool enabled;

  /// A copy with the given fields replaced.
  DioLensHeaderEdit copyWith({
    String? name,
    DioLensHeaderOp? op,
    String? value,
    bool? enabled,
  }) => DioLensHeaderEdit(
    name: name ?? this.name,
    op: op ?? this.op,
    value: value ?? this.value,
    enabled: enabled ?? this.enabled,
  );

  /// JSON for storage and export.
  Map<String, dynamic> toJson() => {
    'enabled': enabled,
    'op': op.name,
    'name': name,
    'value': value,
  };

  @override
  bool operator ==(Object other) =>
      other is DioLensHeaderEdit &&
      other.name == name &&
      other.op == op &&
      other.value == value &&
      other.enabled == enabled;

  @override
  int get hashCode => Object.hash(name, op, value, enabled);
}

/// Which requests a simulation rule applies to.
@immutable
class DioLensSimulationMatch {
  /// Creates a match.
  const DioLensSimulationMatch({
    required this.host,
    this.method = anyMethod,
    this.path = anyPath,
    this.query,
    this.treatIdsAsWildcards = false,
    this.client,
    this.graphqlOnly = false,
    this.operationType,
    this.operationName,
  });

  /// One request exactly: [method], [host], [path] and [query].
  factory DioLensSimulationMatch.request(
    String method,
    String host,
    String path, {
    String? query,
  }) => DioLensSimulationMatch(
    method: method.toUpperCase(),
    host: host,
    path: path,
    query: query ?? '',
  );

  /// One endpoint: [method], [host] and [path], with any query. `*` in [path]
  /// matches one segment.
  factory DioLensSimulationMatch.endpoint(
    String method,
    String host,
    String path,
  ) => DioLensSimulationMatch(
    method: method.toUpperCase(),
    host: host,
    path: path,
    treatIdsAsWildcards: path.split('/').contains('*'),
  );

  /// Every request to [host].
  factory DioLensSimulationMatch.host(String host) =>
      DioLensSimulationMatch(host: host);

  /// Reads a match written by [toJson].
  factory DioLensSimulationMatch.fromJson(Map<String, dynamic> json) =>
      DioLensSimulationMatch(
        method: json['method'] as String? ?? anyMethod,
        host: json['host'] as String? ?? '',
        path: json['path'] as String? ?? anyPath,
        query: json['query'] as String?,
        treatIdsAsWildcards: json['ids'] as bool? ?? false,
        client: json['client'] as String?,
        graphqlOnly: json['graphql_only'] as bool? ?? false,
        operationType: json['operation_type'] as String?,
        operationName: json['operation_name'] as String?,
      );

  /// Matches every method.
  static const String anyMethod = '*';

  /// Matches every path.
  static const String anyPath = '*';

  /// Upper-case method, or [anyMethod].
  final String method;

  /// Host, matched exactly (case-insensitive).
  final String host;

  /// Path pattern: exact segments, `*` for one segment, or [anyPath].
  final String path;

  /// The exact query string (without `?`) to match; null matches any query.
  final String? query;

  /// Whether numeric and UUID segments of [path] were turned into `*`. Only
  /// shown in the editor; [path] already holds the wildcards.
  final bool treatIdsAsWildcards;

  /// Name of the client to match, as given to `DioLensInterceptor(name:)`;
  /// null or empty matches every client.
  final String? client;

  /// Whether only GraphQL requests match.
  final bool graphqlOnly;

  /// The GraphQL operation type to match (`query` or `mutation`); null or
  /// empty matches every type.
  final String? operationType;

  /// The GraphQL operation name to match, exactly; null or empty matches
  /// every name.
  final String? operationName;

  bool get _hasClient => client != null && client!.trim().isNotEmpty;

  bool get _hasType => operationType != null && operationType!.isNotEmpty;

  bool get _hasName =>
      operationName != null && operationName!.trim().isNotEmpty;

  /// Whether the match only takes GraphQL requests: [graphqlOnly], or an
  /// operation type or name is set.
  bool get isGraphQL => graphqlOnly || _hasType || _hasName;

  /// Whether a request with [method], [uri], made by the client named
  /// [client], matches. [operation] is the request's GraphQL operation, null
  /// when it is not GraphQL.
  bool matches(
    String method,
    Uri uri, {
    String? client,
    DioLensGraphQLOperation? operation,
  }) {
    if (_hasClient && this.client!.trim() != client) return false;
    if (isGraphQL) {
      if (operation == null) return false;
      if (_hasType && operation.type != operationType) return false;
      if (_hasName && operation.name != operationName!.trim()) return false;
    }
    if (host.isEmpty || host.toLowerCase() != uri.host.toLowerCase()) {
      return false;
    }
    if (this.method != anyMethod && this.method != method.toUpperCase()) {
      return false;
    }
    if (!matchesPath(uri.path.isEmpty ? '/' : uri.path)) return false;
    if (query case final query? when query != uri.query) return false;
    return true;
  }

  /// Whether [requestPath] fits [path].
  bool matchesPath(String requestPath) {
    if (path == anyPath || path == '/*') return true;
    final pattern = path.split('/');
    final segments = requestPath.split('/');
    if (pattern.length != segments.length) return false;
    for (var i = 0; i < pattern.length; i++) {
      if (pattern[i] != '*' && pattern[i] != segments[i]) return false;
    }
    return true;
  }

  /// Higher is more specific: an operation name, then an operation type,
  /// then GraphQL only, then an exact query, then an exact path, then a path
  /// pattern, then the method, then the host.
  int get specificity {
    var score = 0;
    if (_hasName) score += 8000;
    if (_hasType) score += 4000;
    if (isGraphQL) score += 2000;
    if (query != null) score += 1000;
    if (path != anyPath) {
      final wild = path.split('/').where((s) => s == '*').length;
      score += 500 - wild * 10 + path.split('/').length;
    }
    if (method != anyMethod) score += 5;
    if (_hasClient) score += 2;
    return score;
  }

  /// Whether a request could match both this and [other].
  bool overlaps(DioLensSimulationMatch other) {
    if (host.toLowerCase() != other.host.toLowerCase()) return false;
    if (_hasClient &&
        other._hasClient &&
        client!.trim() != other.client!.trim()) {
      return false;
    }
    if (method != anyMethod &&
        other.method != anyMethod &&
        method != other.method) {
      return false;
    }
    if (query != null && other.query != null && query != other.query) {
      return false;
    }
    if (_hasType && other._hasType && operationType != other.operationType) {
      return false;
    }
    if (_hasName &&
        other._hasName &&
        operationName!.trim() != other.operationName!.trim()) {
      return false;
    }
    if (path == anyPath || other.path == anyPath) return true;
    final a = path.split('/'), b = other.path.split('/');
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != '*' && b[i] != '*' && a[i] != b[i]) return false;
    }
    return true;
  }

  /// `GET api.example.com/v1/users/*`, as shown in lists; a GraphQL match
  /// starts with its operation: `query GetUser · api.example.com/graphql`.
  String get label {
    final p = path == anyPath ? '/*' : path;
    final q = query == null || query!.isEmpty ? '' : '?$query';
    final c = _hasClient ? ' · ${client!.trim()}' : '';
    if (isGraphQL) {
      final m = method == anyMethod ? '' : '$method ';
      return '$operationLabel · $m$host$p$q$c';
    }
    return '$method $host$p$q$c';
  }

  /// `query GetUser`, `mutation *`, `* GetUser` or `GraphQL`.
  String get operationLabel {
    if (!_hasType && !_hasName) return 'GraphQL';
    return '${_hasType ? operationType : '*'} '
        '${_hasName ? operationName!.trim() : '*'}';
  }

  /// [path] with numeric and UUID segments as `*`.
  static String wildcardIds(String path) => path
      .split('/')
      .map((s) => _numeric.hasMatch(s) || _uuid.hasMatch(s) ? '*' : s)
      .join('/');

  static final RegExp _numeric = RegExp(r'^\d+$');
  static final RegExp _uuid = RegExp(
    r'^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$',
    caseSensitive: false,
  );

  /// A copy with the given fields replaced; [clearQuery] sets [query] to null.
  DioLensSimulationMatch copyWith({
    String? method,
    String? host,
    String? path,
    String? query,
    bool clearQuery = false,
    bool? treatIdsAsWildcards,
    String? client,
    bool? graphqlOnly,
    String? operationType,
    bool clearOperationType = false,
    String? operationName,
    bool clearOperationName = false,
  }) => DioLensSimulationMatch(
    method: method ?? this.method,
    host: host ?? this.host,
    path: path ?? this.path,
    query: clearQuery ? null : query ?? this.query,
    treatIdsAsWildcards: treatIdsAsWildcards ?? this.treatIdsAsWildcards,
    client: client ?? this.client,
    graphqlOnly: graphqlOnly ?? this.graphqlOnly,
    operationType: clearOperationType
        ? null
        : operationType ?? this.operationType,
    operationName: clearOperationName
        ? null
        : operationName ?? this.operationName,
  );

  /// JSON for storage and export.
  Map<String, dynamic> toJson() => {
    'method': method,
    'host': host,
    'path': path,
    if (query != null) 'query': query,
    if (treatIdsAsWildcards) 'ids': true,
    if (_hasClient) 'client': client!.trim(),
    if (graphqlOnly) 'graphql_only': true,
    if (_hasType) 'operation_type': operationType,
    if (_hasName) 'operation_name': operationName!.trim(),
  };

  @override
  bool operator ==(Object other) =>
      other is DioLensSimulationMatch &&
      other.method == method &&
      other.host == host &&
      other.path == path &&
      other.query == query &&
      other.treatIdsAsWildcards == treatIdsAsWildcards &&
      other.client == client &&
      other.graphqlOnly == graphqlOnly &&
      other.operationType == operationType &&
      other.operationName == operationName;

  @override
  int get hashCode => Object.hash(
    method,
    host,
    path,
    query,
    treatIdsAsWildcards,
    client,
    graphqlOnly,
    operationType,
    operationName,
  );
}

/// How long a simulated response waits: a fixed time, or a random time in a
/// range.
@immutable
class DioLensSimulationDelay {
  /// A delay between [min] and [max]; equal for a fixed delay.
  const DioLensSimulationDelay({required this.min, Duration? max})
    : max = max ?? min;

  /// A fixed delay.
  const DioLensSimulationDelay.fixed(Duration delay) : min = delay, max = delay;

  /// Reads a delay written by [toJson].
  factory DioLensSimulationDelay.fromJson(Map<String, dynamic> json) =>
      DioLensSimulationDelay(
        min: Duration(milliseconds: (json['min_ms'] as num? ?? 0).toInt()),
        max: Duration(
          milliseconds: (json['max_ms'] as num? ?? json['min_ms'] as num? ?? 0)
              .toInt(),
        ),
      );

  /// Shortest wait.
  final Duration min;

  /// Longest wait.
  final Duration max;

  /// Whether the wait is picked at random between [min] and [max].
  bool get isRange => max > min;

  /// JSON for storage and export.
  Map<String, dynamic> toJson() => {
    'min_ms': min.inMilliseconds,
    'max_ms': max.inMilliseconds,
  };

  @override
  bool operator ==(Object other) =>
      other is DioLensSimulationDelay && other.min == min && other.max == max;

  @override
  int get hashCode => Object.hash(min, max);
}

/// How often a rule applies.
enum DioLensSimulationLimitMode {
  /// To every matching request.
  always,

  /// To the next N matching requests, then the rule turns off.
  next,

  /// To a share of matching requests, picked at random.
  percent,
}

/// How often a rule applies: always, the next N matching requests, or a
/// percentage of them.
@immutable
class DioLensSimulationLimit {
  /// Creates a limit.
  const DioLensSimulationLimit({
    this.mode = DioLensSimulationLimitMode.always,
    this.count = 3,
    int? remaining,
    this.percent = 30,
  }) : remaining = remaining ?? count;

  /// Every matching request.
  const DioLensSimulationLimit.always() : this();

  /// The next [count] matching requests.
  const DioLensSimulationLimit.next(int count)
    : this(mode: DioLensSimulationLimitMode.next, count: count);

  /// [percent] percent of matching requests.
  const DioLensSimulationLimit.percent(int percent)
    : this(mode: DioLensSimulationLimitMode.percent, percent: percent);

  /// Reads a limit written by [toJson].
  factory DioLensSimulationLimit.fromJson(Map<String, dynamic> json) {
    final count = (json['count'] as num? ?? 3).toInt();
    return DioLensSimulationLimit(
      mode: _enumByName(
        DioLensSimulationLimitMode.values,
        json['mode'],
        DioLensSimulationLimitMode.always,
      ),
      count: count,
      remaining: (json['remaining'] as num? ?? count).toInt(),
      percent: (json['percent'] as num? ?? 30).toInt(),
    );
  }

  /// Which kind of limit.
  final DioLensSimulationLimitMode mode;

  /// N for [DioLensSimulationLimitMode.next].
  final int count;

  /// How many of the next [count] are left.
  final int remaining;

  /// Share of requests for [DioLensSimulationLimitMode.percent], 1 to 100.
  final int percent;

  /// A copy with the given fields replaced.
  DioLensSimulationLimit copyWith({
    DioLensSimulationLimitMode? mode,
    int? count,
    int? remaining,
    int? percent,
  }) => DioLensSimulationLimit(
    mode: mode ?? this.mode,
    count: count ?? this.count,
    remaining: remaining ?? this.remaining,
    percent: percent ?? this.percent,
  );

  /// JSON for storage and export.
  Map<String, dynamic> toJson() => {
    'mode': mode.name,
    'count': count,
    'remaining': remaining,
    'percent': percent,
  };

  @override
  bool operator ==(Object other) =>
      other is DioLensSimulationLimit &&
      other.mode == mode &&
      other.count == count &&
      other.remaining == remaining &&
      other.percent == percent;

  @override
  int get hashCode => Object.hash(mode, count, remaining, percent);
}

/// A rule that fakes what an API returns for matching requests: a delay, an
/// HTTP error, a network failure, a malformed body or a mock response.
/// Rules are made in the Simulations tab, or passed to `DioLens.init`.
@immutable
class DioLensSimulationRule {
  /// Creates a rule.
  const DioLensSimulationRule({
    required this.id,
    required this.name,
    required this.match,
    this.enabled = true,
    this.behavior = DioLensSimulationBehavior.httpError,
    this.statusCode,
    this.responseHeaders = const [],
    this.bodyType = DioLensSimulatedBodyType.none,
    this.body = '',
    this.formFields = const [],
    this.bodyFile,
    this.request = const DioLensRequestRewrite(),
    this.networkFailure = DioLensNetworkFailure.connectionTimeout,
    this.waitForTimeout = true,
    this.malformedBody = DioLensMalformedBody.invalidJson,
    this.corruptRealResponse = false,
    this.delay,
    this.limit = const DioLensSimulationLimit(),
    this.hits = 0,
    this.lastFiredAt,
    this.createdAt,
    this.sourceRequestId,
    this.kind = DioLensSimulationKind.http,
    this.graphqlErrors = const [],
    this.graphqlPartial = false,
  });

  /// A GraphQL rule that answers matching operations without calling the
  /// server: [data] (JSON text) when there are no [errors], [errors] with
  /// `data: null`, or both when [partial].
  factory DioLensSimulationRule.graphql({
    required String id,
    required DioLensSimulationMatch match,
    String data = '',
    List<DioLensGraphQLError> errors = const [],
    bool partial = false,
    int statusCode = 200,
    String? name,
    List<DioLensHeaderEdit> responseHeaders = const [],
    DioLensSimulationDelay? delay,
  }) => DioLensSimulationRule(
    id: id,
    name: name ?? match.label,
    match: match.isGraphQL ? match : match.copyWith(graphqlOnly: true),
    kind: DioLensSimulationKind.graphql,
    behavior: DioLensSimulationBehavior.mockResponse,
    statusCode: statusCode,
    bodyType: DioLensSimulatedBodyType.json,
    body: data,
    graphqlErrors: errors,
    graphqlPartial: partial,
    responseHeaders: responseHeaders,
    delay: delay,
  );

  /// A rule that answers matching requests with [statusCode], without calling
  /// the server.
  factory DioLensSimulationRule.httpError({
    required String id,
    required DioLensSimulationMatch match,
    int statusCode = 500,
    String? name,
    DioLensSimulatedBodyType bodyType = DioLensSimulatedBodyType.none,
    String body = '',
    List<DioLensHeaderEdit> responseHeaders = const [],
  }) => DioLensSimulationRule(
    id: id,
    name: name ?? match.label,
    match: match,
    statusCode: statusCode,
    bodyType: bodyType,
    body: body,
    responseHeaders: responseHeaders,
  );

  /// A rule that answers matching requests with a made-up response.
  factory DioLensSimulationRule.mockResponse({
    required String id,
    required DioLensSimulationMatch match,
    String body = '',
    int statusCode = 200,
    String? name,
    DioLensSimulatedBodyType bodyType = DioLensSimulatedBodyType.json,
    List<DioLensFormField> formFields = const [],
    DioLensFormFile? bodyFile,
    List<DioLensHeaderEdit> responseHeaders = const [],
    DioLensSimulationDelay? delay,
  }) => DioLensSimulationRule(
    id: id,
    name: name ?? match.label,
    match: match,
    behavior: DioLensSimulationBehavior.mockResponse,
    statusCode: statusCode,
    bodyType: bodyType,
    body: body,
    formFields: formFields,
    bodyFile: bodyFile,
    responseHeaders: responseHeaders,
    delay: delay,
  );

  /// A rule that calls the server for real after changing the request:
  /// redirecting it, rewriting its path, query, headers, body or method.
  factory DioLensSimulationRule.rewrite({
    required String id,
    required DioLensSimulationMatch match,
    required DioLensRequestRewrite request,
    String? name,
    int? statusCode,
    List<DioLensHeaderEdit> responseHeaders = const [],
    DioLensSimulationDelay? delay,
  }) => DioLensSimulationRule(
    id: id,
    name: name ?? match.label,
    match: match,
    behavior: DioLensSimulationBehavior.realResponse,
    statusCode: statusCode,
    responseHeaders: responseHeaders,
    request: request,
    delay: delay,
  );

  /// Reads a rule written by [toJson].
  factory DioLensSimulationRule.fromJson(Map<String, dynamic> json) {
    final match = DioLensSimulationMatch.fromJson(
      (json['match'] as Map?)?.cast<String, dynamic>() ?? const {},
    );
    return DioLensSimulationRule(
      id: json['id'] as String? ?? '',
      name: json['name'] as String? ?? match.label,
      enabled: json['enabled'] as bool? ?? true,
      match: match,
      behavior: _enumByName(
        DioLensSimulationBehavior.values,
        json['behavior'],
        DioLensSimulationBehavior.httpError,
      ),
      statusCode: (json['status'] as num?)?.toInt(),
      responseHeaders: [
        for (final e in json['response_headers'] as List? ?? const [])
          DioLensHeaderEdit.fromJson((e as Map).cast<String, dynamic>()),
      ],
      bodyType: _enumByName(
        DioLensSimulatedBodyType.values,
        json['body_type'],
        DioLensSimulatedBodyType.none,
      ),
      body: json['body'] as String? ?? '',
      formFields: [
        for (final f in json['form_fields'] as List? ?? const [])
          DioLensFormField.fromJson((f as Map).cast<String, dynamic>()),
      ],
      bodyFile: switch (json['body_file']) {
        final Map<dynamic, dynamic> f => DioLensFormFile.fromJson(
          f.cast<String, dynamic>(),
        ),
        _ => null,
      },
      request: switch (json['request']) {
        final Map<dynamic, dynamic> r => DioLensRequestRewrite.fromJson(
          r.cast<String, dynamic>(),
        ),
        _ => const DioLensRequestRewrite(),
      },
      networkFailure: _enumByName(
        DioLensNetworkFailure.values,
        json['network_failure'],
        DioLensNetworkFailure.connectionTimeout,
      ),
      waitForTimeout: json['wait_for_timeout'] as bool? ?? true,
      malformedBody: _enumByName(
        DioLensMalformedBody.values,
        json['malformed_body'],
        DioLensMalformedBody.invalidJson,
      ),
      corruptRealResponse: json['corrupt_real_response'] as bool? ?? false,
      delay: switch (json['delay']) {
        final Map<dynamic, dynamic> d => DioLensSimulationDelay.fromJson(
          d.cast<String, dynamic>(),
        ),
        _ => null,
      },
      limit: switch (json['limit']) {
        final Map<dynamic, dynamic> l => DioLensSimulationLimit.fromJson(
          l.cast<String, dynamic>(),
        ),
        _ => const DioLensSimulationLimit(),
      },
      hits: (json['hits'] as num? ?? 0).toInt(),
      lastFiredAt: DateTime.tryParse(json['last_fired_at'] as String? ?? ''),
      createdAt: DateTime.tryParse(json['created_at'] as String? ?? ''),
      sourceRequestId: json['source_request_id'] as String?,
      // Rules written before GraphQL support have no kind: they are HTTP.
      kind: _enumByName(
        DioLensSimulationKind.values,
        json['kind'],
        DioLensSimulationKind.http,
      ),
      graphqlErrors: [
        for (final e in json['graphql_errors'] as List? ?? const [])
          if (e is Map) DioLensGraphQLError.fromJson(e.cast<String, dynamic>()),
      ],
      graphqlPartial: json['graphql_partial'] as bool? ?? false,
    );
  }

  /// Reads rules from an export made by Dio Lens (or a plain JSON list of
  /// rules), e.g. a file kept in the app's assets to seed `DioLens.init`.
  /// Throws a [FormatException] when [json] is not one.
  static List<DioLensSimulationRule> listFromJson(String json) {
    final Object? data;
    try {
      data = jsonDecode(json);
    } on FormatException catch (e) {
      throw FormatException('Invalid JSON: ${e.message}');
    }
    final list = switch (data) {
      {'kind': 'dio_lens.simulations', 'rules': final List<dynamic> rules} =>
        rules,
      final List<dynamic> rules => rules,
      _ => throw const FormatException('Not a Dio Lens simulations file'),
    };
    return [
      for (final r in list)
        if (r is Map) DioLensSimulationRule.fromJson(r.cast<String, dynamic>()),
    ];
  }

  /// Unique id.
  final String id;

  /// Name shown in the Simulations tab and on simulated requests.
  final String name;

  /// Whether the rule applies.
  final bool enabled;

  /// Which requests it applies to.
  final DioLensSimulationMatch match;

  /// What it does.
  final DioLensSimulationBehavior behavior;

  /// Status code of the response; null keeps the real one (only with
  /// [DioLensSimulationBehavior.realResponse], or a malformed body that
  /// corrupts the real response). Unused by network failures.
  final int? statusCode;

  /// Changes to the response headers, applied in order.
  final List<DioLensHeaderEdit> responseHeaders;

  /// Body type of a made-up response (HTTP error or mock response).
  final DioLensSimulatedBodyType bodyType;

  /// Text of a made-up JSON, text or HTML body.
  final String body;

  /// Fields of a made-up URL-encoded or multipart body.
  final List<DioLensFormField> formFields;

  /// The file of a made-up [DioLensSimulatedBodyType.file] body.
  final DioLensFormFile? bodyFile;

  /// Changes to the request before it is sent; only used when the server is
  /// called ([callsServer]).
  final DioLensRequestRewrite request;

  /// The made-up response body as one value.
  DioLensSimulatedBody get responseBody => DioLensSimulatedBody(
    type: bodyType,
    text: body,
    fields: formFields,
    file: bodyFile,
  );

  /// Total size of the files the rule holds, in bytes.
  int get fileBytes => responseBody.fileBytes + (request.body?.fileBytes ?? 0);

  /// The rule without data its settings don't use: body parts of another
  /// body type, and values of Remove edits.
  DioLensSimulationRule get trimmed {
    List<DioLensHeaderEdit> edits(List<DioLensHeaderEdit> list) => [
      for (final e in list)
        e.op == DioLensHeaderOp.remove ? e.copyWith(value: '') : e,
    ];
    final body = responseBody.trimmed;
    final graphql = isGraphQL;
    return copyWith(
      body: body.text,
      formFields: body.fields,
      bodyFile: body.file,
      clearBodyFile: body.file == null,
      responseHeaders: edits(responseHeaders),
      request: request.copyWith(
        headers: edits(request.headers),
        query: edits(request.query),
        body: request.body?.trimmed,
        // GraphQL changes only apply to GraphQL rules.
        variables: graphql ? edits(request.variables) : const [],
        clearSendAs: !graphql,
        // A GraphQL rule picks its method with Send as.
        clearMethod: graphql && request.sendAs != null,
      ),
      match: graphql
          ? match
          : match.copyWith(
              graphqlOnly: false,
              clearOperationType: true,
              clearOperationName: true,
            ),
      graphqlErrors:
          graphql && behavior == DioLensSimulationBehavior.mockResponse
          ? [
              for (final e in graphqlErrors)
                if (e.message.trim().isNotEmpty) e,
            ]
          : const [],
      graphqlPartial: graphql && graphqlPartial,
    );
  }

  /// Names of files whose content is missing (after an import without
  /// files).
  List<String> get missingFiles => [
    ...responseBody.missingFiles,
    ...?request.body?.missingFiles,
  ];

  /// How many header and query values were exported as `[REDACTED]` and must
  /// be filled in.
  int get redactedValues =>
      [
            ...responseHeaders,
            ...request.headers,
            ...request.query,
            ...request.variables,
          ]
          .where(
            (e) => e.op != DioLensHeaderOp.remove && e.value == redactedValue,
          )
          .length;

  /// Placeholder of a value masked on export.
  static const String redactedValue = '[REDACTED]';

  /// Whether the rule needs editing before it can be turned on: redacted
  /// values or missing files from an import.
  bool get needsAttention => redactedValues > 0 || missingFiles.isNotEmpty;

  /// How a [DioLensSimulationBehavior.networkFailure] fails.
  final DioLensNetworkFailure networkFailure;

  /// Whether a simulated timeout waits for the request's own timeout before
  /// failing; otherwise it fails at once.
  final bool waitForTimeout;

  /// The broken body of a [DioLensSimulationBehavior.malformedBody].
  final DioLensMalformedBody malformedBody;

  /// Whether a malformed body corrupts the real response instead of making
  /// one up.
  final bool corruptRealResponse;

  /// Wait before answering; null answers at once.
  final DioLensSimulationDelay? delay;

  /// How often the rule applies.
  final DioLensSimulationLimit limit;

  /// How many times the rule fired.
  final int hits;

  /// When the rule last fired; null when it never did.
  final DateTime? lastFiredAt;

  /// When the rule was made.
  final DateTime? createdAt;

  /// The captured request the rule was made from, if any.
  final String? sourceRequestId;

  /// HTTP or GraphQL. A GraphQL rule's mock response is a GraphQL answer
  /// built from [body] (the data), [graphqlErrors] and [graphqlPartial].
  final DioLensSimulationKind kind;

  /// The errors a GraphQL mock response returns; empty for none.
  final List<DioLensGraphQLError> graphqlErrors;

  /// Whether a GraphQL mock response with [graphqlErrors] still returns the
  /// data. Without it the data is null.
  final bool graphqlPartial;

  /// Whether this is a GraphQL rule.
  bool get isGraphQL => kind == DioLensSimulationKind.graphql;

  /// Whether the response is a GraphQL answer built by
  /// [graphqlResponseBody].
  bool get buildsGraphQLResponse =>
      isGraphQL && behavior == DioLensSimulationBehavior.mockResponse;

  /// The GraphQL answer of a GraphQL mock response, as JSON text, with the
  /// endpoint's key names: the data from [body] when there are no errors or
  /// [graphqlPartial] is on (null otherwise), then the errors.
  String graphqlResponseBody({
    String dataKey = 'data',
    String errorsKey = 'errors',
    String errorCodeKey = 'code',
  }) {
    Object? data;
    if (graphqlErrors.isEmpty || graphqlPartial) {
      final text = body.trim();
      if (text.isNotEmpty) {
        try {
          data = jsonDecode(text);
        } on FormatException {
          data = text;
        }
      }
    }
    return const JsonEncoder.withIndent('  ').convert({
      dataKey: data,
      if (graphqlErrors.isNotEmpty)
        errorsKey: [
          for (final e in graphqlErrors)
            e.toResponse(errorCodeKey: errorCodeKey),
        ],
    });
  }

  /// Whether the server is called for real.
  bool get callsServer =>
      behavior == DioLensSimulationBehavior.realResponse ||
      (behavior == DioLensSimulationBehavior.malformedBody &&
          corruptRealResponse);

  /// Whether the status can stay the real one.
  bool get canKeepRealStatus => callsServer;

  /// Whether the rule changes anything; a real response with no delay, status
  /// or header change does nothing.
  bool get changesSomething =>
      behavior != DioLensSimulationBehavior.realResponse ||
      delay != null ||
      statusCode != null ||
      !request.isEmpty ||
      responseHeaders.any((e) => e.enabled && e.name.trim().isNotEmpty);

  /// A copy with the given fields replaced; [clearStatusCode],
  /// [clearDelay] set those to null.
  DioLensSimulationRule copyWith({
    String? id,
    String? name,
    bool? enabled,
    DioLensSimulationMatch? match,
    DioLensSimulationBehavior? behavior,
    int? statusCode,
    bool clearStatusCode = false,
    List<DioLensHeaderEdit>? responseHeaders,
    DioLensSimulatedBodyType? bodyType,
    String? body,
    List<DioLensFormField>? formFields,
    DioLensFormFile? bodyFile,
    bool clearBodyFile = false,
    DioLensRequestRewrite? request,
    DioLensNetworkFailure? networkFailure,
    bool? waitForTimeout,
    DioLensMalformedBody? malformedBody,
    bool? corruptRealResponse,
    DioLensSimulationDelay? delay,
    bool clearDelay = false,
    DioLensSimulationLimit? limit,
    int? hits,
    DateTime? lastFiredAt,
    DateTime? createdAt,
    String? sourceRequestId,
    DioLensSimulationKind? kind,
    List<DioLensGraphQLError>? graphqlErrors,
    bool? graphqlPartial,
  }) => DioLensSimulationRule(
    id: id ?? this.id,
    name: name ?? this.name,
    enabled: enabled ?? this.enabled,
    match: match ?? this.match,
    behavior: behavior ?? this.behavior,
    statusCode: clearStatusCode ? null : statusCode ?? this.statusCode,
    responseHeaders: responseHeaders ?? this.responseHeaders,
    bodyType: bodyType ?? this.bodyType,
    body: body ?? this.body,
    formFields: formFields ?? this.formFields,
    bodyFile: clearBodyFile ? null : bodyFile ?? this.bodyFile,
    request: request ?? this.request,
    networkFailure: networkFailure ?? this.networkFailure,
    waitForTimeout: waitForTimeout ?? this.waitForTimeout,
    malformedBody: malformedBody ?? this.malformedBody,
    corruptRealResponse: corruptRealResponse ?? this.corruptRealResponse,
    delay: clearDelay ? null : delay ?? this.delay,
    limit: limit ?? this.limit,
    hits: hits ?? this.hits,
    lastFiredAt: lastFiredAt ?? this.lastFiredAt,
    createdAt: createdAt ?? this.createdAt,
    sourceRequestId: sourceRequestId ?? this.sourceRequestId,
    kind: kind ?? this.kind,
    graphqlErrors: graphqlErrors ?? this.graphqlErrors,
    graphqlPartial: graphqlPartial ?? this.graphqlPartial,
  );

  /// JSON for storage and export; without [withBytes] file contents are
  /// left out and the files marked missing.
  Map<String, dynamic> toJson({bool withBytes = true}) => {
    'id': id,
    'name': name,
    'enabled': enabled,
    'match': match.toJson(),
    'behavior': behavior.name,
    if (statusCode != null) 'status': statusCode,
    if (responseHeaders.isNotEmpty)
      'response_headers': [for (final e in responseHeaders) e.toJson()],
    if (bodyType != DioLensSimulatedBodyType.none) 'body_type': bodyType.name,
    if (body.isNotEmpty) 'body': body,
    if (formFields.isNotEmpty)
      'form_fields': [
        for (final f in formFields) f.toJson(withBytes: withBytes),
      ],
    if (bodyFile != null) 'body_file': bodyFile!.toJson(withBytes: withBytes),
    if (request.toJson().isNotEmpty)
      'request': request.toJson(withBytes: withBytes),
    'network_failure': networkFailure.name,
    'wait_for_timeout': waitForTimeout,
    'malformed_body': malformedBody.name,
    'corrupt_real_response': corruptRealResponse,
    if (delay != null) 'delay': delay!.toJson(),
    'limit': limit.toJson(),
    if (hits > 0) 'hits': hits,
    if (lastFiredAt != null) 'last_fired_at': lastFiredAt!.toIso8601String(),
    if (createdAt != null) 'created_at': createdAt!.toIso8601String(),
    if (sourceRequestId != null) 'source_request_id': sourceRequestId,
    if (isGraphQL) 'kind': kind.name,
    if (graphqlErrors.isNotEmpty)
      'graphql_errors': [for (final e in graphqlErrors) e.toJson()],
    if (graphqlPartial) 'graphql_partial': true,
  };

  @override
  bool operator ==(Object other) =>
      other is DioLensSimulationRule &&
      other.id == id &&
      other.name == name &&
      other.enabled == enabled &&
      other.match == match &&
      other.behavior == behavior &&
      other.statusCode == statusCode &&
      listEquals(other.responseHeaders, responseHeaders) &&
      other.bodyType == bodyType &&
      other.body == body &&
      listEquals(other.formFields, formFields) &&
      other.bodyFile == bodyFile &&
      other.request == request &&
      other.networkFailure == networkFailure &&
      other.waitForTimeout == waitForTimeout &&
      other.malformedBody == malformedBody &&
      other.corruptRealResponse == corruptRealResponse &&
      other.delay == delay &&
      other.limit == limit &&
      other.hits == hits &&
      other.lastFiredAt == lastFiredAt &&
      other.createdAt == createdAt &&
      other.sourceRequestId == sourceRequestId &&
      other.kind == kind &&
      listEquals(other.graphqlErrors, graphqlErrors) &&
      other.graphqlPartial == graphqlPartial;

  @override
  int get hashCode => Object.hashAll([
    id,
    name,
    enabled,
    match,
    behavior,
    statusCode,
    Object.hashAll(responseHeaders),
    bodyType,
    body,
    Object.hashAll(formFields),
    bodyFile,
    request,
    networkFailure,
    waitForTimeout,
    malformedBody,
    corruptRealResponse,
    delay,
    limit,
    hits,
    lastFiredAt,
    createdAt,
    sourceRequestId,
    kind,
    Object.hashAll(graphqlErrors),
    graphqlPartial,
  ]);
}

T _enumByName<T extends Enum>(List<T> values, Object? name, T fallback) {
  for (final v in values) {
    if (v.name == name) return v;
  }
  return fallback;
}
