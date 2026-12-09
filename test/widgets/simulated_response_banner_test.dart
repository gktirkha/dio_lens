import 'package:dio/dio.dart';
import 'package:dio_lens/src/core/enums/request_state.dart';
import 'package:dio_lens/src/features/request_detail/domain/entities/request_detail_entity.dart';
import 'package:dio_lens/src/features/request_detail/presentation/widgets/response_tab.dart';
import 'package:dio_lens/src/features/simulation/domain/entities/request_simulation_entity.dart';
import 'package:dio_lens/src/theme/dio_lens_theme_scope.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

RequestDetailEntity request({
  RequestSimulationEntity? simulation,
  RequestState state = RequestState.completed,
}) => RequestDetailEntity(
  id: 'r',
  method: 'GET',
  uri: Uri.parse('https://api.example.com/v1/profile'),
  startedAt: DateTime(2026),
  state: state,
  statusCode: state == RequestState.completed ? 200 : null,
  responseContentType: 'application/json',
  responseBody: {'name': 'Ava'},
  errorType: state == RequestState.failed
      ? DioExceptionType.connectionTimeout
      : null,
  errorMessage: state == RequestState.failed ? 'Timed out' : null,
  simulation: simulation,
);

const _mock = RequestSimulationEntity(
  ruleId: 'r1',
  ruleName: 'Profile mock',
  behavior: 'mockResponse',
  effect: 'Mock 200',
);

Future<void> pump(
  WidgetTester tester,
  RequestDetailEntity request, {
  double width = 420,
  double textScale = 1,
  VoidCallback? onOpenRule,
}) async {
  tester.view
    ..physicalSize = Size(width, 1400)
    ..devicePixelRatio = 1;
  tester.platformDispatcher.textScaleFactorTestValue = textScale;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  await tester.pumpWidget(
    MaterialApp(
      home: DioLensThemeScope(
        child: Material(
          child: ResponseTab(request: request, onOpenRule: onOpenRule),
        ),
      ),
    ),
  );
}

void main() {
  testWidgets('a made-up response says so, with its rule', (t) async {
    var opened = 0;
    await pump(t, request(simulation: _mock), onOpenRule: () => opened++);
    expect(find.text('Simulated response'), findsOneWidget);
    expect(
      find.text("Made up by the rule; the server wasn't called"),
      findsOneWidget,
    );
    expect(
      find.text('Rule Profile mock · Mock 200', findRichText: true),
      findsOneWidget,
    );
    await t.tap(find.text('Rule Profile mock · Mock 200', findRichText: true));
    expect(opened, 1);
  });

  testWidgets('a real response through a rule lists its header changes', (
    t,
  ) async {
    await pump(
      t,
      request(
        simulation: const RequestSimulationEntity(
          ruleId: 'r2',
          ruleName: 'Checkout',
          behavior: 'realResponse',
          headerChanges: ['+ Retry-After: 120', '− Cache-Control'],
        ),
      ),
    );
    expect(find.text('Real response, through a rule'), findsOneWidget);
    expect(find.text('+ Retry-After: 120'), findsOneWidget);
    expect(find.text('− Cache-Control'), findsOneWidget);
  });

  testWidgets('a simulated failure shows the banner above the error', (
    t,
  ) async {
    await pump(
      t,
      request(
        state: RequestState.failed,
        simulation: const RequestSimulationEntity(
          ruleId: 'r3',
          ruleName: 'Offline',
          behavior: 'networkFailure',
        ),
      ),
    );
    expect(find.text('Simulated network failure'), findsOneWidget);
  });

  testWidgets('a real request has no banner', (t) async {
    await pump(t, request());
    expect(find.text('Simulated response'), findsNothing);
    expect(find.text('SIM'), findsNothing);
  });

  testWidgets('fits a narrow phone at large text', (t) async {
    await pump(
      t,
      request(
        simulation: const RequestSimulationEntity(
          ruleId: 'r1',
          ruleName: 'A rule with a really very long name for narrow phones',
          behavior: 'realResponse',
          effect: '503 · + Retry-After · \$password · → staging',
          headerChanges: ['+ X-A-Very-Long-Header-Name: and-a-long-value'],
        ),
      ),
      width: 320,
      textScale: 2,
    );
    expect(t.takeException(), isNull);
  });
}
