import 'dart:convert';

import 'package:flutter/foundation.dart';

import 'graphql_info_entity.dart';

/// How the GraphQL request was carried.
enum GraphQLTransport {
  /// A JSON object body.
  json,

  /// A JSON object encoded in a string body, such as `text/plain` (dio_graphql
  /// also sends `x-www-form-urlencoded` this way).
  text,

  /// Form fields (`x-www-form-urlencoded` or multipart) named `query`,
  /// `operationName` and `variables`, with the variables as JSON text.
  form,

  /// Multipart `operations` and `map` fields, with file parts.
  multipart,

  /// URL parameters, as GET requests send it.
  url,
}

/// One file part of a multipart GraphQL request.
@immutable
class GraphQLUpload {
  /// Creates the record.
  const GraphQLUpload({
    required this.part,
    required this.paths,
    this.filename,
    this.size,
  });

  /// Name of the multipart field, such as `0`.
  final String part;

  /// Variable paths the file fills, such as `variables.file`. One file can
  /// fill several.
  final List<String> paths;

  /// File name, when captured.
  final String? filename;

  /// File size in bytes, when captured.
  final int? size;
}

/// The GraphQL request read from a captured body or URL: document, operation
/// name, variables and uploads.
@immutable
class GraphQLPayload {
  /// Creates the payload.
  const GraphQLPayload({
    required this.document,
    required this.transport,
    this.operationName,
    this.variables,
    this.uploads = const [],
  });

  /// The GraphQL document.
  final String document;

  /// How the request carried it.
  final GraphQLTransport transport;

  /// The operation name sent with it; null when none was sent.
  final String? operationName;

  /// The variables; null when none were sent.
  final Map<String, dynamic>? variables;

  /// The files of a multipart request.
  final List<GraphQLUpload> uploads;

  /// Reads the payload from a captured request [body] (as Dio Lens stores it:
  /// a JSON map, a string, or a form map of fields and `name (n bytes)` file
  /// summaries) or, when there is none, from the [uri]'s query parameters.
  /// [contentType] tells form fields from a JSON object. Null when neither
  /// carries a GraphQL document.
  static GraphQLPayload? read({
    required Uri uri,
    Object? body,
    String? contentType,
    GraphQLKeyNames keys = const GraphQLKeyNames(),
  }) {
    final type = (contentType ?? '').toLowerCase();
    final isForm =
        type.contains('x-www-form-urlencoded') || type.startsWith('multipart/');
    switch (body) {
      case final Map<dynamic, dynamic> map
          when map[keys.operations] is String && map[keys.map] != null:
        return _multipart(map, keys);
      case final Map<dynamic, dynamic> map:
        return _fromObject(
          map,
          isForm ? GraphQLTransport.form : GraphQLTransport.json,
          keys,
        );
      case final String text:
        return switch (_decode(text)) {
          final Map<dynamic, dynamic> map => _fromObject(
            map,
            GraphQLTransport.text,
            keys,
          ),
          _ => _fromObject(_formFields(text), GraphQLTransport.form, keys),
        };
    }
    if (body != null) return null;
    final params = uri.queryParameters;
    final document = params[keys.query];
    if (document == null || !looksLikeDocument(document)) return null;
    return GraphQLPayload(
      document: document,
      transport: GraphQLTransport.url,
      operationName: params[keys.operationName],
      variables: _variables(params[keys.variables]),
    );
  }

  /// Whether [text] reads as a GraphQL document rather than, say, a search
  /// term sent as `query`: it opens with `{` or a definition keyword and has a
  /// selection set.
  static bool looksLikeDocument(String text) {
    final t = text.replaceAll(RegExp(r'#[^\n]*'), '').trimLeft();
    if (!t.contains('{')) return false;
    return t.startsWith('{') ||
        RegExp(r'^(query|mutation|subscription|fragment)\b').hasMatch(t);
  }

  static GraphQLPayload? _fromObject(
    Map<dynamic, dynamic> map,
    GraphQLTransport transport,
    GraphQLKeyNames keys,
  ) {
    final document = map[keys.query];
    if (document is! String || !looksLikeDocument(document)) return null;
    return GraphQLPayload(
      document: document,
      transport: transport,
      operationName: switch (map[keys.operationName]) {
        final String name when name.isNotEmpty => name,
        _ => null,
      },
      variables: _variables(map[keys.variables]),
    );
  }

  /// Variables as an object, or as JSON text (form fields, URL parameters).
  static Map<String, dynamic>? _variables(Object? value) =>
      switch (value is String ? _decode(value) : value) {
        final Map<dynamic, dynamic> v => v.cast<String, dynamic>(),
        _ => null,
      };

  /// `query=…&variables=…` text; empty when it is not form-encoded.
  static Map<String, String> _formFields(String text) {
    if (!text.contains('=')) return const {};
    try {
      return Uri.splitQueryString(text.trim());
    } on FormatException {
      return const {};
    } on ArgumentError {
      return const {};
    }
  }

  static GraphQLPayload? _multipart(
    Map<dynamic, dynamic> form,
    GraphQLKeyNames keys,
  ) {
    final operations = _decode(form[keys.operations] as String);
    if (operations is! Map) return null;
    final inner = _fromObject(operations, GraphQLTransport.multipart, keys);
    if (inner == null) return null;
    final fileMap = _decode('${form[keys.map]}');
    final uploads = <GraphQLUpload>[
      if (fileMap is Map)
        for (final e in fileMap.entries)
          _upload('${e.key}', e.value, form[e.key]),
    ];
    return GraphQLPayload(
      document: inner.document,
      transport: GraphQLTransport.multipart,
      operationName: inner.operationName,
      variables: inner.variables,
      uploads: uploads,
    );
  }

  static GraphQLUpload _upload(String part, Object? paths, Object? summary) {
    final match = RegExp(r'^(.*) \((\d+) bytes\)$')
        .firstMatch('${summary ?? ''}');
    return GraphQLUpload(
      part: part,
      paths: [
        if (paths is List)
          for (final p in paths) '$p',
      ],
      filename: match?.group(1),
      size: match == null ? null : int.tryParse(match.group(2)!),
    );
  }

  static Object? _decode(String? text) {
    if (text == null || text.isEmpty) return null;
    try {
      return jsonDecode(text);
    } on FormatException {
      return null;
    }
  }
}
