// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'endpoint_size_entity.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_EndpointSizeEntity _$EndpointSizeEntityFromJson(Map<String, dynamic> json) =>
    _EndpointSizeEntity(
      path: json['path'] as String,
      bytes: (json['bytes'] as num).toInt(),
      operationType: json['operation_type'] as String?,
      operationName: json['operation_name'] as String?,
    );

Map<String, dynamic> _$EndpointSizeEntityToJson(_EndpointSizeEntity instance) =>
    <String, dynamic>{
      'path': instance.path,
      'bytes': instance.bytes,
      'operation_type': instance.operationType,
      'operation_name': instance.operationName,
    };
