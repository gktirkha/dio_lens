import '../../../graphql/domain/utils/graphql_variable_redactor.dart';
import '../../../request_detail/domain/entities/request_detail_entity.dart';
import '../../../socket/domain/entities/socket_session_entity.dart';
import '../entities/dio_lens_settings.dart';
import '../enums/dio_lens_redaction_target.dart';

/// Masks sensitive values in a captured request before it leaves Dio Lens
/// (export, share), as the redaction settings say.
abstract final class RequestRedactor {
  /// Replaces masked header and query values.
  static const String mask = '[REDACTED]';

  /// The request with redacted headers, query values and GraphQL variables
  /// masked for [target] (the UI by default).
  static RequestDetailEntity redact(
    RequestDetailEntity request,
    DioLensSettings settings, {
    DioLensRedactionTarget target = DioLensRedactionTarget.ui,
  }) {
    Map<String, String> headers(Map<String, String> all) => {
      for (final e in all.entries)
        e.key: settings.isHeaderRedacted(e.key, target: target)
            ? mask
            : e.value,
    };
    Uri url(Uri uri) => !uri.hasQuery || uri.query.isEmpty
        ? uri
        : uri.replace(
            query: [
              for (final pair in uri.query.split('&'))
                if (pair.isNotEmpty) _maskPair(pair, settings, target),
            ].join('&'),
          );
    final variablesMasked = redactVariables(request, settings, target: target);
    final simulation = variablesMasked.simulation;
    final sent = simulation?.sentAs;
    return variablesMasked.copyWith(
      socket: _socket(variablesMasked, settings, target),
      requestHeaders: headers(request.requestHeaders),
      responseHeaders: headers(request.responseHeaders),
      uri: url(variablesMasked.uri),
      simulation: sent == null
          ? simulation
          : simulation!.withSentAs(
              sent.copyWith(uri: url(sent.uri), headers: headers(sent.headers)),
            ),
    );
  }

  /// The request with only its GraphQL variables masked for [target], in the
  /// body, the URL and the body a simulation sent instead; the same request
  /// when it is not GraphQL or nothing matched.
  static RequestDetailEntity redactVariables(
    RequestDetailEntity request,
    DioLensSettings settings, {
    DioLensRedactionTarget target = DioLensRedactionTarget.ui,
  }) {
    final keys = request.graphql?.keys;
    if (keys == null ||
        !settings.redactionTargets.contains(target) ||
        settings.redactedVariables.isEmpty) {
      return request;
    }
    bool isRedacted(String name) =>
        settings.isVariableRedacted(name, target: target);
    Object? body(Object? b) => GraphQLVariableRedactor.body(
      b,
      keys: keys,
      isRedacted: isRedacted,
      mask: mask,
    );
    Uri url(Uri u) => GraphQLVariableRedactor.uri(
      u,
      keys: keys,
      isRedacted: isRedacted,
      mask: mask,
    );
    final simulation = request.simulation;
    final sent = simulation?.sentAs;
    return request.copyWith(
      requestBody: body(request.requestBody),
      uri: url(request.uri),
      simulation: sent == null
          ? simulation
          : simulation!.withSentAs(
              sent.copyWith(
                uri: url(sent.uri),
                body: sent.bodyReplaced ? body(sent.body) : sent.body,
              ),
            ),
    );
  }

  /// The subscription's frames with the subscribe payload's variables masked
  /// like the request body, and `connection_init` values masked by the header
  /// rules (it usually carries the auth token).
  static SocketSessionEntity? _socket(
    RequestDetailEntity request,
    DioLensSettings settings,
    DioLensRedactionTarget target,
  ) {
    final socket = request.socket;
    if (socket == null || !settings.redactionTargets.contains(target)) {
      return socket;
    }
    final keys = request.graphql?.keys;
    Object? init(Object? value) => switch (value) {
      final Map<dynamic, dynamic> m => {
        for (final e in m.entries)
          e.key: settings.isHeaderRedacted('${e.key}', target: target)
              ? mask
              : init(e.value),
      },
      final List<dynamic> l => [for (final v in l) init(v)],
      _ => value,
    };
    return socket.copyWith(
      events: [
        for (final e in socket.events)
          switch (e.type) {
            'connection_init' => e.withPayload(init(e.payload)),
            ('subscribe' || 'start') when keys != null => e.withPayload(
              GraphQLVariableRedactor.body(
                e.payload,
                keys: keys,
                isRedacted: (name) =>
                    settings.isVariableRedacted(name, target: target),
                mask: mask,
              ),
            ),
            _ => e,
          },
      ],
    );
  }

  static String _maskPair(
    String pair,
    DioLensSettings settings,
    DioLensRedactionTarget target,
  ) {
    final i = pair.indexOf('=');
    final key = Uri.decodeQueryComponent(i < 0 ? pair : pair.substring(0, i));
    if (!settings.isQueryParamRedacted(key, target: target)) return pair;
    return '${Uri.encodeQueryComponent(key)}=$mask';
  }
}
