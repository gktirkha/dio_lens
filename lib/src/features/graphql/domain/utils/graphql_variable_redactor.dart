import 'dart:convert';

import '../entities/graphql_info_entity.dart';

/// Masks GraphQL variables by name, at any depth, wherever a request carries
/// them: a JSON body (or JSON sent as text), form fields, the `operations`
/// field of a multipart upload, and the `variables` URL parameter of a GET.
///
/// Every method returns its input unchanged (the same instance) when nothing
/// was masked, so callers keep the body exactly as captured.
abstract final class GraphQLVariableRedactor {
  /// [body] (as Dio Lens captures it: a map, a string, or form fields) with
  /// the variables [isRedacted] accepts replaced by [mask].
  static Object? body(
    Object? body, {
    required GraphQLKeyNames keys,
    required bool Function(String name) isRedacted,
    required String mask,
  }) {
    final r = _Run(keys, isRedacted, mask);
    return switch (body) {
      final Map<dynamic, dynamic> form
          when form[keys.operations] is String && form[keys.map] != null =>
        _replace(
          form,
          keys.operations,
          r.jsonText(form[keys.operations] as String),
        ),
      final Map<dynamic, dynamic> map => r.request(map),
      final String text => r.text(text),
      _ => body,
    };
  }

  /// [uri] with the variables in its `variables` parameter masked.
  static Uri uri(
    Uri uri, {
    required GraphQLKeyNames keys,
    required bool Function(String name) isRedacted,
    required String mask,
  }) {
    if (!uri.hasQuery) return uri;
    final params = uri.queryParameters;
    final variables = params[keys.variables];
    if (variables == null) return uri;
    final masked = _Run(keys, isRedacted, mask).variablesText(variables);
    if (identical(masked, variables)) return uri;
    // Rebuilds only the variables pair, so the rest of the query stays as
    // sent.
    final name = Uri.encodeQueryComponent(keys.variables);
    return uri.replace(
      query: [
        for (final pair in uri.query.split('&'))
          if (pair.split('=').first == name)
            '$name=${Uri.encodeQueryComponent(masked)}'
          else
            pair,
      ].join('&'),
    );
  }

  /// [variables] with every entry whose name [isRedacted] accepts replaced by
  /// [mask], at any depth.
  static Object? variables(
    Object? variables, {
    required bool Function(String name) isRedacted,
    required String mask,
  }) => _Run(const GraphQLKeyNames(), isRedacted, mask).value(variables);

  /// Variables sent as JSON [text] (a form field, a URL parameter), masked
  /// and re-encoded; the same text when nothing matched or it is not JSON.
  static String variablesText(
    String text, {
    required bool Function(String name) isRedacted,
    required String mask,
  }) => _Run(const GraphQLKeyNames(), isRedacted, mask).variablesText(text);

  static Map<dynamic, dynamic> _replace(
    Map<dynamic, dynamic> map,
    Object key,
    Object? value,
  ) => identical(map[key], value) ? map : {...map, key: value};
}

class _Run {
  _Run(this.keys, this.isRedacted, this.mask);

  final GraphQLKeyNames keys;
  final bool Function(String name) isRedacted;
  final String mask;

  /// A GraphQL request object, or a batch of them.
  Object? operation(Object? value) => switch (value) {
    final Map<dynamic, dynamic> map => request(map),
    final List<dynamic> list => _list(list, operation),
    _ => value,
  };

  /// `{query, variables, …}` with its variables masked; variables may be an
  /// object or JSON text (form fields).
  Map<dynamic, dynamic> request(Map<dynamic, dynamic> map) {
    final variables = map[keys.variables];
    final masked = variables is String
        ? variablesText(variables)
        : value(variables);
    return GraphQLVariableRedactor._replace(map, keys.variables, masked);
  }

  /// Variables as JSON text, masked and re-encoded; the same text when there
  /// was nothing to mask or it is not JSON.
  String variablesText(String text) {
    final decoded = _decode(text);
    if (decoded == null) return text;
    final masked = value(decoded);
    return identical(masked, decoded) ? text : jsonEncode(masked);
  }

  /// A request object (or batch) as JSON text.
  String jsonText(String text) {
    final decoded = _decode(text);
    if (decoded == null) return text;
    final masked = operation(decoded);
    return identical(masked, decoded) ? text : jsonEncode(masked);
  }

  /// A text body: JSON, or `query=…&variables=…` form fields.
  String text(String text) {
    if (_decode(text) != null) return jsonText(text);
    if (!text.contains('=')) return text;
    final Map<String, String> fields;
    try {
      fields = Uri.splitQueryString(text.trim());
    } on FormatException {
      return text;
    } on ArgumentError {
      return text;
    }
    final variables = fields[keys.variables];
    if (variables == null) return text;
    final masked = variablesText(variables);
    if (identical(masked, variables)) return text;
    return Uri(queryParameters: {...fields, keys.variables: masked}).query;
  }

  /// [v] with every entry whose key [isRedacted] accepts masked, at any depth.
  Object? value(Object? v) {
    switch (v) {
      case final Map<dynamic, dynamic> map:
        Map<dynamic, dynamic>? out;
        for (final e in map.entries) {
          final next = isRedacted('${e.key}') ? mask : value(e.value);
          if (!identical(next, e.value)) {
            (out ??= {...map})[e.key] = next;
          }
        }
        return out ?? map;
      case final List<dynamic> list:
        return _list(list, value);
      default:
        return v;
    }
  }

  static List<dynamic> _list(
    List<dynamic> list,
    Object? Function(Object?) each,
  ) {
    List<dynamic>? out;
    for (var i = 0; i < list.length; i++) {
      final next = each(list[i]);
      if (!identical(next, list[i])) (out ??= [...list])[i] = next;
    }
    return out ?? list;
  }

  static Object? _decode(String text) {
    final t = text.trimLeft();
    if (!t.startsWith('{') && !t.startsWith('[')) return null;
    try {
      return jsonDecode(text);
    } on FormatException {
      return null;
    }
  }
}
