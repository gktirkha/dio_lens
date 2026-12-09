import 'package:flutter/foundation.dart';

/// How a recorded subscription ended.
enum SocketEnd {
  /// The server said it has no more results.
  completed,

  /// The app stopped listening.
  cancelled,

  /// The server answered with an error and stopped.
  serverError,

  /// The socket closed or failed while the subscription was live.
  connectionLost,

  /// The app closed while the subscription was live.
  appClosed;

  /// Short label for rows and boxes.
  String get label => switch (this) {
    SocketEnd.completed => 'Completed',
    SocketEnd.cancelled => 'Cancelled',
    SocketEnd.serverError => 'Error',
    SocketEnd.connectionLost => 'Connection lost',
    SocketEnd.appClosed => 'App closed',
  };

  /// Whether the subscription ended without a problem.
  bool get isClean => this == completed || this == cancelled;

  /// Reads a [name]; null when unknown.
  static SocketEnd? fromName(Object? name) =>
      values.where((e) => e.name == name).firstOrNull;
}

/// Who a recorded frame came from.
enum SocketDirection {
  /// The app sent it.
  sent,

  /// The server sent it.
  received,

  /// About the connection, not one subscription: connect, ack, close.
  connection;

  /// Reads a [name]; [connection] when unknown.
  static SocketDirection fromName(Object? name) =>
      values.where((e) => e.name == name).firstOrNull ?? connection;
}

/// One recorded frame or connection change of a subscription.
@immutable
class SocketEventEntity {
  /// Creates the event.
  const SocketEventEntity({
    required this.at,
    required this.direction,
    required this.type,
    this.payload,
    this.size = 0,
  });

  /// Reads an event written by [toJson].
  factory SocketEventEntity.fromJson(Map<String, dynamic> json) =>
      SocketEventEntity(
        at:
            DateTime.tryParse(json['at'] as String? ?? '') ??
            DateTime.fromMillisecondsSinceEpoch(0),
        direction: SocketDirection.fromName(json['direction']),
        type: json['type'] as String? ?? '',
        payload: json['payload'],
        size: json['size'] as int? ?? 0,
      );

  /// When it happened.
  final DateTime at;

  /// Who it came from.
  final SocketDirection direction;

  /// The protocol message type, e.g. `next`, `error`, `connection_ack`, or
  /// `close` and `reconnect` for connection changes.
  final String type;

  /// Decoded payload: a JSON map or list, text, or null.
  final Object? payload;

  /// Size of the frame in bytes.
  final int size;

  /// Whether it carries a result.
  bool get isData => type == 'next' || type == 'data';

  /// Whether it carries an error.
  bool get isError => type == 'error' || type == 'connection_error';

  /// Whether it is an error, or a result whose `errors` list is not empty.
  bool get hasErrors =>
      isError ||
      (isData &&
          payload is Map &&
          (payload! as Map)['errors'] is List &&
          ((payload! as Map)['errors'] as List).isNotEmpty);

  /// A copy with [payload] replaced.
  SocketEventEntity withPayload(Object? payload) => SocketEventEntity(
    at: at,
    direction: direction,
    type: type,
    payload: payload,
    size: size,
  );

  /// JSON for storage and export.
  Map<String, dynamic> toJson() => {
    'at': at.toIso8601String(),
    'direction': direction.name,
    'type': type,
    'payload': ?payload,
    'size': size,
  };

  @override
  bool operator ==(Object other) =>
      other is SocketEventEntity &&
      other.at == at &&
      other.direction == direction &&
      other.type == type &&
      other.size == size &&
      _deepEquals(other.payload, payload);

  @override
  int get hashCode => Object.hash(at, direction, type, size);
}

/// What was recorded about a GraphQL subscription sent over a WebSocket.
/// Stored with the request it belongs to.
@immutable
class SocketSessionEntity {
  /// Creates the record.
  const SocketSessionEntity({
    required this.protocol,
    required this.operationId,
    required this.connectionId,
    this.events = const [],
    this.eventCount = 0,
    this.dataCount = 0,
    this.errorCount = 0,
    this.bytesReceived = 0,
    this.end,
    this.closeCode,
  });

  /// Reads a record written by [toJson].
  factory SocketSessionEntity.fromJson(Map<String, dynamic> json) =>
      SocketSessionEntity(
        protocol: json['protocol'] as String? ?? '',
        operationId: json['operation_id'] as String? ?? '',
        connectionId: json['connection_id'] as String? ?? '',
        events: [
          for (final e in json['events'] as List? ?? const [])
            if (e is Map) SocketEventEntity.fromJson(e.cast<String, dynamic>()),
        ],
        eventCount: json['event_count'] as int? ?? 0,
        dataCount: json['data_count'] as int? ?? 0,
        errorCount: json['error_count'] as int? ?? 0,
        bytesReceived: json['bytes_received'] as int? ?? 0,
        end: SocketEnd.fromName(json['end']),
        closeCode: json['close_code'] as int?,
      );

  /// Most events kept per subscription; older ones are dropped.
  static const int maxEvents = 200;

  /// The WebSocket sub-protocol, e.g. `graphql-transport-ws`; empty when the
  /// server picked none.
  final String protocol;

  /// The subscription's id in the protocol.
  final String operationId;

  /// The socket it ran on, shared by subscriptions on the same connection.
  final String connectionId;

  /// The last [maxEvents] events, oldest first.
  final List<SocketEventEntity> events;

  /// Every event recorded, including dropped ones.
  final int eventCount;

  /// Results received.
  final int dataCount;

  /// Errors received, counting results that carry errors.
  final int errorCount;

  /// Bytes received for this subscription.
  final int bytesReceived;

  /// How it ended; null while live.
  final SocketEnd? end;

  /// The WebSocket close code, when the socket closed.
  final int? closeCode;

  /// Whether the subscription is still live.
  bool get isLive => end == null;

  /// Events dropped to stay within [maxEvents].
  int get droppedEvents => eventCount - events.length;

  /// A copy with [event] added, keeping the last [maxEvents].
  SocketSessionEntity withEvent(SocketEventEntity event) {
    final kept = [...events, event];
    return copyWith(
      events: kept.length > maxEvents
          ? kept.sublist(kept.length - maxEvents)
          : kept,
      eventCount: eventCount + 1,
      dataCount: dataCount + (event.isData ? 1 : 0),
      errorCount: errorCount + (event.hasErrors ? 1 : 0),
      bytesReceived:
          bytesReceived +
          (event.direction == SocketDirection.sent ? 0 : event.size),
    );
  }

  /// A copy that is live again, for a subscription the app started again
  /// after its connection was lost.
  SocketSessionEntity reopened({required String connectionId}) =>
      SocketSessionEntity(
        protocol: protocol,
        operationId: operationId,
        connectionId: connectionId,
        events: events,
        eventCount: eventCount,
        dataCount: dataCount,
        errorCount: errorCount,
        bytesReceived: bytesReceived,
      );

  /// A copy with the given fields replaced.
  SocketSessionEntity copyWith({
    List<SocketEventEntity>? events,
    int? eventCount,
    int? dataCount,
    int? errorCount,
    int? bytesReceived,
    SocketEnd? end,
    int? closeCode,
  }) => SocketSessionEntity(
    protocol: protocol,
    operationId: operationId,
    connectionId: connectionId,
    events: events ?? this.events,
    eventCount: eventCount ?? this.eventCount,
    dataCount: dataCount ?? this.dataCount,
    errorCount: errorCount ?? this.errorCount,
    bytesReceived: bytesReceived ?? this.bytesReceived,
    end: end ?? this.end,
    closeCode: closeCode ?? this.closeCode,
  );

  /// JSON for storage and export.
  Map<String, dynamic> toJson() => {
    'protocol': protocol,
    'operation_id': operationId,
    'connection_id': connectionId,
    'events': [for (final e in events) e.toJson()],
    'event_count': eventCount,
    'data_count': dataCount,
    'error_count': errorCount,
    'bytes_received': bytesReceived,
    if (end case final end?) 'end': end.name,
    'close_code': ?closeCode,
  };

  @override
  bool operator ==(Object other) =>
      other is SocketSessionEntity &&
      other.protocol == protocol &&
      other.operationId == operationId &&
      other.connectionId == connectionId &&
      listEquals(other.events, events) &&
      other.eventCount == eventCount &&
      other.dataCount == dataCount &&
      other.errorCount == errorCount &&
      other.bytesReceived == bytesReceived &&
      other.end == end &&
      other.closeCode == closeCode;

  @override
  int get hashCode => Object.hash(
    protocol,
    operationId,
    connectionId,
    Object.hashAll(events),
    eventCount,
    end,
    closeCode,
  );
}

bool _deepEquals(Object? a, Object? b) {
  if (a is Map && b is Map) {
    return a.length == b.length &&
        a.keys.every((k) => b.containsKey(k) && _deepEquals(a[k], b[k]));
  }
  if (a is List && b is List) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (!_deepEquals(a[i], b[i])) return false;
    }
    return true;
  }
  return a == b;
}
