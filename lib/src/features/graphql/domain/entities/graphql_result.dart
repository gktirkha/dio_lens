import 'dart:convert';

import 'package:flutter/foundation.dart';

import 'graphql_info_entity.dart';

/// One entry of a GraphQL response's `errors` list.
@immutable
class GraphQLErrorEntity {
  /// Creates the record.
  const GraphQLErrorEntity({
    required this.message,
    this.code,
    this.path,
    this.locations = const [],
    this.extensions,
  });

  /// Reads an error object, finding its code as dio_graphql's
  /// `GraphQLError.code` does: `extensions[errorCode]`, the error's own
  /// `errorCode` key, then `extensions.code`.
  factory GraphQLErrorEntity.fromJson(
    Map<dynamic, dynamic> json, {
    GraphQLKeyNames keys = const GraphQLKeyNames(),
  }) {
    final extensions = switch (json['extensions']) {
      final Map<dynamic, dynamic> m => m.cast<String, dynamic>(),
      _ => null,
    };
    final code =
        extensions?[keys.errorCode] ??
        json[keys.errorCode] ??
        extensions?['code'];
    return GraphQLErrorEntity(
      message: json['message']?.toString() ?? 'Unknown GraphQL error',
      code: code?.toString(),
      path: switch (json['path']) {
        final List<dynamic> p => List<Object>.unmodifiable(
          p.whereType<Object>(),
        ),
        _ => null,
      },
      locations: [
        for (final l in json['locations'] as List? ?? const [])
          if (l case {'line': final num line, 'column': final num column})
            (line: line.toInt(), column: column.toInt()),
      ],
      extensions: extensions,
    );
  }

  /// The error message.
  final String message;

  /// The error code, such as `UNAUTHENTICATED`; null when there is none.
  final String? code;

  /// The response path of the failed field, such as `['viewer', 'plan']`.
  final List<Object>? path;

  /// Where in the document the error points.
  final List<({int line, int column})> locations;

  /// The error's `extensions`.
  final Map<String, dynamic>? extensions;

  /// [path] joined with dots, such as `viewer.plan`; null when there is none.
  String? get pathText => path?.join('.');

  /// `[CODE] message (path: a.b, at 2:3)`, for logs and reports.
  String get oneLine {
    final where = [
      if (pathText case final p?) 'path: $p',
      for (final l in locations) 'at ${l.line}:${l.column}',
    ];
    return '${code == null ? '' : '[$code] '}$message'
        '${where.isEmpty ? '' : ' (${where.join(', ')})'}';
  }

  /// Message, code, path and locations as JSON, for exports.
  Map<String, Object?> toReport() => {
    'message': message,
    'code': ?code,
    'path': ?path,
    if (locations.isNotEmpty)
      'locations': [
        for (final l in locations) {'line': l.line, 'column': l.column},
      ],
  };
}

/// A GraphQL response read with the endpoint's key names.
@immutable
class GraphQLResult {
  /// Creates the result.
  const GraphQLResult({
    required this.status,
    this.data,
    this.hasDataKey = false,
    this.errors = const [],
    this.extensions,
    this.headResponse = false,
  });

  /// Text Dio Lens appends to a body it cut at the size limit; a cut body
  /// cannot be read, so its GraphQL result is unknown.
  static const truncationMarker = '… Truncated by Dio Lens:';

  /// Reads a captured response [body] (a JSON map or a string); null when it
  /// was cut at the size limit.
  ///
  /// A response to a `HEAD` [method] never has a body, so an empty one is
  /// marked [headResponse]. It reads as [GraphQLStatus.none], unless the
  /// request came from dio_graphql ([fromDioGraphql]), which throws on it:
  /// then it is [GraphQLStatus.invalid].
  static GraphQLResult? read(
    Object? body, {
    GraphQLKeyNames keys = const GraphQLKeyNames(),
    String? method,
    bool fromDioGraphql = false,
  }) {
    if (body is String && body.contains(truncationMarker)) return null;
    if (method?.toUpperCase() == 'HEAD' && (body == null || body == '')) {
      return GraphQLResult(
        status: fromDioGraphql ? GraphQLStatus.invalid : GraphQLStatus.none,
        headResponse: true,
      );
    }
    final map = switch (body) {
      final Map<dynamic, dynamic> m => m,
      final String text => _decodeObject(text),
      _ => null,
    };
    if (map == null) return const GraphQLResult(status: GraphQLStatus.invalid);
    final errors = [
      for (final e in map[keys.errors] as List? ?? const [])
        if (e is Map) GraphQLErrorEntity.fromJson(e, keys: keys),
    ];
    final data = map[keys.data];
    final hasData = data != null;
    return GraphQLResult(
      status: errors.isNotEmpty
          ? (hasData ? GraphQLStatus.partial : GraphQLStatus.error)
          : map.containsKey(keys.data)
          ? GraphQLStatus.success
          : GraphQLStatus.none,
      data: data,
      hasDataKey: map.containsKey(keys.data),
      errors: errors,
      extensions: switch (map[keys.extensions]) {
        final Map<dynamic, dynamic> m => m.cast<String, dynamic>(),
        _ => null,
      },
    );
  }

  /// The overall outcome.
  final GraphQLStatus status;

  /// The response's `data`.
  final Object? data;

  /// Whether the body had a `data` key, even a null one.
  final bool hasDataKey;

  /// The response's errors.
  final List<GraphQLErrorEntity> errors;

  /// The response's `extensions`.
  final Map<String, dynamic>? extensions;

  /// Whether this is the empty response to a `HEAD` request, which by HTTP
  /// never carries a body.
  final bool headResponse;

  /// The outcome in words, such as `Partial: data with 1 error`.
  String get summary {
    final n = errors.length;
    final count = '$n error${n == 1 ? '' : 's'}';
    return switch (status) {
      GraphQLStatus.success => 'Success: data, no errors',
      GraphQLStatus.partial => 'Partial: data with $count',
      GraphQLStatus.error => 'Error: $count, no data',
      GraphQLStatus.none when headResponse =>
        'No body: a HEAD response never has one',
      GraphQLStatus.invalid when headResponse =>
        'No body: a HEAD response never has one, so dio_graphql throws',
      GraphQLStatus.none => 'No data or errors in the body',
      GraphQLStatus.invalid =>
        'Not a GraphQL response: the body is not a JSON object, '
            'so dio_graphql throws',
    };
  }

  static Map<dynamic, dynamic>? _decodeObject(String text) {
    if (text.isEmpty) return null;
    try {
      return switch (jsonDecode(text)) {
        final Map<dynamic, dynamic> m => m,
        _ => null,
      };
    } on FormatException {
      return null;
    }
  }
}
