import 'package:dio_lens/dio_lens.dart';
import 'package:dio_lens/src/features/home/presentation/pages/dio_lens_home_page.dart';
import 'package:dio_lens/src/features/request_detail/presentation/pages/request_detail_page.dart';
import 'package:dio_lens/src/features/simulation/presentation/pages/simulation_editor_sheet.dart';
import 'package:dio_lens/src/features/simulation/presentation/pages/simulations_page.dart';
import 'package:dio_lens/src/features/stats/presentation/pages/stats_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/widget_harness.dart';

const _quiet = DioLensSettings(showBubble: false, showNotification: false);

void main() {
  Future<Harness> start(
    WidgetTester tester, {
    DioLensSettings settings = _quiet,
  }) async {
    final h = await Harness.start(tester, settings: settings);
    await h.send((dio) => dio.get('/v1/orders'));
    DioLens.open();
    await h.settle();
    return h;
  }

  testWidgets('the Simulations tab shows only where simulation is allowed', (
    tester,
  ) async {
    await start(tester);
    expect(find.text('Simulations'), findsOneWidget);
    expect(find.text('Simulated'), findsOneWidget, reason: 'filter chip');
  });

  testWidgets('not allowed: no tab, no Simulate, no filter', (tester) async {
    await start(
      tester,
      settings: _quiet.copyWith(allowSimulation: DioLensMode.disabled),
    );
    expect(find.text('Simulations'), findsNothing);
    expect(find.text('Simulated'), findsNothing);
    await tester.tap(find.textContaining('/v1/orders', findRichText: true));
    await tester.pumpAndSettle();
    expect(find.byType(RequestDetailPage), findsOneWidget);
    expect(find.text('Simulate'), findsNothing);
  });

  testWidgets('Simulate makes a rule from the request, and later calls are '
      'faked and marked', (tester) async {
    final h = await start(tester);
    await tester.tap(find.textContaining('/v1/orders', findRichText: true));
    await h.settle();
    await tester.tap(find.text('Simulate'));
    await h.settle();
    expect(find.byType(SimulationEditorSheet), findsOneWidget);
    expect(find.text('This endpoint'), findsOneWidget);

    final editorList = find
        .descendant(
          of: find.byType(SimulationEditorSheet),
          matching: find.byType(Scrollable),
        )
        .first;
    await tester.scrollUntilVisible(
      find.text('503'),
      200,
      scrollable: editorList,
    );
    await tester.tap(find.text('503'));
    await tester.pump();
    expect(find.text('503 Service Unavailable'), findsOneWidget);
    await tester.tap(find.text('Save'));
    await h.settle();
    expect(find.byType(SimulationEditorSheet), findsNothing);

    final rule = DioLens.simulations.value.rules.single;
    expect(rule.statusCode, 503);
    expect(rule.match.label, 'GET api.example.com/v1/orders');
    expect(find.text('Simulating'), findsOneWidget, reason: 'active action');

    final realCalls = h.adapter.requests.length;
    await h.send((dio) => dio.get('/v1/orders'));
    expect(h.adapter.requests.length, realCalls, reason: 'no network call');

    await tester.tap(find.byTooltip('Back to request list'));
    await h.settle();
    expect(find.text('SIM'), findsOneWidget);
    expect(find.textContaining('GET /v1/orders · 503'), findsOneWidget);

    await tester.tap(find.text('SIM'));
    await tester.tap(
      find.textContaining('/v1/orders', findRichText: true).first,
    );
    await h.settle();
    expect(find.text('SIMULATION'), findsOneWidget);
    await tester.tap(find.text('Turn off this rule'));
    await h.settle();
    expect(DioLens.simulations.value.rules.single.enabled, isFalse);
  });

  testWidgets('the Simulations tab turns rules on and off and deletes them', (
    tester,
  ) async {
    final h = await start(tester);
    await DioLens.addSimulation(
      DioLensSimulationRule.httpError(
        id: 'down',
        name: 'Users down',
        match: DioLensSimulationMatch.endpoint(
          'GET',
          'api.example.com',
          '/v1/users/*',
        ),
        statusCode: 503,
      ),
    );
    await tester.tap(find.text('Simulations'));
    await h.settle();
    expect(find.byType(SimulationsPage), findsOneWidget);
    expect(find.text('Users down'), findsOneWidget);
    expect(find.text('Simulation on · 1 rule active'), findsOneWidget);

    await tester.tap(find.bySemanticsLabel('Users down enabled'));
    await h.settle();
    expect(DioLens.simulations.value.rules.single.enabled, isFalse);
    expect(find.text('OFF'), findsOneWidget, reason: 'group');

    await tester.tap(find.text('Simulation on · 0 rules active'));
    await h.settle();
    expect(DioLens.simulations.value.paused, isTrue);
    expect(find.text('Paused'), findsOneWidget);

    await tester.tap(find.byTooltip('Delete Users down'));
    await h.settle();
    expect(DioLens.simulations.value.rules, isEmpty);
    expect(find.text('No simulations yet'), findsOneWidget);
  });

  testWidgets('Stats leaves simulated requests out unless included', (
    tester,
  ) async {
    final h = await start(tester);
    await DioLens.addSimulation(
      DioLensSimulationRule.httpError(
        id: 'r',
        match: DioLensSimulationMatch.endpoint(
          'GET',
          'api.example.com',
          '/v1/users',
        ),
      ),
    );
    await h.send((dio) => dio.get('/v1/users'));
    final home = tester.widget<DioLensHomePage>(find.byType(DioLensHomePage));
    expect(home.simulations, isNotNull);
    await tester.tap(find.text('Stats'));
    await h.settle();
    expect(find.byType(StatsPage), findsOneWidget);
    expect(find.text('Simulated requests are left out'), findsOneWidget);
    expect(find.text('1'), findsWidgets, reason: 'one real request');

    await tester.tap(find.bySemanticsLabel('Include simulated requests'));
    await h.settle();
    expect(DioLens.simulations.value.includeInStats, isTrue);
    expect(find.text('2'), findsWidgets);
  });
}
