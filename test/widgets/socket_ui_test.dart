import 'package:dio_lens/dio_lens.dart';
import 'package:dio_lens/src/features/request_detail/domain/entities/request_detail_entity.dart';
import 'package:dio_lens/src/features/socket/domain/entities/socket_session_entity.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/entities.dart';
import '../helpers/widget_harness.dart';

void main() {
  Future<Harness> withRequests(
    WidgetTester tester,
    List<RequestDetailEntity> requests,
  ) async {
    final h = await Harness.start(
      tester,
      settings: const DioLensSettings(
        showBubble: false,
        showNotification: false,
      ),
      onShare: (_) async {},
    );
    await tester.runAsync(() async {
      for (final r in requests) {
        await h.runtime.store.add(r);
      }
    });
    DioLens.open();
    await h.settle();
    return h;
  }

  testWidgets('a subscription row: WS, LIVE, events, no cURL or Replay', (
    tester,
  ) async {
    await withRequests(tester, [
      subscription('s1'),
      subscription('s2', name: 'OnPost', end: SocketEnd.connectionLost),
    ]);
    expect(find.text('WS'), findsNWidgets(2));
    expect(find.text('LIVE'), findsOneWidget);
    expect(find.text('CONNECTION LOST'), findsOneWidget);
    expect(find.textContaining('Live', findRichText: true), findsWidgets);
    expect(
      find.textContaining('6\u00A0events', findRichText: true),
      findsOneWidget,
    );
    expect(
      find.textContaining('7\u00A0events', findRichText: true),
      findsOneWidget,
    );
    expect(find.byTooltip('Copy cURL'), findsNothing);
    expect(find.byTooltip('Replay request'), findsNothing);
    expect(find.byTooltip('Share request'), findsNWidgets(2));
  });

  testWidgets('the detail page: Overview, Request and Events', (tester) async {
    final h = await withRequests(tester, [
      subscription('s1', end: SocketEnd.completed, results: 4),
    ]);
    await tester.tap(find.textContaining('OnTick', findRichText: true).first);
    await h.settle();

    expect(find.text('Events'), findsOneWidget);
    expect(find.text('Response'), findsNothing);
    expect(find.text('Replay'), findsNothing);
    expect(find.text('cURL'), findsNothing);
    expect(find.text('Simulate'), findsNothing);
    expect(find.text('SUBSCRIPTION'), findsOneWidget);
    expect(find.text('COMPLETED'), findsWidgets);
    expect(find.text('graphql-transport-ws'), findsOneWidget);

    await tester.tap(find.text('Events'));
    await h.settle();
    // Newest first: complete, then the four results.
    expect(find.text('complete'), findsOneWidget);
    expect(find.text('next'), findsNWidgets(4));
    expect(find.text('subscribe'), findsOneWidget);

    await tester.tap(find.text('Errors'));
    await h.settle(1);
    expect(find.text('next'), findsOneWidget);
    expect(find.text('subscribe'), findsNothing);

    await tester.tap(find.text('next'));
    await h.settle(1);
    expect(find.textContaining('errors', findRichText: true), findsWidgets);

    await tester.tap(find.text('Connection'));
    await h.settle(1);
    expect(find.text('connection_init'), findsOneWidget);
    expect(find.text('next'), findsNothing);
  });

  testWidgets('the auth token in connection_init is masked', (tester) async {
    final h = await withRequests(tester, [
      subscription('s1', token: 'Bearer super-secret'),
    ]);
    await tester.tap(find.textContaining('OnTick', findRichText: true).first);
    await h.settle();
    await tester.tap(find.text('Events'));
    await h.settle();
    await tester.tap(find.text('Connection'));
    await h.settle(1);
    await tester.tap(find.text('connection_init'));
    await h.settle(1);
    expect(
      find.textContaining('super-secret', findRichText: true),
      findsNothing,
    );
    expect(find.textContaining('[REDACTED]', findRichText: true), findsWidgets);
  });

  testWidgets('events arrive live on an open page', (tester) async {
    final live = subscription('s1', results: 1);
    final h = await withRequests(tester, [live]);
    await tester.tap(find.textContaining('OnTick', findRichText: true).first);
    await h.settle();
    await tester.tap(find.text('Events'));
    await h.settle();
    expect(find.text('next'), findsOneWidget);

    final socket = live.socket!.withEvent(
      SocketEventEntity(
        at: DateTime.now(),
        direction: SocketDirection.received,
        type: 'next',
        payload: const {
          'data': {'ticks': 2},
        },
      ),
    );
    await tester.runAsync(
      () => h.runtime.store.update(live.copyWith(socket: socket)),
    );
    await h.settle();
    expect(find.text('next'), findsNWidgets(2));
  });

  testWidgets('stats leave subscriptions out', (tester) async {
    final h = await withRequests(tester, [
      subscription('s1', end: SocketEnd.completed),
    ]);
    await tester.tap(find.text('Stats'));
    await h.settle();
    expect(find.text('No stats yet'), findsWidgets);
  });
}
