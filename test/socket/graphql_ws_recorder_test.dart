import 'dart:async';
import 'dart:convert';

import 'package:dio_lens/dio_lens.dart';
import 'package:dio_lens/src/core/enums/request_state.dart';
import 'package:dio_lens/src/core/runtime/dio_lens_runtime.dart';
import 'package:dio_lens/src/features/request_detail/domain/entities/request_detail_entity.dart';
import 'package:dio_lens/src/features/settings/domain/utils/request_redactor.dart';
import 'package:dio_lens/src/features/socket/data/graphql_ws_parser.dart';
import 'package:dio_lens/src/features/socket/domain/entities/socket_session_entity.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:stream_channel/stream_channel.dart';
import 'package:web_socket_channel/web_socket_channel.dart';

import '../helpers/memory_storage.dart';

const _quiet = DioLensSettings(showBubble: false, showNotification: false);
const _doc =
    r'subscription OnTick($count: Int!, $token: String) { ticks(count: $count) }';

Future<void> _drain() =>
    Future<void>.delayed(const Duration(milliseconds: 400));

/// A fake server: the client's channel is returned by [connect]; frames the
/// app sends arrive on [fromApp], frames sent with [send] reach the app.
class FakeServer {
  final List<StreamChannelController<dynamic>> _sockets = [];
  final List<String> fromApp = [];

  StreamChannelController<dynamic> get socket => _sockets.last;

  Future<StreamChannel<dynamic>> connect(Uri url, Iterable<String> p) async {
    final c = StreamChannelController<dynamic>(sync: true);
    c.local.stream.listen((m) => fromApp.add(m as String));
    _sockets.add(c);
    return c.foreign;
  }

  void send(Map<String, Object?> frame) =>
      socket.local.sink.add(jsonEncode(frame));

  Future<void> drop() => socket.local.sink.close();
}

/// The client side, speaking graphql-transport-ws as dio_graphql does.
class Client {
  Client(this.channel) {
    sub = channel.stream.listen(received.add);
  }

  final StreamChannel<dynamic> channel;
  final List<Object?> received = [];
  late final StreamSubscription<dynamic> sub;

  void send(Map<String, Object?> frame) => channel.sink.add(jsonEncode(frame));

  void subscribe(String id, {int count = 3}) => send({
    'id': id,
    'type': 'subscribe',
    'payload': {
      'query': _doc,
      'operationName': 'OnTick',
      'variables': {'count': count, 'token': 'secret-token'},
    },
  });
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  tearDown(() => DioLensRuntime.current = null);

  late FakeServer server;
  late Client client;
  final url = Uri.parse('ws://api.example.com/graphql');

  Future<void> open({DioLensSettings settings = _quiet, String? name}) async {
    DioLens.init(
      navigatorKey: GlobalKey(),
      storage: MemoryStorage(),
      uiMode: DioLensMode.enabled,
      consoleMode: DioLensMode.disabled,
      settings: settings,
    );
    server = FakeServer();
    final factory = DioLens.webSocketChannel(
      connect: server.connect,
      name: name,
    );
    client = Client(await factory(url, ['graphql-transport-ws']));
    client.send({
      'type': 'connection_init',
      'payload': {'Authorization': 'Bearer abc'},
    });
    server.send({'type': 'connection_ack'});
  }

  Future<List<RequestDetailEntity>> captured() async {
    await _drain();
    return DioLensRuntime.current!.store.getAllRequests();
  }

  group('parser', () {
    test('reads both protocols', () {
      GraphQLWsFrameKind kind(Map<String, Object?> f) =>
          GraphQLWsParser.parse(jsonEncode(f)).kind;
      expect(
        kind({'type': 'subscribe', 'id': '1'}),
        GraphQLWsFrameKind.subscribe,
      );
      expect(kind({'type': 'start', 'id': '1'}), GraphQLWsFrameKind.subscribe);
      expect(kind({'type': 'next', 'id': '1'}), GraphQLWsFrameKind.data);
      expect(kind({'type': 'data', 'id': '1'}), GraphQLWsFrameKind.data);
      expect(kind({'type': 'error', 'id': '1'}), GraphQLWsFrameKind.error);
      expect(kind({'type': 'error'}), GraphQLWsFrameKind.connection);
      expect(
        kind({'type': 'complete', 'id': '1'}),
        GraphQLWsFrameKind.complete,
      );
      expect(kind({'type': 'stop', 'id': '1'}), GraphQLWsFrameKind.complete);
      expect(kind({'type': 'ka'}), GraphQLWsFrameKind.keepAlive);
      expect(kind({'type': 'ping'}), GraphQLWsFrameKind.keepAlive);
      expect(kind({'type': 'connection_ack'}), GraphQLWsFrameKind.connection);
      expect(kind({'type': 'what'}), GraphQLWsFrameKind.unknown);
    });

    test('keeps frames that are not JSON', () {
      final f = GraphQLWsParser.parse('hello');
      expect(f.kind, GraphQLWsFrameKind.unknown);
      expect(f.payload, 'hello');
      expect(f.size, 5);
      expect(
        GraphQLWsParser.parse(utf8.encode('{"type":"ka"}')).kind,
        GraphQLWsFrameKind.keepAlive,
      );
    });
  });

  test('a subscription is one entry with its results', () async {
    await open(name: 'chat');
    client.subscribe('1');
    server.send({
      'id': '1',
      'type': 'next',
      'payload': {
        'data': {'ticks': 1},
      },
    });
    server.send({'type': 'ping'});
    server.send({
      'id': '1',
      'type': 'next',
      'payload': {
        'data': {'ticks': 2},
      },
    });
    var all = await captured();
    expect(all, hasLength(1));
    final live = all.single;
    expect(live.method, 'WS');
    expect(live.state, RequestState.pending);
    expect(live.statusCode, 101);
    expect(live.clientName, 'chat');
    expect(live.graphql?.type, 'subscription');
    expect(live.graphql?.name, 'OnTick');
    expect(live.responseBody, {
      'data': {'ticks': 2},
    });
    final s = live.socket!;
    expect(s.isLive, isTrue);
    expect(s.protocol, 'graphql-transport-ws');
    expect(
      [for (final e in s.events) e.type],
      ['connection_init', 'connection_ack', 'subscribe', 'next', 'next'],
    );
    expect(s.dataCount, 2);

    server.send({'id': '1', 'type': 'complete'});
    all = await captured();
    final done = all.single;
    expect(done.state, RequestState.completed);
    expect(done.socket!.end, SocketEnd.completed);
    expect(done.duration, isNotNull);
    final summary = DioLensRuntime.current!.store.requests.single;
    expect(summary.isSocket, isTrue);
    expect(summary.socketEnd, SocketEnd.completed);
    expect(summary.socketEventCount, 6);
    // The app still gets every frame.
    expect(client.received, hasLength(5));
  });

  test('the app cancelling, and a server error, end the entry', () async {
    await open();
    client.subscribe('1');
    client.subscribe('2');
    client.send({'id': '1', 'type': 'complete'});
    server.send({
      'id': '2',
      'type': 'error',
      'payload': [
        {'message': 'Not allowed'},
      ],
    });
    final all = await captured();
    final byOp = {for (final r in all) r.socket!.operationId: r};
    expect(byOp['1']!.socket!.end, SocketEnd.cancelled);
    expect(byOp['1']!.state, RequestState.completed);
    expect(byOp['2']!.socket!.end, SocketEnd.serverError);
    expect(byOp['2']!.state, RequestState.failed);
    expect(byOp['2']!.errorMessage, 'Not allowed');
    expect(byOp['2']!.socket!.errorCount, 1);
  });

  test('results with errors count as errors', () async {
    await open();
    client.subscribe('1');
    server.send({
      'id': '1',
      'type': 'next',
      'payload': {
        'data': {'ticks': null},
        'errors': [
          {'message': 'tick 3 failed'},
        ],
      },
    });
    final s = (await captured()).single.socket!;
    expect(s.dataCount, 1);
    expect(s.errorCount, 1);
  });

  test(
    'a dropped socket loses the subscription; resubscribing continues it',
    () async {
      await open();
      client.subscribe('1');
      await server.drop();
      var r = (await captured()).single;
      expect(r.state, RequestState.failed);
      expect(r.socket!.end, SocketEnd.connectionLost);
      expect(r.errorMessage, contains('connection closed'));

      // The client reconnects through the same factory and starts it again.
      final factory = DioLens.webSocketChannel(connect: server.connect);
      // A new recorder does not know it: it is a new entry.
      final other = Client(await factory(url, const []));
      other.subscribe('1');
      expect(await captured(), hasLength(2));
    },
  );

  test('the same client resubscribing after a drop keeps one entry', () async {
    DioLens.init(
      navigatorKey: GlobalKey(),
      storage: MemoryStorage(),
      uiMode: DioLensMode.enabled,
      consoleMode: DioLensMode.disabled,
      settings: _quiet,
    );
    server = FakeServer();
    final factory = DioLens.webSocketChannel(connect: server.connect);
    var c = Client(await factory(url, const []));
    c.send({'type': 'connection_init'});
    server.send({'type': 'connection_ack'});
    c.subscribe('7');
    await server.drop();
    await _drain();

    c = Client(await factory(url, const []));
    c.send({'type': 'connection_init'});
    server.send({'type': 'connection_ack'});
    c.subscribe('7');
    server.send({
      'id': '7',
      'type': 'next',
      'payload': {
        'data': {'ticks': 1},
      },
    });
    final all = await captured();
    expect(all, hasLength(1));
    final r = all.single;
    expect(r.state, RequestState.pending);
    expect(r.socket!.isLive, isTrue);
    final types = [for (final e in r.socket!.events) e.type];
    expect(
      types,
      containsAllInOrder([
        'subscribe',
        'close',
        'reconnect',
        'subscribe',
        'next',
      ]),
    );
  });

  test(
    'the app closing the socket normally cancels live subscriptions',
    () async {
      await open();
      client.subscribe('1');
      await (client.channel as WebSocketChannel).sink.close(1000);
      final r = (await captured()).single;
      expect(r.socket!.end, SocketEnd.cancelled);
      expect(r.socket!.closeCode, 1000);
    },
  );

  test('keeps the last events only', () async {
    await open();
    client.subscribe('1');
    for (var i = 0; i < SocketSessionEntity.maxEvents + 50; i++) {
      server.send({
        'id': '1',
        'type': 'next',
        'payload': {
          'data': {'ticks': i},
        },
      });
    }
    final s = (await captured()).single.socket!;
    expect(s.events, hasLength(SocketSessionEntity.maxEvents));
    expect(s.eventCount, SocketSessionEntity.maxEvents + 53);
    expect(s.droppedEvents, 53);
    expect(s.dataCount, SocketSessionEntity.maxEvents + 50);
  });

  test('payloads over the body limit are cut', () async {
    await open(settings: _quiet.copyWith(maxBodyBytes: 64));
    client.subscribe('1');
    server.send({
      'id': '1',
      'type': 'next',
      'payload': {
        'data': {'text': 'x' * 500},
      },
    });
    final r = (await captured()).single;
    final next = r.socket!.events.last;
    expect(next.payload, isA<String>());
    expect(next.payload as String, contains('showing the first'));
  });

  test('the auth token and redacted variables are masked', () async {
    await open(settings: _quiet.copyWith(redactedVariables: const ['token']));
    client.subscribe('1');
    final r = (await captured()).single;
    final masked = RequestRedactor.redact(
      r,
      _quiet.copyWith(redactedVariables: const ['token']),
    );
    final init = masked.socket!.events.first;
    expect(init.type, 'connection_init');
    expect(init.payload, {'Authorization': RequestRedactor.mask});
    final sub = masked.socket!.events.firstWhere((e) => e.type == 'subscribe');
    expect(jsonEncode(sub.payload), isNot(contains('secret-token')));
    expect(jsonEncode(masked.requestBody), isNot(contains('secret-token')));
    // Stored as sent.
    expect(r.socket!.events.first.payload, {'Authorization': 'Bearer abc'});
  });

  test('stays a WebSocketChannel and passes the close code through', () async {
    await open();
    expect(client.channel, isA<WebSocketChannel>());
  });

  test('without recording the socket is returned as it is', () async {
    DioLens.init(
      navigatorKey: GlobalKey(),
      storage: MemoryStorage(),
      uiMode: DioLensMode.disabled,
      consoleMode: DioLensMode.disabled,
    );
    server = FakeServer();
    final channel = await DioLens.webSocketChannel(connect: server.connect)(
      url,
      const [],
    );
    expect(channel, isNot(isA<WebSocketChannel>()));
  });

  test('a subscription still live when the app closed is settled', () async {
    final storage = MemoryStorage();
    DioLens.init(
      navigatorKey: GlobalKey(),
      storage: storage,
      uiMode: DioLensMode.enabled,
      consoleMode: DioLensMode.disabled,
      settings: _quiet,
    );
    server = FakeServer();
    final c = Client(
      await DioLens.webSocketChannel(connect: server.connect)(url, const []),
    );
    c.subscribe('1');
    await _drain();
    DioLensRuntime.current = null;
    DioLens.init(
      navigatorKey: GlobalKey(),
      storage: storage,
      uiMode: DioLensMode.enabled,
      consoleMode: DioLensMode.disabled,
      settings: _quiet,
    );
    final store = DioLensRuntime.current!.store;
    await store.ready;
    expect(store.requests.single.socketEnd, SocketEnd.appClosed);
    await _drain();
    final r = (await store.getAllRequests()).single;
    expect(r.socket!.end, SocketEnd.appClosed);
    expect(r.errorMessage, contains('subscription was live'));
  });
}
