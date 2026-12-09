import 'package:flutter/foundation.dart';

import 'dio_lens_simulation_rule.dart';

/// How a rule rewrites the request path.
enum DioLensPathRewriteMode {
  /// Replaces a leading part of the path: `/v1/` → `/v2/`.
  prefix,

  /// Replaces the whole path; `$1`, `$2`… stand for the segments matched by
  /// `*` in the rule's path pattern.
  whole,
}

/// A path change of [DioLensRequestRewrite].
@immutable
class DioLensPathRewrite {
  /// Creates a path rewrite.
  const DioLensPathRewrite({
    this.mode = DioLensPathRewriteMode.prefix,
    this.from = '',
    this.to = '',
  });

  /// Reads a rewrite written by [toJson].
  factory DioLensPathRewrite.fromJson(Map<String, dynamic> json) =>
      DioLensPathRewrite(
        mode: json['mode'] == 'whole'
            ? DioLensPathRewriteMode.whole
            : DioLensPathRewriteMode.prefix,
        from: json['from'] as String? ?? '',
        to: json['to'] as String? ?? '',
      );

  /// Prefix or whole path.
  final DioLensPathRewriteMode mode;

  /// The prefix replaced; `*` matches one segment. Unused for a whole path.
  final String from;

  /// The new prefix, or the new path.
  final String to;

  /// Whether the rewrite changes anything.
  bool get isActive =>
      mode == DioLensPathRewriteMode.whole ? to.isNotEmpty : from.isNotEmpty;

  /// [path] after the rewrite; [pattern] is the rule's path pattern, whose
  /// `*` segments fill `$1`, `$2`….
  String apply(String path, {String pattern = '*'}) {
    if (!isActive) return path;
    if (mode == DioLensPathRewriteMode.whole) {
      final captures = _captures(pattern, path);
      return to.replaceAllMapped(RegExp(r'\$(\d)'), (m) {
        final i = int.parse(m.group(1)!) - 1;
        return i >= 0 && i < captures.length ? captures[i] : m.group(0)!;
      });
    }
    final rx = RegExp('^${from.split('*').map(RegExp.escape).join('([^/]+)')}');
    return rx.hasMatch(path) ? path.replaceFirst(rx, to) : path;
  }

  static List<String> _captures(String pattern, String path) {
    if (!pattern.contains('*')) return const [];
    final a = pattern.split('/'), b = path.split('/');
    return [
      for (var i = 0; i < a.length && i < b.length; i++)
        if (a[i] == '*') b[i],
    ];
  }

  /// A copy with the given fields replaced.
  DioLensPathRewrite copyWith({
    DioLensPathRewriteMode? mode,
    String? from,
    String? to,
  }) => DioLensPathRewrite(
    mode: mode ?? this.mode,
    from: from ?? this.from,
    to: to ?? this.to,
  );

  /// JSON for storage and export.
  Map<String, dynamic> toJson() => {
    'mode': mode.name,
    if (from.isNotEmpty) 'from': from,
    if (to.isNotEmpty) 'to': to,
  };

  /// `/v1/ → /v2/`, or `→ /v2/users/$1`.
  String get label =>
      mode == DioLensPathRewriteMode.whole ? '→ $to' : '$from → $to';

  @override
  bool operator ==(Object other) =>
      other is DioLensPathRewrite &&
      other.mode == mode &&
      other.from == from &&
      other.to == to;

  @override
  int get hashCode => Object.hash(mode, from, to);
}

/// Changes a rule makes to the request before it is sent, like a proxy's map
/// remote and rewrite tools. Only used when the server is really called.
/// Every part is optional; an empty rewrite does nothing.
@immutable
class DioLensRequestRewrite {
  /// Creates a rewrite.
  const DioLensRequestRewrite({
    this.redirectScheme = 'https',
    this.redirectHost = '',
    this.redirectPort,
    this.path = const DioLensPathRewrite(),
    this.query = const [],
    this.headers = const [],
    this.body,
    this.method,
    this.variables = const [],
    this.sendAs,
  });

  /// Reads a rewrite written by [toJson].
  factory DioLensRequestRewrite.fromJson(Map<String, dynamic> json) {
    final redirect = (json['redirect'] as Map?)?.cast<String, dynamic>();
    return DioLensRequestRewrite(
      redirectScheme: redirect?['scheme'] as String? ?? 'https',
      redirectHost: redirect?['host'] as String? ?? '',
      redirectPort: (redirect?['port'] as num?)?.toInt(),
      path: switch (json['path']) {
        final Map<dynamic, dynamic> p => DioLensPathRewrite.fromJson(
          p.cast<String, dynamic>(),
        ),
        _ => const DioLensPathRewrite(),
      },
      query: _edits(json['query']),
      headers: _edits(json['headers']),
      body: switch (json['body']) {
        final Map<dynamic, dynamic> b => DioLensSimulatedBody.fromJson(
          b.cast<String, dynamic>(),
        ),
        _ => null,
      },
      method: json['method'] as String?,
      variables: _edits(json['variables']),
      sendAs: switch (json['send_as']) {
        final Map<dynamic, dynamic> a => DioLensGraphQLSendAs.fromJson(
          a.cast<String, dynamic>(),
        ),
        _ => null,
      },
    );
  }

  static List<DioLensHeaderEdit> _edits(Object? list) => [
    for (final e in list as List? ?? const [])
      DioLensHeaderEdit.fromJson((e as Map).cast<String, dynamic>()),
  ];

  /// `https` or `http`, used with [redirectHost].
  final String redirectScheme;

  /// Host the request is sent to instead; empty keeps the app's host.
  final String redirectHost;

  /// Port used with [redirectHost]; null keeps the scheme's default.
  final int? redirectPort;

  /// Path change.
  final DioLensPathRewrite path;

  /// Query parameter changes: Set, Add or Remove, as for headers.
  final List<DioLensHeaderEdit> query;

  /// Request header changes, applied after every app interceptor ran.
  final List<DioLensHeaderEdit> headers;

  /// A body sent instead of the app's; null keeps it.
  final DioLensSimulatedBody? body;

  /// A method sent instead of the app's; null keeps it. For a GraphQL rule,
  /// [sendAs] sets the method instead.
  final String? method;

  /// GraphQL variable changes, for GraphQL rules: Set (or Add) puts the
  /// variable, its value read as JSON (plain text when it is not JSON);
  /// Remove drops it.
  final List<DioLensHeaderEdit> variables;

  /// How a GraphQL rule re-sends the operation: method, and URL or body; null
  /// keeps how the app sent it.
  final DioLensGraphQLSendAs? sendAs;

  /// Whether the rewrite changes the GraphQL operation's encoding: variables
  /// or [sendAs].
  bool get changesGraphQL =>
      sendAs != null ||
      variables.any((e) => e.enabled && e.name.trim().isNotEmpty);

  /// The URL [uri] is sent to: redirected, with its path and query
  /// rewritten. [pattern] is the rule's path pattern, for `$1` captures.
  Uri applyToUri(Uri uri, {String pattern = '*'}) {
    final newPath = path.apply(
      uri.path.isEmpty ? '/' : uri.path,
      pattern: pattern,
    );
    final edits = [
      for (final e in query)
        if (e.enabled && e.name.trim().isNotEmpty) e,
    ];
    String? q = uri.hasQuery ? uri.query : null;
    if (edits.isNotEmpty) {
      var pairs = queryPairs(uri);
      for (final e in edits) {
        final name = e.name.trim();
        if (e.op != DioLensHeaderOp.add) {
          pairs = [
            for (final p in pairs)
              if (p.$1 != name) p,
          ];
        }
        if (e.op != DioLensHeaderOp.remove) pairs.add((name, e.value));
      }
      q = pairs
          .map(
            (p) =>
                '${Uri.encodeQueryComponent(p.$1)}='
                '${Uri.encodeQueryComponent(p.$2)}',
          )
          .join('&');
    }
    return Uri(
      scheme: redirects ? redirectScheme : uri.scheme,
      host: redirects ? redirectHost.trim() : uri.host,
      port: redirects ? redirectPort : (uri.hasPort ? uri.port : null),
      path: newPath,
      query: q == null || q.isEmpty ? null : q,
    );
  }

  /// The decoded query parameters of [uri], in order, duplicates kept.
  static List<(String, String)> queryPairs(Uri uri) => [
    if (uri.hasQuery)
      for (final pair in uri.query.split('&'))
        if (pair.isNotEmpty)
          switch (pair.indexOf('=')) {
            -1 => (Uri.decodeQueryComponent(pair), ''),
            final i => (
              Uri.decodeQueryComponent(pair.substring(0, i)),
              Uri.decodeQueryComponent(pair.substring(i + 1)),
            ),
          },
  ];

  /// Whether the request is redirected to another host.
  bool get redirects => redirectHost.trim().isNotEmpty;

  /// `staging.example.com:8443`.
  String get redirectLabel =>
      '$redirectHost${redirectPort == null ? '' : ':$redirectPort'}';

  /// Whether the rewrite changes nothing.
  bool get isEmpty => changes.isEmpty;

  /// What changes, e.g. `→ staging.example.com`, `− Authorization`,
  /// `+ page=999`, `Body replaced`.
  List<String> get changes => [
    if (redirects) '→ $redirectLabel',
    if (path.isActive)
      path.mode == DioLensPathRewriteMode.whole
          ? 'Path → ${path.to}'
          : '${path.from} → ${path.to}',
    for (final e in query)
      if (e.enabled && e.name.trim().isNotEmpty)
        e.op == DioLensHeaderOp.remove
            ? '− ${e.name}'
            : '+ ${e.name}=${e.value}',
    for (final e in headers)
      if (e.enabled && e.name.trim().isNotEmpty)
        e.op == DioLensHeaderOp.remove
            ? '− ${e.name}'
            : '+ ${e.name}: ${e.value}',
    if (body != null) 'Body replaced',
    if (method case final m? when m.isNotEmpty) 'Method → $m',
    for (final e in variables)
      if (e.enabled && e.name.trim().isNotEmpty)
        e.op == DioLensHeaderOp.remove
            ? '− \$${e.name.trim()}'
            : '\$${e.name.trim()} = ${e.value}',
    if (sendAs case final a?) 'Send as ${a.label}',
  ];

  /// A copy with the given fields replaced; the `clear` flags set those
  /// fields back to their defaults.
  DioLensRequestRewrite copyWith({
    String? redirectScheme,
    String? redirectHost,
    int? redirectPort,
    bool clearRedirectPort = false,
    DioLensPathRewrite? path,
    List<DioLensHeaderEdit>? query,
    List<DioLensHeaderEdit>? headers,
    DioLensSimulatedBody? body,
    bool clearBody = false,
    String? method,
    bool clearMethod = false,
    List<DioLensHeaderEdit>? variables,
    DioLensGraphQLSendAs? sendAs,
    bool clearSendAs = false,
  }) => DioLensRequestRewrite(
    redirectScheme: redirectScheme ?? this.redirectScheme,
    redirectHost: redirectHost ?? this.redirectHost,
    redirectPort: clearRedirectPort ? null : redirectPort ?? this.redirectPort,
    path: path ?? this.path,
    query: query ?? this.query,
    headers: headers ?? this.headers,
    body: clearBody ? null : body ?? this.body,
    method: clearMethod ? null : method ?? this.method,
    variables: variables ?? this.variables,
    sendAs: clearSendAs ? null : sendAs ?? this.sendAs,
  );

  /// JSON for storage and export.
  Map<String, dynamic> toJson({bool withBytes = true}) => {
    if (redirects)
      'redirect': {
        'scheme': redirectScheme,
        'host': redirectHost,
        if (redirectPort != null) 'port': redirectPort,
      },
    if (path.isActive || path.mode != DioLensPathRewriteMode.prefix)
      'path': path.toJson(),
    if (query.isNotEmpty) 'query': [for (final e in query) e.toJson()],
    if (headers.isNotEmpty) 'headers': [for (final e in headers) e.toJson()],
    if (body != null) 'body': body!.toJson(withBytes: withBytes),
    if (method != null) 'method': method,
    if (variables.isNotEmpty)
      'variables': [for (final e in variables) e.toJson()],
    if (sendAs != null) 'send_as': sendAs!.toJson(),
  };

  @override
  bool operator ==(Object other) =>
      other is DioLensRequestRewrite &&
      other.redirectScheme == redirectScheme &&
      other.redirectHost == redirectHost &&
      other.redirectPort == redirectPort &&
      other.path == path &&
      listEquals(other.query, query) &&
      listEquals(other.headers, headers) &&
      other.body == body &&
      other.method == method &&
      listEquals(other.variables, variables) &&
      other.sendAs == sendAs;

  @override
  int get hashCode => Object.hash(
    redirectScheme,
    redirectHost,
    redirectPort,
    path,
    Object.hashAll(query),
    Object.hashAll(headers),
    body,
    method,
    Object.hashAll(variables),
    sendAs,
  );
}
