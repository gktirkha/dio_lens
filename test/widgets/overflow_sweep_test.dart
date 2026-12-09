// Opens every Dio Lens screen on a narrow phone, at normal and large text,
// with data built to be long (GraphQL errors, simulation tags, long names),
// and fails listing every RenderFlex overflow it saw, with where.

import 'package:dio/dio.dart';
import 'package:dio_lens/dio_lens.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:dio_lens/src/features/socket/domain/entities/socket_session_entity.dart';

import '../helpers/entities.dart';
import '../helpers/fake_adapter.dart';
import '../helpers/widget_harness.dart';

const _longOperation = 'SearchOrganisationMembersWithPendingInvitations';

List<DioLensSimulationRule> _rules() => [
  DioLensSimulationRule.graphql(
    id: 'gql-error',
    name: 'Members search fails with a validation error for every role',
    match: const DioLensSimulationMatch(
      host: 'api.example.com',
      path: '/graphql',
      operationType: 'query',
      operationName: _longOperation,
    ),
    statusCode: 401,
    errors: const [
      DioLensGraphQLError(
        message: 'Variable "\$organisationIdentifier" got invalid value',
        code: 'GRAPHQL_VALIDATION_FAILED',
        path: 'organisation.members.edges.0.node.pendingInvitations',
      ),
    ],
    delay: const DioLensSimulationDelay(
      min: Duration(milliseconds: 1500),
      max: Duration(seconds: 4),
    ),
  ),
  DioLensSimulationRule(
    id: 'rewrite',
    name: 'Send orders to staging with a new path, headers and query',
    match: DioLensSimulationMatch.endpoint(
      'POST',
      'api.example.com',
      '/v1/organisations/*/orders/*/line-items',
    ),
    behavior: DioLensSimulationBehavior.realResponse,
    statusCode: 503,
    request: const DioLensRequestRewrite(
      redirectHost: 'staging-eu-west-1.internal.example.com',
      redirectPort: 8443,
      path: DioLensPathRewrite(from: '/v1/', to: '/v2-beta/'),
      headers: [
        DioLensHeaderEdit(name: 'X-Experimental-Feature-Flag', value: 'on'),
        DioLensHeaderEdit(name: 'Authorization', op: DioLensHeaderOp.remove),
      ],
      query: [DioLensHeaderEdit(name: 'includeArchivedLineItems', value: '1')],
      method: 'PATCH',
    ),
    responseHeaders: const [
      DioLensHeaderEdit(name: 'Retry-After', value: '120'),
    ],
    limit: const DioLensSimulationLimit.next(50),
    delay: const DioLensSimulationDelay.fixed(Duration(seconds: 2)),
  ),
  DioLensSimulationRule(
    id: 'gql-rewrite',
    name: 'Send the members query as GET with another organisation',
    kind: DioLensSimulationKind.graphql,
    match: const DioLensSimulationMatch(
      host: 'api.example.com',
      path: '/graphql',
      operationType: 'mutation',
      operationName: 'InviteOrganisationMembersInBulk',
    ),
    behavior: DioLensSimulationBehavior.realResponse,
    request: const DioLensRequestRewrite(
      variables: [
        DioLensHeaderEdit(name: 'organisationIdentifier', value: '"org-2"'),
        DioLensHeaderEdit(name: 'notifyByEmail', op: DioLensHeaderOp.remove),
      ],
      sendAs: DioLensGraphQLSendAs(method: 'OPTIONS'),
    ),
    limit: const DioLensSimulationLimit.next(12),
  ),
  DioLensSimulationRule.httpError(
    id: 'off',
    name: 'A rule that is off and has a long name to show the off state',
    match: DioLensSimulationMatch.host('very-long-subdomain.example.com'),
    statusCode: 418,
  ).copyWith(enabled: false),
];

Future<ResponseBody> _answer(RequestOptions o) async {
  if (o.path.contains('timeout')) {
    throw DioException.connectionTimeout(
      timeout: const Duration(seconds: 2),
      requestOptions: o,
    );
  }
  if (o.path == '/graphql') {
    return FakeAdapter.json({
      'data': {
        'inviteOrganisationMembersInBulk': [
          {'id': 'u1'},
          null,
        ],
      },
      'errors': [
        {
          'message': 'The invitation for member 2 could not be sent',
          'path': ['inviteOrganisationMembersInBulk', 1],
          'extensions': {'code': 'INVITATION_DELIVERY_FAILED_PERMANENTLY'},
        },
      ],
    });
  }
  return FakeAdapter.json({
    'id': 'order-8a1f1c8e-2f7d-4c55-9f1b-6c1f3a4d9e21',
    'customerDisplayNameWithHonorificsAndSuffixes': 'Dr. Ava Q. Example III',
  }, 503);
}

const _longSubscription = 'OnOrganisationMemberInvitationStatusChanged';

Future<void> _traffic(Harness h) async {
  await h.send(
    (dio) => dio.post(
      '/graphql',
      data: {
        'query':
            'query $_longOperation(\$organisationIdentifier: ID!) '
            '{ organisation(id: \$organisationIdentifier) { id } }',
        'operationName': _longOperation,
        'variables': {'organisationIdentifier': 'org-1', 'password': 'x'},
      },
    ),
  );
  await h.send(
    (dio) => dio.post(
      '/graphql',
      data: {
        'query':
            'mutation InviteOrganisationMembersInBulk(\$organisationIdentifier: ID!) '
            '{ inviteOrganisationMembersInBulk(id: \$organisationIdentifier) { id } }',
        'operationName': 'InviteOrganisationMembersInBulk',
        'variables': {'organisationIdentifier': 'org-1', 'notifyByEmail': true},
      },
    ),
  );
  await h.send(
    (dio) => dio.post(
      '/v1/organisations/42/orders/9001/line-items',
      queryParameters: {
        'expandCustomerDetailsAndShippingAddresses': true,
        'token': 'secret-token-value',
      },
      data: {'sku': 'SKU-0000000000001', 'quantity': 3},
    ),
  );
  await h.send(
    (dio) => dio.post(
      '/v1/uploads/avatars',
      data: FormData.fromMap({
        'file': MultipartFile.fromString(
          'bytes',
          filename: 'a-very-long-profile-picture-file-name-2026-12-09.png',
        ),
      }),
    ),
  );
  await h.send((dio) => dio.get('/v1/timeout/slow-endpoint-name'));
  // Last, so the subscriptions are at the top of the list.
  await h.tester.runAsync(() async {
    await h.runtime.store.add(subscription('ws-live', name: _longSubscription));
    await h.runtime.store.add(
      subscription(
        'ws-lost',
        name: 'OnTicksWithErrors',
        end: SocketEnd.connectionLost,
        closeCode: 1006,
        results: 5,
      ),
    );
  });
}

void main() {
  for (final scale in [1.0, 1.35, 2.0]) {
    testWidgets('no overflow on a 320 pt phone at text scale $scale', (
      tester,
    ) async {
      tester.platformDispatcher.textScaleFactorTestValue = scale;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

      final overflows = <String>{};
      var where = 'start';
      final original = FlutterError.onError;
      FlutterError.onError = (details) {
        final text = details.exceptionAsString();
        if (text.contains('overflowed')) {
          final widget =
              RegExp(r'lib/src/[^ )]+:\d+')
                  .allMatches(details.toString())
                  .map((m) => m.group(0))
                  .firstOrNull ??
              '?';
          overflows.add(
            '$widget  ($where) ${RegExp(r'by [\d.]+').firstMatch(text)?.group(0)}',
          );
        } else {
          original?.call(details);
        }
      };

      try {
        final h = await Harness.start(
          tester,
          size: const Size(320, 1400),
          settings: const DioLensSettings(allowSimulation: DioLensMode.enabled),
          adapter: FakeAdapter(_answer),
          simulations: _rules(),
        );
        Future<void> tap(Finder f) async {
          // Each step tries the controls a screen may have; absent ones
          // are skipped.
          if (f.evaluate().isEmpty) return;
          await tester.tap(f.first, warnIfMissed: false);
          await h.settle(2);
        }

        Future<void> scroll() async {
          for (var i = 0; i < 8; i++) {
            final s = find.byType(Scrollable);
            if (s.evaluate().isEmpty) return;
            await tester.drag(
              s.last,
              const Offset(0, -500),
              warnIfMissed: false,
            );
            await tester.pump(const Duration(milliseconds: 100));
          }
          await h.settle(1);
        }

        Future<void> back() async {
          await tap(find.byTooltip('Back'));
          await tap(find.byTooltip('Back to request list'));
        }

        where = 'banner';
        await _traffic(h);

        where = 'request list';
        DioLens.open();
        await h.settle();
        for (final kind in ['All', 'HTTP', 'GQL']) {
          where = 'request list · $kind';
          await tap(find.text(kind));
          await scroll();
        }
        await tap(find.text('All'));

        for (final row in [
          _longOperation,
          'InviteOrganisationMembersInBulk',
          'line-items',
          'avatars',
          'slow-endpoint-name',
        ]) {
          where = 'detail $row';
          await tap(find.textContaining(row, findRichText: true));
          for (final tab in ['Overview', 'Request', 'Response']) {
            where = 'detail $row · $tab';
            await tap(find.text(tab));
            await scroll();
          }
          where = 'detail $row · simulate';
          await tap(find.text('Simulate'));
          await tap(find.text('Simulating'));
          await scroll();
          await tap(find.byTooltip('Close editor'));
          await h.settle(1);
          where = 'detail $row · back';
          await back();
          await h.settle(1);
        }

        for (final row in [_longSubscription, 'OnTicksWithErrors']) {
          where = 'subscription $row';
          await tap(find.textContaining(row, findRichText: true));
          for (final tab in ['Overview', 'Request', 'Events']) {
            where = 'subscription $row · $tab';
            await tap(find.text(tab));
            await scroll();
          }
          where = 'subscription $row · event open';
          await tap(find.text('Errors'));
          await tap(find.text('next'));
          await scroll();
          await back();
          await h.settle(1);
        }

        where = 'filters';
        await tap(find.byTooltip('Filter by method'));
        await scroll();
        await tester.tapAt(const Offset(5, 5));
        await h.settle(1);

        where = 'search';
        await tap(find.byTooltip('Search requests'));
        await tester.enterText(find.byType(TextField).first, 'Organisation');
        await h.settle(1);
        await tap(find.byTooltip('Close search'));

        where = 'settings';
        await tap(find.byTooltip('More options'));
        await tap(find.text('Settings'));
        await scroll();
        await tap(find.byTooltip('Close settings'));

        where = 'stats';
        await tap(find.text('Stats'));
        await scroll();

        where = 'simulations';
        await tap(find.text('Simulations'));
        await scroll();
        for (final rule in _rules()) {
          where = 'editor ${rule.id}';
          await tap(find.byTooltip('Edit ${rule.name}'));
          await scroll();
          await tap(find.textContaining('Change the request'));
          await scroll();
          await tap(find.byTooltip('Back'));
          await tap(find.byTooltip('Close editor'));
          await h.settle(1);
        }

        where = 'new rule';
        await tap(find.byTooltip('More options'));
        await tap(find.text('New simulation'));
        await scroll();
        await tap(find.byTooltip('Close editor'));

        where = 'import sheet';
        await tap(find.byTooltip('More options'));
        await tap(find.text('Import…'));
        await scroll();
        await tester.tapAt(const Offset(5, 5));
        await h.settle(1);
        await tap(find.byTooltip('Close'));

        where = 'export sheet';
        await tap(find.byTooltip('More options'));
        await tap(find.text('Export…'));
        await scroll();
      } finally {
        FlutterError.onError = original;
      }
      expect(overflows, isEmpty, reason: overflows.join('\n'));
    });
  }
}
