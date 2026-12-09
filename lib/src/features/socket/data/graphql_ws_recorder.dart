import 'dart:async';
import 'dart:convert';
import 'dart:developer';

import 'package:dio/dio.dart' show DioExceptionType;
import 'package:stream_channel/stream_channel.dart';
import 'package:web_socket_channel/web_socket_channel.dart';

import '../../../core/enums/request_state.dart';
import '../../../core/runtime/dio_lens_runtime.dart';
import '../../../core/utils/format_utils.dart';
import '../../graphql/domain/entities/graphql_info_entity.dart';
import '../../graphql/domain/entities/graphql_result.dart';
import '../../graphql/domain/utils/graphql_detector.dart';
import '../../request_detail/domain/entities/request_detail_entity.dart';
import '../domain/entities/socket_session_entity.dart';
import 'graphql_ws_parser.dart';

/// Opens a WebSocket for a GraphQL client.
typedef DioLensChannelConnect = FutureOr<StreamChannel<dynamic>> Function(
  Uri url,
  Iterable<String> protocols,
);

/// Opens WebSockets through [connect] and records the GraphQL subscriptions
/// that run on them, one entry each. One recorder serves one client, so a
/// subscription the client starts again after a reconnect stays one entry.
class GraphQLWsRecorder {
  /// Creates a recorder; [name] tells clients apart, like the interceptor's.
  GraphQLWsRecorder({required this.connect, this.name});

  /// Opens the real socket.
  final DioLensChannelConnect connect;

  /// Name of the client, shown like a Dio's name.
  final String? name;

  /// How often a live subscription is written to storage at most.
  static const Duration writeInterval = Duration(milliseconds: 250);

  final Map<String, _Entry> _live = {};
  final Map<String, _Entry> _lost = {};
  int _connections = 0;

  /// Opens [url] and, when Dio Lens records in this build, records it.
  Future<StreamChannel<dynamic>> call(
    Uri url,
    Iterable<String> protocols,
  ) async {
    final channel = await connect(url, protocols);
    final runtime = DioLensRuntime.current;
    if (runtime == null || !runtime.uiEnabled) return channel;
    final connection = _Connection(
      recorder: this,
      runtime: runtime,
      inner: channel,
      url: url,
      requested: protocols.toList(),
      id: '${++_connections}',
    );
    return _RecordingChannel(channel, connection);
  }
}

class _Entry {
  _Entry(this.request, this.connection);

  RequestDetailEntity request;
  _Connection connection;
  Future<void> writes = Future.value();
  Timer? timer;

  SocketSessionEntity get session => request.socket!;
}

class _Connection {
  _Connection({
    required this.recorder,
    required this.runtime,
    required this.inner,
    required this.url,
    required this.requested,
    required this.id,
  });

  final GraphQLWsRecorder recorder;
  final DioLensRuntime runtime;
  final StreamChannel<dynamic> inner;
  final Uri url;
  final List<String> requested;
  final String id;

  /// connection_init and connection_ack, given to each subscription that
  /// starts on this connection.
  final List<SocketEventEntity> setup = [];
  bool acknowledged = false;
  bool closedByApp = false;
  bool ended = false;

  String get protocol => switch (inner) {
    final WebSocketChannel c when c.protocol != null => c.protocol!,
    _ => requested.isEmpty ? '' : requested.first,
  };

  Iterable<_Entry> get liveHere =>
      recorder._live.values.where((e) => identical(e.connection, this));

  void sent(Object? message) =>
      _guard(() => _frame(GraphQLWsParser.parse(message), sent: true));

  void received(Object? message) =>
      _guard(() => _frame(GraphQLWsParser.parse(message), sent: false));

  void failed(Object error) => _guard(
    () => _close(code: null, reason: '$error', end: SocketEnd.connectionLost),
  );

  void done() => _guard(() {
    final channel = inner;
    _close(
      code: channel is WebSocketChannel ? channel.closeCode : null,
      reason: channel is WebSocketChannel ? channel.closeReason : null,
      end: closedByApp ? SocketEnd.cancelled : SocketEnd.connectionLost,
    );
  });

  /// The client closed the socket: a normal close (1000) with live
  /// subscriptions cancels them; any other code (an ack timeout, say) loses
  /// them, and the client may start them again.
  void closing(int? code) => _guard(() {
    closedByApp = true;
    _close(
      code: code,
      reason: null,
      end: code == null || code == 1000
          ? SocketEnd.cancelled
          : SocketEnd.connectionLost,
    );
  });

  void _frame(GraphQLWsFrame frame, {required bool sent}) {
    final event = SocketEventEntity(
      at: DateTime.now(),
      direction: switch (frame.kind) {
        GraphQLWsFrameKind.connection ||
        GraphQLWsFrameKind.unknown => SocketDirection.connection,
        _ => sent ? SocketDirection.sent : SocketDirection.received,
      },
      type: frame.type,
      payload: _payload(frame),
      size: frame.size,
    );
    final entry = frame.id == null ? null : recorder._live[frame.id];
    switch (frame.kind) {
      case GraphQLWsFrameKind.keepAlive:
        return;
      case GraphQLWsFrameKind.subscribe when sent && frame.id != null:
        _subscribe(frame.id!, event);
      case GraphQLWsFrameKind.data when entry != null:
        _update(
          entry,
          entry.request.copyWith(
            socket: entry.session.withEvent(event),
            responseBody: event.payload,
            responseSize: (entry.request.responseSize ?? 0) + frame.size,
          ),
        );
      case GraphQLWsFrameKind.error when entry != null && !sent:
        final payload = event.payload;
        _end(
          entry,
          event,
          SocketEnd.serverError,
          responseBody: {
            'errors': payload is List ? payload : [payload],
          },
          message: _errorMessage(payload),
        );
      case GraphQLWsFrameKind.complete when entry != null:
        _end(entry, event, sent ? SocketEnd.cancelled : SocketEnd.completed);
      case GraphQLWsFrameKind.connection || GraphQLWsFrameKind.unknown:
        if (frame.type == 'connection_ack') acknowledged = true;
        if (frame.type == 'connection_init' || frame.type == 'connection_ack') {
          setup.add(event);
        }
        for (final e in liveHere.toList()) {
          _update(e, e.request.copyWith(socket: e.session.withEvent(event)));
        }
      case _:
        if (entry != null) {
          _update(
            entry,
            entry.request.copyWith(socket: entry.session.withEvent(event)),
          );
        }
    }
  }

  void _subscribe(String operationId, SocketEventEntity event) {
    final again = recorder._lost.remove(operationId);
    if (again != null) {
      // The client started it again after its connection was lost.
      var session = again.session.reopened(connectionId: id);
      for (final e in [
        SocketEventEntity(
          at: event.at,
          direction: SocketDirection.connection,
          type: 'reconnect',
        ),
        ...setup,
        event,
      ]) {
        session = session.withEvent(e);
      }
      again
        ..connection = this
        ..request = again.request.copyWith(
          state: RequestState.pending,
          socket: session,
          duration: null,
          errorType: null,
          errorMessage: null,
        );
      recorder._live[operationId] = again;
      _console(again, 'started again after a reconnect');
      _write(again);
      return;
    }
    // A new subscription with an id still live replaces it.
    if (recorder._live.remove(operationId) case final old?) {
      _end(old, null, SocketEnd.cancelled);
    }
    final payload = event.payload;
    final graphql =
        GraphQLDetector.detect(
          extra: const {},
          uri: url,
          body: payload,
          contentType: 'application/json',
        ) ??
        const GraphQLInfoEntity(
          type: 'subscription',
          source: GraphQLSource.shape,
        );
    var session = SocketSessionEntity(
      protocol: protocol,
      operationId: operationId,
      connectionId: id,
    );
    for (final e in [...setup, event]) {
      session = session.withEvent(e);
    }
    final entry = _Entry(
      RequestDetailEntity(
        id: runtime.nextRequestId(),
        method: 'WS',
        uri: url,
        startedAt: event.at,
        state: RequestState.pending,
        statusCode: acknowledged ? 101 : null,
        validStatus: acknowledged ? true : null,
        requestSize: event.size,
        requestContentType: 'application/json',
        responseContentType: 'application/json',
        requestBody: payload,
        clientName: recorder.name,
        graphql: graphql,
        socket: session,
      ),
      this,
    );
    recorder._live[operationId] = entry;
    entry.writes = runtime.store.add(entry.request).catchError(_logError);
    _console(entry, 'started');
  }

  void _close({
    required int? code,
    required String? reason,
    required SocketEnd end,
  }) {
    if (ended) return;
    ended = true;
    final event = SocketEventEntity(
      at: DateTime.now(),
      direction: SocketDirection.connection,
      type: 'close',
      payload: {
        'code': ?code,
        if (reason != null && reason.isNotEmpty) 'reason': reason,
      },
    );
    for (final e in liveHere.toList()) {
      _end(
        e,
        event,
        end,
        closeCode: code,
        message: end == SocketEnd.connectionLost
            ? 'The connection closed while the subscription was live'
                  '${code == null ? '' : ' (close code $code)'}.'
            : null,
      );
      // Kept, so the client starting it again continues this entry.
      recorder._lost[e.session.operationId] = e;
    }
  }

  void _end(
    _Entry entry,
    SocketEventEntity? event,
    SocketEnd end, {
    Object? responseBody,
    String? message,
    int? closeCode,
  }) {
    recorder._live.remove(entry.session.operationId);
    var session = entry.session;
    if (event != null) session = session.withEvent(event);
    final request = entry.request;
    entry.request = request.copyWith(
      state: end.isClean ? RequestState.completed : RequestState.failed,
      duration: DateTime.now().difference(request.startedAt),
      responseBody: responseBody ?? request.responseBody,
      errorType: end == SocketEnd.connectionLost
          ? DioExceptionType.connectionError
          : null,
      errorMessage: message,
      socket: session.copyWith(end: end, closeCode: closeCode),
    );
    entry.timer?.cancel();
    entry.timer = null;
    _write(entry);
    final s = entry.session;
    _console(
      entry,
      [
        end.label.toLowerCase(),
        'after ${FormatUtils.duration(entry.request.duration)}',
        '${s.dataCount} result${s.dataCount == 1 ? '' : 's'}',
        ?message,
      ].join(' · '),
    );
  }

  /// One console line per start and end, in builds that print requests.
  void _console(_Entry entry, String what) {
    if (!runtime.consoleEnabled) return;
    final op = entry.request.graphql?.label ?? 'subscription';
    log('⇄ $op $what · ${entry.request.uri}', name: 'dio_lens');
  }

  void _update(_Entry entry, RequestDetailEntity request) {
    entry.request = request;
    entry.timer ??= Timer(GraphQLWsRecorder.writeInterval, () {
      entry.timer = null;
      _write(entry);
    });
  }

  void _write(_Entry entry) {
    final request = entry.request;
    entry.writes = entry.writes
        .then((_) => runtime.store.update(request))
        .catchError(_logError);
  }

  Object? _payload(GraphQLWsFrame frame) {
    final max = runtime.store.settings.value.maxBodyBytes;
    if (max == null || frame.size <= max) return frame.payload;
    final text = switch (frame.payload) {
      final String s => s,
      final p => jsonEncode(p),
    };
    final bytes = utf8.encode(text);
    if (bytes.length <= max) return frame.payload;
    return '${utf8.decode(bytes.sublist(0, max), allowMalformed: true)}\n\n'
        '${GraphQLResult.truncationMarker} showing the first '
        '${FormatUtils.bytes(max)} of ${FormatUtils.bytes(bytes.length)}.';
  }

  static String? _errorMessage(Object? payload) {
    final first = payload is List && payload.isNotEmpty
        ? payload.first
        : payload;
    return switch (first) {
      {'message': final String m} => m,
      final String s => s,
      _ => null,
    };
  }

  static void _guard(void Function() action) {
    try {
      action();
    } on Object catch (e, s) {
      _logError(e, s);
    }
  }

  static void _logError(Object error, [StackTrace? stack]) => log(
    'Recording a subscription failed',
    name: 'dio_lens',
    error: error,
    stackTrace: stack,
  );
}

/// The client's channel: passes every frame through unchanged and reports it
/// to the connection. Stays a [WebSocketChannel], so clients that read the
/// close code still can.
class _RecordingChannel extends StreamChannelMixin<dynamic>
    implements WebSocketChannel {
  _RecordingChannel(this._inner, this._connection);

  final StreamChannel<dynamic> _inner;
  final _Connection _connection;

  WebSocketChannel? get _socket => switch (_inner) {
    final WebSocketChannel c => c,
    _ => null,
  };

  @override
  late final Stream<dynamic> stream = _inner.stream.transform(
    StreamTransformer.fromHandlers(
      handleData: (data, sink) {
        _connection.received(data);
        sink.add(data);
      },
      handleError: (error, stack, sink) {
        _connection.failed(error);
        sink.addError(error, stack);
      },
      handleDone: (sink) {
        _connection.done();
        sink.close();
      },
    ),
  );

  @override
  late final WebSocketSink sink = _RecordingSink(_inner.sink, _connection);

  @override
  String? get protocol => _socket?.protocol;

  @override
  int? get closeCode => _socket?.closeCode;

  @override
  String? get closeReason => _socket?.closeReason;

  @override
  Future<void> get ready => _socket?.ready ?? Future.value();
}

class _RecordingSink implements WebSocketSink {
  _RecordingSink(this._inner, this._connection);

  final StreamSink<dynamic> _inner;
  final _Connection _connection;

  @override
  void add(dynamic data) {
    _connection.sent(data);
    _inner.add(data);
  }

  @override
  void addError(Object error, [StackTrace? stackTrace]) =>
      _inner.addError(error, stackTrace);

  @override
  Future<void> addStream(Stream<dynamic> stream) => _inner.addStream(
    stream.map((data) {
      _connection.sent(data);
      return data;
    }),
  );

  @override
  Future<void> close([int? closeCode, String? closeReason]) {
    _connection.closing(closeCode);
    final inner = _inner;
    return inner is WebSocketSink
        ? inner.close(closeCode, closeReason)
        : inner.close();
  }

  @override
  Future<void> get done => _inner.done;
}
