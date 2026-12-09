import 'package:freezed_annotation/freezed_annotation.dart';

part 'graphql_operation_stats_entity.freezed.dart';
part 'graphql_operation_stats_entity.g.dart';

/// Stats of one GraphQL operation: every request with its type and name.
@freezed
abstract class GraphQLOperationStatsEntity with _$GraphQLOperationStatsEntity {
  const GraphQLOperationStatsEntity._();

  /// Creates an entry.
  const factory GraphQLOperationStatsEntity({
    /// `query` or `mutation`.
    @JsonKey(name: 'type') required String type,

    /// The operation name; null for anonymous operations.
    @JsonKey(name: 'name') String? name,

    /// Requests sent for this operation.
    @JsonKey(name: 'count') required int count,

    /// Failed requests: no response, a rejected status, a body that is not
    /// GraphQL, or GraphQL errors when the `graphqlErrorsAreFailures` setting
    /// is on.
    @JsonKey(name: 'failures') @Default(0) int failures,

    /// Responses with data and errors. Also in [failures] when the setting
    /// counts GraphQL errors as failures.
    @JsonKey(name: 'partials') @Default(0) int partials,

    /// Average time to a response; null when none completed.
    @JsonKey(name: 'average_latency') Duration? averageLatency,
  }) = _GraphQLOperationStatsEntity;

  /// Reads an entry stored by `toJson`.
  factory GraphQLOperationStatsEntity.fromJson(Map<String, dynamic> json) =>
      _$GraphQLOperationStatsEntityFromJson(json);

  /// `query GetUser`, or `query anonymous` when unnamed.
  String get label => '$type ${name ?? 'anonymous'}';
}
