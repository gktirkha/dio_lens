import 'package:freezed_annotation/freezed_annotation.dart';

part 'named_count_entity.freezed.dart';
part 'named_count_entity.g.dart';

/// A label (endpoint path, host…) and how often it occurred.
@freezed
abstract class NamedCountEntity with _$NamedCountEntity {
  /// Creates an entry.
  const factory NamedCountEntity({
    /// The label: an endpoint path, `query Users` for a named GraphQL
    /// operation, or a host.
    @JsonKey(name: 'name') required String name,

    /// How often it occurred.
    @JsonKey(name: 'count') required int count,

    /// GraphQL operation type (`query`, `mutation`) when this row is a named
    /// GraphQL operation rather than a path; null otherwise.
    @JsonKey(name: 'operation_type') String? operationType,

    /// GraphQL operation name when this row is a named GraphQL operation;
    /// null otherwise.
    @JsonKey(name: 'operation_name') String? operationName,
  }) = _NamedCountEntity;

  /// Reads an entry stored by `toJson`.
  factory NamedCountEntity.fromJson(Map<String, dynamic> json) =>
      _$NamedCountEntityFromJson(json);
}
