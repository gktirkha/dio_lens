import 'package:dio_lens/dio_lens.dart';
import 'package:dio_lens/src/core/enums/request_state.dart';
import 'package:dio_lens/src/core/storage/dio_lens_store.dart';
import 'package:dio_lens/src/features/graphql/domain/entities/graphql_info_entity.dart';
import 'package:dio_lens/src/features/request_home/data/mappers/request_list_item_mapper.dart';
import 'package:dio_lens/src/features/request_home/domain/entities/request_list_item_entity.dart';
import 'package:dio_lens/src/features/stats/data/data_sources/stats_local_data_source.dart';
import 'package:dio_lens/src/features/stats/data/repositories/stats_repository_impl.dart';
import 'package:dio_lens/src/features/stats/data/utils/request_stats_calculator.dart';
import 'package:dio_lens/src/features/stats/domain/entities/graphql_operation_stats_entity.dart';
import 'package:dio_lens/src/features/stats/domain/entities/request_stats_entity.dart';
import 'package:dio_lens/src/features/stats/presentation/models/stats_ranking.dart';
import 'package:dio_lens/src/features/stats/presentation/pages/stats_page.dart';
import 'package:dio_lens/src/features/stats/presentation/widgets/graphql_operation_list.dart';
import 'package:dio_lens/src/features/stats/presentation/widgets/ranked_list.dart';
import 'package:dio_lens/src/theme/dio_lens_theme_scope.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/entities.dart';
import '../helpers/memory_storage.dart';

var _id = 0;

RequestListItemEntity _op(
  String? name, {
  String type = 'query',
  Object? response = const {
    'data': {'ok': true},
  },
  int status = 200,
  int ms = 100,
  int size = 100,
  RequestState state = RequestState.completed,
}) =>
    request(
          'op${_id++}',
          method: 'POST',
          url: 'https://api.example.com/graphql',
          statusCode: status,
          state: state,
          duration: Duration(milliseconds: ms),
          responseSize: size,
          responseBody: response,
          responseContentType: 'application/json',
        )
        .copyWith(
          graphql: GraphQLInfoEntity(
            type: type,
            name: name,
            source: GraphQLSource.dioGraphql,
          ),
        )
        .toListItem();

const _errors = {
  'errors': [
    {'message': 'nope'},
  ],
};

const _partial = {
  'data': {'ok': true},
  'errors': [
    {'message': 'some'},
  ],
};

GraphQLOperationStatsEntity _find(RequestStatsEntity stats, String label) =>
    stats.graphqlOperations.firstWhere((o) => o.label == label);

void main() {
  final requests = [
    _op('GetUser'),
    _op('GetUser', ms: 300),
    _op('GetUser', response: _errors, ms: 200),
    _op('AddTags', type: 'mutation', response: _partial, ms: 50),
    _op('AddTags', type: 'mutation', status: 500, response: _errors, ms: 70),
    _op('Broken', response: '<html>', ms: 10),
    _op(null),
    _op('GetUser', state: RequestState.pending),
    // A query and a mutation of the same name are two operations.
    _op('GetUser', type: 'mutation'),
    request('rest').toListItem(),
  ];

  group('GraphQL operations', () {
    test('grouped by type and name, most requests first', () {
      final stats = RequestStatsCalculator.calculate(requests);
      expect(stats.graphqlOperations.map((o) => '${o.label} ${o.count}'), [
        'query GetUser 4',
        'mutation AddTags 2',
        'mutation GetUser 1',
        'query Broken 1',
        'query anonymous 1',
      ]);
    });

    test('counts failures, partials and average latency', () {
      final stats = RequestStatsCalculator.calculate(requests);
      final getUser = _find(stats, 'query GetUser');
      expect(getUser.failures, 1, reason: 'the error; pending is not');
      expect(getUser.partials, 0);
      expect(getUser.averageLatency, const Duration(milliseconds: 200));

      final addTags = _find(stats, 'mutation AddTags');
      expect(addTags.failures, 2);
      expect(addTags.partials, 1);
      expect(addTags.averageLatency, const Duration(milliseconds: 60));

      final anonymous = _find(stats, 'query anonymous');
      expect(anonymous.name, isNull);
      expect(anonymous.failures, 0);
    });

    test('errors count as failures only when the setting says so', () {
      final stats = RequestStatsCalculator.calculate(
        requests,
        graphqlErrorsAreFailures: false,
      );
      expect(_find(stats, 'query GetUser').failures, 0);
      final addTags = _find(stats, 'mutation AddTags');
      expect(addTags.failures, 1, reason: 'the 500 still fails');
      expect(addTags.partials, 1);
      expect(
        _find(stats, 'query Broken').failures,
        1,
        reason: 'a body that is not GraphQL always fails',
      );
    });

    test('empty without GraphQL requests', () {
      final stats = RequestStatsCalculator.calculate([
        request('a').toListItem(),
      ]);
      expect(stats.graphqlOperations, isEmpty);
    });

    test('survives a JSON round trip', () {
      final stats = RequestStatsCalculator.calculate(requests);
      expect(RequestStatsEntity.fromJson(stats.toJson()), stats);
    });
  });

  group('Endpoint rankings', () {
    final rest = request('rest').toListItem().path;

    test('a named operation is its own row; anonymous keeps the path', () {
      final stats = RequestStatsCalculator.calculate(requests);
      expect(
        {for (final e in stats.mostCalledEndpoints) e.name: e.count},
        {
          'query GetUser': 4,
          'mutation AddTags': 2,
          'mutation GetUser': 1,
          'query Broken': 1,
          '/graphql': 1,
          rest: 1,
        },
      );
      final getUser = stats.mostCalledEndpoints.first;
      expect(
        (getUser.operationType, getUser.operationName),
        ('query', 'GetUser'),
      );
      final path = stats.mostCalledEndpoints.firstWhere(
        (e) => e.name == '/graphql',
      );
      expect((path.operationType, path.operationName), (null, null));
    });

    test('the other rankings use the same rows', () {
      final stats = RequestStatsCalculator.calculate(requests);
      expect(
        {for (final e in stats.topFailingEndpoints) e.name: e.count},
        {'mutation AddTags': 1},
        reason:
            'only the 500 fails over HTTP; GraphQL errors in a 200 '
            'show in the GraphQL operations panel',
      );
      final slowest = {
        for (final e in stats.slowestEndpoints) e.path: e.averageLatency,
      };
      expect(slowest['query GetUser'], const Duration(milliseconds: 200));
      expect(slowest['mutation AddTags'], const Duration(milliseconds: 60));
      expect({
        for (final e in stats.largestResponses) e.path: e.bytes,
      }, containsPair('query GetUser', 100));
      expect(stats.topHosts.every((h) => h.operationType == null), isTrue);
    });

    testWidgets('rows show the operation with the GQL tag', (t) async {
      final stats = RequestStatsCalculator.calculate(requests);
      final items = StatsRanking.mostCalledEndpoints.items(stats);
      await t.pumpWidget(
        MaterialApp(
          home: DioLensThemeScope(
            child: Material(child: RankedList(items: items)),
          ),
        ),
      );
      expect(find.text('GQL'), findsNWidgets(4));
      expect(find.text('/graphql'), findsOneWidget);
      expect(find.textContaining('GetUser'), findsNWidgets(2));
    });
  });

  test('changing the setting recomputes the stats', () async {
    final store = DioLensStore(
      storage: MemoryStorage.new,
      initialSettings: const DioLensSettings(
        retention: DioLensRetention.always,
      ),
    );
    await store.add(
      request(
        'e',
        method: 'POST',
        url: 'https://api.example.com/graphql',
        responseBody: _errors,
      ).copyWith(
        graphql: const GraphQLInfoEntity(
          type: 'query',
          name: 'GetUser',
          source: GraphQLSource.dioGraphql,
        ),
      ),
    );
    final repository = StatsRepositoryImpl(StatsLocalDataSource(store));
    final failures = <int>[];
    final subscription = repository.watchStats().listen(
      (s) => failures.add(s.graphqlOperations.single.failures),
    );
    await Future<void>.delayed(const Duration(milliseconds: 20));
    await store.updateSettings(
      store.settings.value.copyWith(graphqlErrorsAreFailures: false),
    );
    await Future<void>.delayed(const Duration(milliseconds: 20));
    await subscription.cancel();
    expect(failures, [1, 0]);
  });

  testWidgets('the list shows the operation, count and details', (t) async {
    final stats = RequestStatsCalculator.calculate(requests);
    await t.pumpWidget(
      MaterialApp(
        home: DioLensThemeScope(
          child: Material(
            child: GraphQLOperationList(operations: stats.graphqlOperations),
          ),
        ),
      ),
    );
    expect(find.text('4×'), findsOneWidget);
    expect(find.textContaining('avg 200 ms · 1 failed'), findsOneWidget);
    expect(find.textContaining('2 failed · 1 partial'), findsOneWidget);
    expect(StatsPage.graphqlOperationsTitle, 'GraphQL operations');
    // The bar is drawn: its parts fill its 6 px height.
    final parts = t.widgetList<ColoredBox>(
      find.descendant(
        of: find.byType(GraphQLOperationList),
        matching: find.byType(ColoredBox),
      ),
    );
    expect(parts, isNotEmpty);
    for (final part in parts) {
      expect(t.getSize(find.byWidget(part)).height, 6);
    }
  });
}
