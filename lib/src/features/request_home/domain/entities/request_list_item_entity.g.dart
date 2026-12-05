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
  requestContentType: json['request_content_type'] as String?,
  responseContentType: json['response_content_type'] as String?,
  hasFileUpload: json['has_file_upload'] as bool? ?? false,
  requestBodyIncomplete: json['request_body_incomplete'] as bool? ?? false,
  simulation: json['simulation'] == null
      ? null
      : RequestSimulationEntity.fromJson(
          json['simulation'] as Map<String, dynamic>,
        ),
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
  'request_content_type': instance.requestContentType,
  'response_content_type': instance.responseContentType,
  'has_file_upload': instance.hasFileUpload,
  'request_body_incomplete': instance.requestBodyIncomplete,
  'simulation': instance.simulation?.toJson(),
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
