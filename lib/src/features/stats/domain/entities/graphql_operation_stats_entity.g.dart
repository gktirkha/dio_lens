// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'graphql_operation_stats_entity.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_GraphQLOperationStatsEntity _$GraphQLOperationStatsEntityFromJson(
  Map<String, dynamic> json,
) => _GraphQLOperationStatsEntity(
  type: json['type'] as String,
  name: json['name'] as String?,
  count: (json['count'] as num).toInt(),
  failures: (json['failures'] as num?)?.toInt() ?? 0,
  partials: (json['partials'] as num?)?.toInt() ?? 0,
  averageLatency: json['average_latency'] == null
      ? null
      : Duration(microseconds: (json['average_latency'] as num).toInt()),
);

Map<String, dynamic> _$GraphQLOperationStatsEntityToJson(
  _GraphQLOperationStatsEntity instance,
) => <String, dynamic>{
  'type': instance.type,
  'name': instance.name,
  'count': instance.count,
  'failures': instance.failures,
  'partials': instance.partials,
  'average_latency': instance.averageLatency?.inMicroseconds,
};
