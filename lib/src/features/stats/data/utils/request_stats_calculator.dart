import '../../../../core/enums/request_state.dart';
import '../../../../core/enums/request_status_class.dart';
import '../../../graphql/domain/entities/graphql_info_entity.dart';
import '../../../request_home/domain/entities/request_list_item_entity.dart';
import '../../domain/entities/endpoint_latency_entity.dart';
import '../../domain/entities/endpoint_size_entity.dart';
import '../../domain/entities/graphql_operation_stats_entity.dart';
import '../../domain/entities/named_count_entity.dart';
import '../../domain/entities/request_stats_entity.dart';
import '../../domain/entities/status_share_entity.dart';

/// Turns captured requests into stats. Pure and synchronous.
abstract final class RequestStatsCalculator {
  /// Display order of the status distribution.
  static const List<RequestStatusClass> distributionOrder = [
    RequestStatusClass.success,
    RequestStatusClass.redirect,
    RequestStatusClass.clientError,
    RequestStatusClass.serverError,
    RequestStatusClass.error,
    RequestStatusClass.pending,
    RequestStatusClass.informational,
  ];

  /// The stats of [requests]. [graphqlErrorsAreFailures] is the setting of
  /// that name: whether a GraphQL operation's errors count as failures.
  static RequestStatsEntity calculate(
    List<RequestListItemEntity> all, {
    bool graphqlErrorsAreFailures = true,
  }) {
    // A subscription's length and bytes are not a request's latency and
    // size: recorded subscriptions are left out.
    final requests = [
      for (final r in all)
        if (!r.isSocket) r,
    ];
    if (requests.isEmpty) return RequestStatsEntity.empty;

    final statusCounts = <RequestStatusClass, int>{};
    final latencies = <int>[];
    final latencyByPath = <_Endpoint, List<int>>{};
    final largestByPath = <_Endpoint, int>{};
    final callsByPath = <_Endpoint, int>{};
    final failuresByPath = <_Endpoint, int>{};
    final callsByHost = <String, int>{};
    final operations = <(String, String?), _OperationTally>{};
    var finished = 0;
    var successes = 0;
    var failures = 0;
    var totalBytes = 0;

    for (final r in requests) {
      final endpoint = _Endpoint.of(r);
      final statusClass = r.statusClass;
      statusCounts[statusClass] = (statusCounts[statusClass] ?? 0) + 1;
      if (r.state != RequestState.pending) finished++;
      if (r.responseSize case final size?) {
        totalBytes += size;
        if (size > (largestByPath[endpoint] ?? -1)) {
          largestByPath[endpoint] = size;
        }
      }
      callsByPath[endpoint] = (callsByPath[endpoint] ?? 0) + 1;
      if (r.isSuccess) successes++;
      if (r.isFailure) {
        failures++;
        failuresByPath[endpoint] = (failuresByPath[endpoint] ?? 0) + 1;
      }
      callsByHost[r.host] = (callsByHost[r.host] ?? 0) + 1;

      final ms = r.duration?.inMilliseconds;
      final completedMs = r.state == RequestState.completed ? ms : null;
      if (completedMs != null) {
        latencies.add(completedMs);
        (latencyByPath[endpoint] ??= []).add(completedMs);
      }

      if (r.graphql case final info?) {
        final tally = operations[(info.type, info.name)] ??= _OperationTally();
        tally.count++;
        if (r.isFailure ||
            r.graphqlFailed(errorsAreFailures: graphqlErrorsAreFailures)) {
          tally.failures++;
        }
        if (r.graphqlStatus == GraphQLStatus.partial) tally.partials++;
        if (completedMs != null) tally.latencies.add(completedMs);
      }
    }

    int count(RequestStatusClass c) => statusCounts[c] ?? 0;
    latencies.sort();

    return RequestStatsEntity(
      totalRequests: requests.length,
      finishedRequests: finished,
      successCount: successes,
      errorCount: failures,
      totalBytes: totalBytes,
      averageLatency: latencies.isEmpty
          ? null
          : Duration(
              milliseconds:
                  (latencies.reduce((a, b) => a + b) / latencies.length)
                      .round(),
            ),
      p95Latency: latencies.isEmpty
          ? null
          : Duration(milliseconds: _percentile(latencies, 0.95)),
      statusDistribution: [
        for (final c in distributionOrder)
          if (count(c) > 0) StatusShareEntity(statusClass: c, count: count(c)),
      ],
      slowestEndpoints: _top(
        latencyByPath.entries.map(
          (e) => EndpointLatencyEntity(
            path: e.key.path,
            operationType: e.key.type,
            operationName: e.key.name,
            averageLatency: Duration(
              milliseconds: (e.value.reduce((a, b) => a + b) / e.value.length)
                  .round(),
            ),
          ),
        ),
        (e) => e.averageLatency.inMilliseconds,
      ),
      topFailingEndpoints: _top(
        failuresByPath.entries.map(
          (e) => NamedCountEntity(
            name: e.key.path,
            count: e.value,
            operationType: e.key.type,
            operationName: e.key.name,
          ),
        ),
        (e) => e.count,
      ),
      largestResponses: _top(
        largestByPath.entries.map(
          (e) => EndpointSizeEntity(
            path: e.key.path,
            bytes: e.value,
            operationType: e.key.type,
            operationName: e.key.name,
          ),
        ),
        (e) => e.bytes,
      ),
      mostCalledEndpoints: _top(
        callsByPath.entries.map(
          (e) => NamedCountEntity(
            name: e.key.path,
            count: e.value,
            operationType: e.key.type,
            operationName: e.key.name,
          ),
        ),
        (e) => e.count,
      ),
      topHosts: _top(
        callsByHost.entries.map(
          (e) => NamedCountEntity(name: e.key, count: e.value),
        ),
        (e) => e.count,
      ),
      graphqlOperations: List.unmodifiable(
        [
          for (final MapEntry(key: (type, name), value: t)
              in operations.entries)
            GraphQLOperationStatsEntity(
              type: type,
              name: name,
              count: t.count,
              failures: t.failures,
              partials: t.partials,
              averageLatency: t.latencies.isEmpty
                  ? null
                  : Duration(
                      milliseconds:
                          (t.latencies.reduce((a, b) => a + b) /
                                  t.latencies.length)
                              .round(),
                    ),
            ),
        ]..sort(
          (a, b) => b.count != a.count
              ? b.count.compareTo(a.count)
              : a.label.compareTo(b.label),
        ),
      ),
    );
  }

  static int _percentile(List<int> sorted, double p) {
    final rank = (p * sorted.length).ceil().clamp(1, sorted.length);
    return sorted[rank - 1];
  }

  static List<T> _top<T>(Iterable<T> items, int Function(T) score) {
    final sorted = items.toList()..sort((a, b) => score(b).compareTo(score(a)));
    return List.unmodifiable(sorted);
  }
}

/// A row of the endpoint rankings: a named GraphQL operation, whatever path
/// it was sent to, or else a path. Anonymous operations stay under their path.
class _Endpoint {
  _Endpoint(this.path, [this.type, this.name]);

  factory _Endpoint.of(RequestListItemEntity r) => switch (r.graphql) {
    GraphQLInfoEntity(:final type, name: final name?) => _Endpoint(
      '$type $name',
      type,
      name,
    ),
    _ => _Endpoint(r.path),
  };

  /// The path, or `query Users` for an operation.
  final String path;
  final String? type;
  final String? name;

  @override
  bool operator ==(Object other) =>
      other is _Endpoint &&
      other.path == path &&
      other.type == type &&
      other.name == name;

  @override
  int get hashCode => Object.hash(path, type, name);
}

/// Running counts of one GraphQL operation.
class _OperationTally {
  int count = 0;
  int failures = 0;
  int partials = 0;
  final List<int> latencies = [];
}
