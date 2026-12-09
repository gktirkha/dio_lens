// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'request_list_item_entity.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_RequestListItemEntity _$RequestListItemEntityFromJson(
  Map<String, dynamic> json,
) => _RequestListItemEntity(
  id: json['id'] as String,
  method: json['method'] as String,
  uri: Uri.parse(json['uri'] as String),
  startedAt: DateTime.parse(json['started_at'] as String),
  state: $enumDecode(_$RequestStateEnumMap, json['state']),
  statusCode: (json['status_code'] as num?)?.toInt(),
  validStatus: json['valid_status'] as bool?,
  duration: json['duration'] == null
      ? null
      : Duration(microseconds: (json['duration'] as num).toInt()),
  responseSize: (json['response_size'] as num?)?.toInt(),
  errorType: $enumDecodeNullable(_$DioExceptionTypeEnumMap, json['error_type']),
  retriedAs: (json['retried_as'] as num?)?.toInt(),
  requestContentType: json['request_content_type'] as String?,
  responseContentType: json['response_content_type'] as String?,
  hasFileUpload: json['has_file_upload'] as bool? ?? false,
  requestBodyIncomplete: json['request_body_incomplete'] as bool? ?? false,
  simulation: json['simulation'] == null
      ? null
      : RequestSimulationEntity.fromJson(
          json['simulation'] as Map<String, dynamic>,
        ),
  graphql: json['graphql'] == null
      ? null
      : GraphQLInfoEntity.fromJson(json['graphql'] as Map<String, dynamic>),
  graphqlStatus: $enumDecodeNullable(
    _$GraphQLStatusEnumMap,
    json['graphql_status'],
  ),
  graphqlErrorCount: (json['graphql_error_count'] as num?)?.toInt() ?? 0,
  socketEventCount: (json['socket_event_count'] as num?)?.toInt(),
  socketEnd: $enumDecodeNullable(_$SocketEndEnumMap, json['socket_end']),
);

Map<String, dynamic> _$RequestListItemEntityToJson(
  _RequestListItemEntity instance,
) => <String, dynamic>{
  'id': instance.id,
  'method': instance.method,
  'uri': instance.uri.toString(),
  'started_at': instance.startedAt.toIso8601String(),
  'state': _$RequestStateEnumMap[instance.state]!,
  'status_code': instance.statusCode,
  'valid_status': instance.validStatus,
  'duration': instance.duration?.inMicroseconds,
  'response_size': instance.responseSize,
  'error_type': _$DioExceptionTypeEnumMap[instance.errorType],
  'retried_as': instance.retriedAs,
  'request_content_type': instance.requestContentType,
  'response_content_type': instance.responseContentType,
  'has_file_upload': instance.hasFileUpload,
  'request_body_incomplete': instance.requestBodyIncomplete,
  'simulation': instance.simulation?.toJson(),
  'graphql': instance.graphql?.toJson(),
  'graphql_status': _$GraphQLStatusEnumMap[instance.graphqlStatus],
  'graphql_error_count': instance.graphqlErrorCount,
  'socket_event_count': instance.socketEventCount,
  'socket_end': _$SocketEndEnumMap[instance.socketEnd],
};

const _$RequestStateEnumMap = {
  RequestState.pending: 'pending',
  RequestState.completed: 'completed',
  RequestState.failed: 'failed',
};

const _$DioExceptionTypeEnumMap = {
  DioExceptionType.connectionTimeout: 'connectionTimeout',
  DioExceptionType.sendTimeout: 'sendTimeout',
  DioExceptionType.receiveTimeout: 'receiveTimeout',
  DioExceptionType.badCertificate: 'badCertificate',
  DioExceptionType.badResponse: 'badResponse',
  DioExceptionType.cancel: 'cancel',
  DioExceptionType.connectionError: 'connectionError',
  DioExceptionType.unknown: 'unknown',
  DioExceptionType.transformTimeout: 'transformTimeout',
};

const _$GraphQLStatusEnumMap = {
  GraphQLStatus.success: 'success',
  GraphQLStatus.partial: 'partial',
  GraphQLStatus.error: 'error',
  GraphQLStatus.none: 'none',
  GraphQLStatus.invalid: 'invalid',
};

const _$SocketEndEnumMap = {
  SocketEnd.completed: 'completed',
  SocketEnd.cancelled: 'cancelled',
  SocketEnd.serverError: 'serverError',
  SocketEnd.connectionLost: 'connectionLost',
  SocketEnd.appClosed: 'appClosed',
};
