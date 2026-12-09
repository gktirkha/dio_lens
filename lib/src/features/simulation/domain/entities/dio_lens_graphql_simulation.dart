import 'package:flutter/foundation.dart';

/// What kind of requests a simulation rule is for.
enum DioLensSimulationKind {
  /// Any HTTP request, matched by method, host and path.
  http,

  /// GraphQL requests, matched by operation as well. The rule only matches
  /// requests recognised as GraphQL, and a mock response is built as a
  /// GraphQL answer: data, errors, or both.
  graphql,
}

/// One error of a simulated GraphQL response, as in the `errors` list.
@immutable
class DioLensGraphQLError {
  /// Creates an error.
  const DioLensGraphQLError({required this.message, this.code, this.path});

  /// Reads an error written by [toJson].
  factory DioLensGraphQLError.fromJson(Map<String, dynamic> json) =>
      DioLensGraphQLError(
        message: json['message'] as String? ?? '',
        code: json['code'] as String?,
        path: json['path'] as String?,
      );

  /// The error message.
  final String message;

  /// The error code, sent as `extensions.<errorCode key>`; null or empty
  /// sends none.
  final String? code;

  /// Where the error happened, dotted: `user.posts.0`. Numeric segments are
  /// sent as list indexes. Null or empty sends no path.
  final String? path;

  /// The error as a GraphQL response sends it; [errorCodeKey] is the
  /// endpoint's key for the code in `extensions`.
  Map<String, dynamic> toResponse({String errorCodeKey = 'code'}) => {
    'message': message,
    if (path case final p? when p.trim().isNotEmpty)
      'path': [
        for (final s in p.trim().split('.'))
          if (s.isNotEmpty) int.tryParse(s) ?? s,
      ],
    if (code case final c? when c.trim().isNotEmpty)
      'extensions': {errorCodeKey: c.trim()},
  };

  /// A copy with the given fields replaced.
  DioLensGraphQLError copyWith({String? message, String? code, String? path}) =>
      DioLensGraphQLError(
        message: message ?? this.message,
        code: code ?? this.code,
        path: path ?? this.path,
      );

  /// JSON for storage and export.
  Map<String, dynamic> toJson() => {
    'message': message,
    if (code case final c? when c.isNotEmpty) 'code': c,
    if (path case final p? when p.isNotEmpty) 'path': p,
  };

  @override
  bool operator ==(Object other) =>
      other is DioLensGraphQLError &&
      other.message == message &&
      other.code == code &&
      other.path == path;

  @override
  int get hashCode => Object.hash(message, code, path);
}

/// Where a re-encoded GraphQL request carries its operation.
enum DioLensGraphQLTransport {
  /// In the query string: `query`, `operationName` and `variables`. Files
  /// cannot be sent this way.
  url,

  /// In the body: JSON, or multipart when there are files.
  body,
}

/// How a rule re-sends a GraphQL request: any method, with the operation in
/// the URL or the body, as dio_graphql allows.
@immutable
class DioLensGraphQLSendAs {
  /// Creates a "Send as".
  const DioLensGraphQLSendAs({this.method = 'POST', this.transport});

  /// Reads a "Send as" written by [toJson].
  factory DioLensGraphQLSendAs.fromJson(Map<String, dynamic> json) =>
      DioLensGraphQLSendAs(
        method: (json['method'] as String? ?? 'POST').toUpperCase(),
        transport: switch (json['transport']) {
          'url' => DioLensGraphQLTransport.url,
          'body' => DioLensGraphQLTransport.body,
          _ => null,
        },
      );

  /// The methods offered in the editor.
  static const List<String> methods = [
    'GET',
    'POST',
    'PUT',
    'PATCH',
    'DELETE',
    'QUERY',
    'HEAD',
    'OPTIONS',
  ];

  /// Upper-case HTTP method.
  final String method;

  /// Where the operation goes; null picks the default for [method].
  final DioLensGraphQLTransport? transport;

  /// [transport], or the default for [method]: the URL for GET and HEAD, the
  /// body for the rest.
  DioLensGraphQLTransport get effectiveTransport =>
      transport ??
      (method == 'GET' || method == 'HEAD'
          ? DioLensGraphQLTransport.url
          : DioLensGraphQLTransport.body);

  /// `GET · URL`.
  String get label =>
      '$method · ${effectiveTransport == DioLensGraphQLTransport.url ? 'URL' : 'Body'}';

  /// A copy with the given fields replaced; [clearTransport] goes back to the
  /// method's default.
  DioLensGraphQLSendAs copyWith({
    String? method,
    DioLensGraphQLTransport? transport,
    bool clearTransport = false,
  }) => DioLensGraphQLSendAs(
    method: method ?? this.method,
    transport: clearTransport ? null : transport ?? this.transport,
  );

  /// JSON for storage and export.
  Map<String, dynamic> toJson() => {
    'method': method,
    if (transport != null) 'transport': transport!.name,
  };

  @override
  bool operator ==(Object other) =>
      other is DioLensGraphQLSendAs &&
      other.method == method &&
      other.transport == transport;

  @override
  int get hashCode => Object.hash(method, transport);
}
