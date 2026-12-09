import 'package:flutter/foundation.dart';

/// How a captured request was simulated: the rule and what it did. Stored
/// with the request, so it survives the rule being changed or deleted.
@immutable
class RequestSimulationEntity {
  /// Creates the record.
  const RequestSimulationEntity({
    required this.ruleId,
    required this.ruleName,
    required this.behavior,
    this.effect = '',
    this.headerChanges = const [],
    this.sentAs,
  });

  /// Reads a record written by [toJson].
  factory RequestSimulationEntity.fromJson(Map<String, dynamic> json) =>
      RequestSimulationEntity(
        ruleId: json['rule_id'] as String? ?? '',
        ruleName: json['rule_name'] as String? ?? '',
        behavior: json['behavior'] as String? ?? '',
        effect: json['effect'] as String? ?? '',
        headerChanges: [
          for (final c in json['header_changes'] as List? ?? const [])
            c.toString(),
        ],
        sentAs: switch (json['sent_as']) {
          final Map<dynamic, dynamic> m => RequestSentAsEntity.fromJson(
            m.cast<String, dynamic>(),
          ),
          _ => null,
        },
      );

  /// Id of the rule that fired.
  final String ruleId;

  /// Name of the rule when it fired.
  final String ruleName;

  /// `DioLensSimulationBehavior.name` of the rule when it fired.
  final String behavior;

  /// Short summary of what the rule did, e.g. `503`, `+4 s`, `Timeout`.
  final String effect;

  /// Response header changes, e.g. `+ Retry-After: 30`, `− Cache-Control`.
  final List<String> headerChanges;

  /// What actually went out when the rule changed the request; null when it
  /// went out as the app made it.
  final RequestSentAsEntity? sentAs;

  /// A copy with [sentAs] replaced.
  RequestSimulationEntity withSentAs(RequestSentAsEntity? sentAs) =>
      RequestSimulationEntity(
        ruleId: ruleId,
        ruleName: ruleName,
        behavior: behavior,
        effect: effect,
        headerChanges: headerChanges,
        sentAs: sentAs,
      );

  /// JSON for storage.
  Map<String, dynamic> toJson() => {
    'rule_id': ruleId,
    'rule_name': ruleName,
    'behavior': behavior,
    if (effect.isNotEmpty) 'effect': effect,
    if (headerChanges.isNotEmpty) 'header_changes': headerChanges,
    if (sentAs != null) 'sent_as': sentAs!.toJson(),
  };

  @override
  bool operator ==(Object other) =>
      other is RequestSimulationEntity &&
      other.ruleId == ruleId &&
      other.ruleName == ruleName &&
      other.behavior == behavior &&
      other.effect == effect &&
      listEquals(other.headerChanges, headerChanges) &&
      other.sentAs == sentAs;

  @override
  int get hashCode => Object.hash(
    ruleId,
    ruleName,
    behavior,
    effect,
    Object.hashAll(headerChanges),
    sentAs,
  );
}

const Object _keep = Object();

/// The request as it actually went out after a rule changed it.
@immutable
class RequestSentAsEntity {
  /// Creates the record.
  const RequestSentAsEntity({
    required this.method,
    required this.uri,
    this.headers = const {},
    this.body,
    this.contentType,
    this.bodyReplaced = false,
    this.changes = const [],
  });

  /// Reads a record written by [toJson].
  factory RequestSentAsEntity.fromJson(Map<String, dynamic> json) =>
      RequestSentAsEntity(
        method: json['method'] as String? ?? 'GET',
        uri: Uri.tryParse(json['uri'] as String? ?? '') ?? Uri(),
        headers: {
          for (final e in (json['headers'] as Map? ?? const {}).entries)
            '${e.key}': '${e.value}',
        },
        body: json['body'],
        contentType: json['content_type'] as String?,
        bodyReplaced: json['body_replaced'] as bool? ?? false,
        changes: [
          for (final c in json['changes'] as List? ?? const []) c.toString(),
        ],
      );

  /// Upper-case method sent.
  final String method;

  /// URL sent.
  final Uri uri;

  /// Headers sent.
  final Map<String, String> headers;

  /// The body sent when the rule replaced it; null otherwise.
  final Object? body;

  /// `Content-Type` of a replaced body.
  final String? contentType;

  /// Whether the rule replaced the body.
  final bool bodyReplaced;

  /// What changed, e.g. `→ staging.example.com`, `− Authorization`.
  final List<String> changes;

  /// JSON for storage.
  Map<String, dynamic> toJson() => {
    'method': method,
    'uri': uri.toString(),
    'headers': headers,
    if (body != null) 'body': body,
    if (contentType != null) 'content_type': contentType,
    if (bodyReplaced) 'body_replaced': true,
    if (changes.isNotEmpty) 'changes': changes,
  };

  /// A copy with [uri] and [headers] replaced (to mask values).
  RequestSentAsEntity copyWith({
    Uri? uri,
    Map<String, String>? headers,
    Object? body = _keep,
  }) => RequestSentAsEntity(
    method: method,
    uri: uri ?? this.uri,
    headers: headers ?? this.headers,
    body: identical(body, _keep) ? this.body : body,
    contentType: contentType,
    bodyReplaced: bodyReplaced,
    changes: changes,
  );

  @override
  bool operator ==(Object other) =>
      other is RequestSentAsEntity &&
      other.method == method &&
      other.uri == uri &&
      mapEquals(other.headers, headers) &&
      other.contentType == contentType &&
      other.bodyReplaced == bodyReplaced &&
      listEquals(other.changes, changes);

  @override
  int get hashCode => Object.hash(
    method,
    uri,
    Object.hashAll(headers.entries.map((e) => '${e.key}:${e.value}')),
    contentType,
    bodyReplaced,
    Object.hashAll(changes),
  );
}
