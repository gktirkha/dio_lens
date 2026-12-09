import 'dart:convert';

/// What a GraphQL-over-WebSocket frame means.
enum GraphQLWsFrameKind {
  /// Starts a subscription: `subscribe` (graphql-transport-ws) or `start`
  /// (subscriptions-transport-ws).
  subscribe,

  /// A result: `next` or `data`.
  data,

  /// An error for one subscription; it ends it.
  error,

  /// The end of a subscription: `complete`, or `stop` from the app.
  complete,

  /// `connection_init`, `connection_ack`, `connection_error`,
  /// `connection_terminate`.
  connection,

  /// `ping`, `pong` and `ka`: counted, not stored.
  keepAlive,

  /// Not JSON, or a type neither protocol has.
  unknown,
}

/// One decoded GraphQL-over-WebSocket frame.
typedef GraphQLWsFrame = ({
  GraphQLWsFrameKind kind,
  String type,
  String? id,
  Object? payload,
  int size,
});

/// Reads frames of graphql-transport-ws and the legacy
/// subscriptions-transport-ws.
abstract final class GraphQLWsParser {
  /// Reads [message], a text or binary frame.
  static GraphQLWsFrame parse(Object? message) {
    final (text, size) = switch (message) {
      final String s => (s, utf8.encode(s).length),
      final List<int> bytes => (
        utf8.decode(bytes, allowMalformed: true),
        bytes.length,
      ),
      _ => ('$message', utf8.encode('$message').length),
    };
    Object? decoded;
    try {
      decoded = jsonDecode(text);
    } on FormatException catch (_) {}
    if (decoded is! Map || decoded['type'] is! String) {
      return (
        kind: GraphQLWsFrameKind.unknown,
        type: 'message',
        id: null,
        payload: decoded ?? text,
        size: size,
      );
    }
    final type = decoded['type'] as String;
    final id = switch (decoded['id']) {
      null => null,
      final Object v => '$v',
    };
    return (
      kind: switch (type) {
        'subscribe' || 'start' => GraphQLWsFrameKind.subscribe,
        'next' || 'data' => GraphQLWsFrameKind.data,
        'error' when id != null => GraphQLWsFrameKind.error,
        'complete' || 'stop' => GraphQLWsFrameKind.complete,
        'ping' || 'pong' || 'ka' => GraphQLWsFrameKind.keepAlive,
        'connection_init' ||
        'connection_ack' ||
        'connection_error' ||
        'connection_terminate' ||
        'error' => GraphQLWsFrameKind.connection,
        _ => GraphQLWsFrameKind.unknown,
      },
      type: type,
      id: id,
      payload: decoded['payload'],
      size: size,
    );
  }
}
