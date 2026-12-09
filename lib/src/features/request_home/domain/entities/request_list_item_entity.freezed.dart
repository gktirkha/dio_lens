// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'request_list_item_entity.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$RequestListItemEntity {

/// Unique id of the capture.
@JsonKey(name: 'id') String get id;/// Upper-case HTTP method, e.g. `GET`, `POST`.
@JsonKey(name: 'method') String get method;/// Full request URL.
@JsonKey(name: 'uri') Uri get uri;/// When the request was sent.
@JsonKey(name: 'started_at') DateTime get startedAt;/// Whether the request is pending, completed or failed.
@JsonKey(name: 'state') RequestState get state;/// HTTP status code; null while pending or when no response arrived.
@JsonKey(name: 'status_code') int? get statusCode;/// Whether the Dio's `validateStatus` accepted [statusCode]; null when
/// unknown.
@JsonKey(name: 'valid_status') bool? get validStatus;/// Time from send to response or error; null while pending.
@JsonKey(name: 'duration') Duration? get duration;/// Response body size in bytes; null when unknown.
@JsonKey(name: 'response_size') int? get responseSize;/// Why the request failed without a response; null otherwise.
@JsonKey(name: 'error_type') DioExceptionType? get errorType;/// The retry number that replaced this attempt; null otherwise.
@JsonKey(name: 'retried_as') int? get retriedAs;/// MIME type of the request body; null when there is none.
@JsonKey(name: 'request_content_type') String? get requestContentType;/// MIME type of the response body; null when there is none.
@JsonKey(name: 'response_content_type') String? get responseContentType;/// Whether the request uploaded files, whose contents are not captured.
@JsonKey(name: 'has_file_upload') bool get hasFileUpload;/// Whether the captured request body differs from what was sent.
@JsonKey(name: 'request_body_incomplete') bool get requestBodyIncomplete;/// The simulation rule that faked this request; null for real requests.
@JsonKey(name: 'simulation') RequestSimulationEntity? get simulation;/// What Dio Lens knows about a GraphQL request; null for other requests.
@JsonKey(name: 'graphql') GraphQLInfoEntity? get graphql;/// The GraphQL outcome of the response; null for other requests, while
/// pending, after a failure without a response, or when unknown.
@JsonKey(name: 'graphql_status') GraphQLStatus? get graphqlStatus;/// Errors in the GraphQL response.
@JsonKey(name: 'graphql_error_count') int get graphqlErrorCount;/// Events recorded, for a subscription recorded from a WebSocket; null
/// for requests sent through Dio.
@JsonKey(name: 'socket_event_count') int? get socketEventCount;/// How a recorded subscription ended; null while live and for requests
/// sent through Dio.
@JsonKey(name: 'socket_end') SocketEnd? get socketEnd;
/// Create a copy of RequestListItemEntity
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$RequestListItemEntityCopyWith<RequestListItemEntity> get copyWith => _$RequestListItemEntityCopyWithImpl<RequestListItemEntity>(this as RequestListItemEntity, _$identity);

  /// Serializes this RequestListItemEntity to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as RequestListItemEntity;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is RequestListItemEntity&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.method, _this.method) || other.method == _this.method)&&(identical(other.uri, _this.uri) || other.uri == _this.uri)&&(identical(other.startedAt, _this.startedAt) || other.startedAt == _this.startedAt)&&(identical(other.state, _this.state) || other.state == _this.state)&&(identical(other.statusCode, _this.statusCode) || other.statusCode == _this.statusCode)&&(identical(other.validStatus, _this.validStatus) || other.validStatus == _this.validStatus)&&(identical(other.duration, _this.duration) || other.duration == _this.duration)&&(identical(other.responseSize, _this.responseSize) || other.responseSize == _this.responseSize)&&(identical(other.errorType, _this.errorType) || other.errorType == _this.errorType)&&(identical(other.retriedAs, _this.retriedAs) || other.retriedAs == _this.retriedAs)&&(identical(other.requestContentType, _this.requestContentType) || other.requestContentType == _this.requestContentType)&&(identical(other.responseContentType, _this.responseContentType) || other.responseContentType == _this.responseContentType)&&(identical(other.hasFileUpload, _this.hasFileUpload) || other.hasFileUpload == _this.hasFileUpload)&&(identical(other.requestBodyIncomplete, _this.requestBodyIncomplete) || other.requestBodyIncomplete == _this.requestBodyIncomplete)&&(identical(other.simulation, _this.simulation) || other.simulation == _this.simulation)&&(identical(other.graphql, _this.graphql) || other.graphql == _this.graphql)&&(identical(other.graphqlStatus, _this.graphqlStatus) || other.graphqlStatus == _this.graphqlStatus)&&(identical(other.graphqlErrorCount, _this.graphqlErrorCount) || other.graphqlErrorCount == _this.graphqlErrorCount)&&(identical(other.socketEventCount, _this.socketEventCount) || other.socketEventCount == _this.socketEventCount)&&(identical(other.socketEnd, _this.socketEnd) || other.socketEnd == _this.socketEnd));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as RequestListItemEntity;
  return Object.hashAll([runtimeType,_this.id,_this.method,_this.uri,_this.startedAt,_this.state,_this.statusCode,_this.validStatus,_this.duration,_this.responseSize,_this.errorType,_this.retriedAs,_this.requestContentType,_this.responseContentType,_this.hasFileUpload,_this.requestBodyIncomplete,_this.simulation,_this.graphql,_this.graphqlStatus,_this.graphqlErrorCount,_this.socketEventCount,_this.socketEnd]);
}

@override
String toString() {
  final _this = this as RequestListItemEntity;
  return 'RequestListItemEntity(id: ${_this.id}, method: ${_this.method}, uri: ${_this.uri}, startedAt: ${_this.startedAt}, state: ${_this.state}, statusCode: ${_this.statusCode}, validStatus: ${_this.validStatus}, duration: ${_this.duration}, responseSize: ${_this.responseSize}, errorType: ${_this.errorType}, retriedAs: ${_this.retriedAs}, requestContentType: ${_this.requestContentType}, responseContentType: ${_this.responseContentType}, hasFileUpload: ${_this.hasFileUpload}, requestBodyIncomplete: ${_this.requestBodyIncomplete}, simulation: ${_this.simulation}, graphql: ${_this.graphql}, graphqlStatus: ${_this.graphqlStatus}, graphqlErrorCount: ${_this.graphqlErrorCount}, socketEventCount: ${_this.socketEventCount}, socketEnd: ${_this.socketEnd})';
}


}

/// @nodoc
abstract mixin class $RequestListItemEntityCopyWith<$Res>  {
  factory $RequestListItemEntityCopyWith(RequestListItemEntity value, $Res Function(RequestListItemEntity) _then) = _$RequestListItemEntityCopyWithImpl;
@useResult
$Res call({
@JsonKey(name: 'id') String id,@JsonKey(name: 'method') String method,@JsonKey(name: 'uri') Uri uri,@JsonKey(name: 'started_at') DateTime startedAt,@JsonKey(name: 'state') RequestState state,@JsonKey(name: 'status_code') int? statusCode,@JsonKey(name: 'valid_status') bool? validStatus,@JsonKey(name: 'duration') Duration? duration,@JsonKey(name: 'response_size') int? responseSize,@JsonKey(name: 'error_type') DioExceptionType? errorType,@JsonKey(name: 'retried_as') int? retriedAs,@JsonKey(name: 'request_content_type') String? requestContentType,@JsonKey(name: 'response_content_type') String? responseContentType,@JsonKey(name: 'has_file_upload') bool hasFileUpload,@JsonKey(name: 'request_body_incomplete') bool requestBodyIncomplete,@JsonKey(name: 'simulation') RequestSimulationEntity? simulation,@JsonKey(name: 'graphql') GraphQLInfoEntity? graphql,@JsonKey(name: 'graphql_status') GraphQLStatus? graphqlStatus,@JsonKey(name: 'graphql_error_count') int graphqlErrorCount,@JsonKey(name: 'socket_event_count') int? socketEventCount,@JsonKey(name: 'socket_end') SocketEnd? socketEnd
});




}
/// @nodoc
class _$RequestListItemEntityCopyWithImpl<$Res>
    implements $RequestListItemEntityCopyWith<$Res> {
  _$RequestListItemEntityCopyWithImpl(this._self, this._then);

  final RequestListItemEntity _self;
  final $Res Function(RequestListItemEntity) _then;

/// Create a copy of RequestListItemEntity
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? method = null,Object? uri = null,Object? startedAt = null,Object? state = null,Object? statusCode = freezed,Object? validStatus = freezed,Object? duration = freezed,Object? responseSize = freezed,Object? errorType = freezed,Object? retriedAs = freezed,Object? requestContentType = freezed,Object? responseContentType = freezed,Object? hasFileUpload = null,Object? requestBodyIncomplete = null,Object? simulation = freezed,Object? graphql = freezed,Object? graphqlStatus = freezed,Object? graphqlErrorCount = null,Object? socketEventCount = freezed,Object? socketEnd = freezed,}) {
  return _then(RequestListItemEntity(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,method: null == method ? _self.method : method // ignore: cast_nullable_to_non_nullable
as String,uri: null == uri ? _self.uri : uri // ignore: cast_nullable_to_non_nullable
as Uri,startedAt: null == startedAt ? _self.startedAt : startedAt // ignore: cast_nullable_to_non_nullable
as DateTime,state: null == state ? _self.state : state // ignore: cast_nullable_to_non_nullable
as RequestState,statusCode: freezed == statusCode ? _self.statusCode : statusCode // ignore: cast_nullable_to_non_nullable
as int?,validStatus: freezed == validStatus ? _self.validStatus : validStatus // ignore: cast_nullable_to_non_nullable
as bool?,duration: freezed == duration ? _self.duration : duration // ignore: cast_nullable_to_non_nullable
as Duration?,responseSize: freezed == responseSize ? _self.responseSize : responseSize // ignore: cast_nullable_to_non_nullable
as int?,errorType: freezed == errorType ? _self.errorType : errorType // ignore: cast_nullable_to_non_nullable
as DioExceptionType?,retriedAs: freezed == retriedAs ? _self.retriedAs : retriedAs // ignore: cast_nullable_to_non_nullable
as int?,requestContentType: freezed == requestContentType ? _self.requestContentType : requestContentType // ignore: cast_nullable_to_non_nullable
as String?,responseContentType: freezed == responseContentType ? _self.responseContentType : responseContentType // ignore: cast_nullable_to_non_nullable
as String?,hasFileUpload: null == hasFileUpload ? _self.hasFileUpload : hasFileUpload // ignore: cast_nullable_to_non_nullable
as bool,requestBodyIncomplete: null == requestBodyIncomplete ? _self.requestBodyIncomplete : requestBodyIncomplete // ignore: cast_nullable_to_non_nullable
as bool,simulation: freezed == simulation ? _self.simulation : simulation // ignore: cast_nullable_to_non_nullable
as RequestSimulationEntity?,graphql: freezed == graphql ? _self.graphql : graphql // ignore: cast_nullable_to_non_nullable
as GraphQLInfoEntity?,graphqlStatus: freezed == graphqlStatus ? _self.graphqlStatus : graphqlStatus // ignore: cast_nullable_to_non_nullable
as GraphQLStatus?,graphqlErrorCount: null == graphqlErrorCount ? _self.graphqlErrorCount : graphqlErrorCount // ignore: cast_nullable_to_non_nullable
as int,socketEventCount: freezed == socketEventCount ? _self.socketEventCount : socketEventCount // ignore: cast_nullable_to_non_nullable
as int?,socketEnd: freezed == socketEnd ? _self.socketEnd : socketEnd // ignore: cast_nullable_to_non_nullable
as SocketEnd?,
  ));
}

}


/// Adds pattern-matching-related methods to [RequestListItemEntity].
extension RequestListItemEntityPatterns on RequestListItemEntity {
/// A variant of `map` that fallback to returning `orElse`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _RequestListItemEntity value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _RequestListItemEntity() when $default != null:
return $default(_that);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// Callbacks receives the raw object, upcasted.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case final Subclass2 value:
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _RequestListItemEntity value)  $default,){
final _that = this;
switch (_that) {
case _RequestListItemEntity():
return $default(_that);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `map` that fallback to returning `null`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _RequestListItemEntity value)?  $default,){
final _that = this;
switch (_that) {
case _RequestListItemEntity() when $default != null:
return $default(_that);case _:
  return null;

}
}
/// A variant of `when` that fallback to an `orElse` callback.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function(@JsonKey(name: 'id')  String id, @JsonKey(name: 'method')  String method, @JsonKey(name: 'uri')  Uri uri, @JsonKey(name: 'started_at')  DateTime startedAt, @JsonKey(name: 'state')  RequestState state, @JsonKey(name: 'status_code')  int? statusCode, @JsonKey(name: 'valid_status')  bool? validStatus, @JsonKey(name: 'duration')  Duration? duration, @JsonKey(name: 'response_size')  int? responseSize, @JsonKey(name: 'error_type')  DioExceptionType? errorType, @JsonKey(name: 'retried_as')  int? retriedAs, @JsonKey(name: 'request_content_type')  String? requestContentType, @JsonKey(name: 'response_content_type')  String? responseContentType, @JsonKey(name: 'has_file_upload')  bool hasFileUpload, @JsonKey(name: 'request_body_incomplete')  bool requestBodyIncomplete, @JsonKey(name: 'simulation')  RequestSimulationEntity? simulation, @JsonKey(name: 'graphql')  GraphQLInfoEntity? graphql, @JsonKey(name: 'graphql_status')  GraphQLStatus? graphqlStatus, @JsonKey(name: 'graphql_error_count')  int graphqlErrorCount, @JsonKey(name: 'socket_event_count')  int? socketEventCount, @JsonKey(name: 'socket_end')  SocketEnd? socketEnd)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _RequestListItemEntity() when $default != null:
return $default(_that.id,_that.method,_that.uri,_that.startedAt,_that.state,_that.statusCode,_that.validStatus,_that.duration,_that.responseSize,_that.errorType,_that.retriedAs,_that.requestContentType,_that.responseContentType,_that.hasFileUpload,_that.requestBodyIncomplete,_that.simulation,_that.graphql,_that.graphqlStatus,_that.graphqlErrorCount,_that.socketEventCount,_that.socketEnd);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// As opposed to `map`, this offers destructuring.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case Subclass2(:final field2):
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function(@JsonKey(name: 'id')  String id, @JsonKey(name: 'method')  String method, @JsonKey(name: 'uri')  Uri uri, @JsonKey(name: 'started_at')  DateTime startedAt, @JsonKey(name: 'state')  RequestState state, @JsonKey(name: 'status_code')  int? statusCode, @JsonKey(name: 'valid_status')  bool? validStatus, @JsonKey(name: 'duration')  Duration? duration, @JsonKey(name: 'response_size')  int? responseSize, @JsonKey(name: 'error_type')  DioExceptionType? errorType, @JsonKey(name: 'retried_as')  int? retriedAs, @JsonKey(name: 'request_content_type')  String? requestContentType, @JsonKey(name: 'response_content_type')  String? responseContentType, @JsonKey(name: 'has_file_upload')  bool hasFileUpload, @JsonKey(name: 'request_body_incomplete')  bool requestBodyIncomplete, @JsonKey(name: 'simulation')  RequestSimulationEntity? simulation, @JsonKey(name: 'graphql')  GraphQLInfoEntity? graphql, @JsonKey(name: 'graphql_status')  GraphQLStatus? graphqlStatus, @JsonKey(name: 'graphql_error_count')  int graphqlErrorCount, @JsonKey(name: 'socket_event_count')  int? socketEventCount, @JsonKey(name: 'socket_end')  SocketEnd? socketEnd)  $default,) {final _that = this;
switch (_that) {
case _RequestListItemEntity():
return $default(_that.id,_that.method,_that.uri,_that.startedAt,_that.state,_that.statusCode,_that.validStatus,_that.duration,_that.responseSize,_that.errorType,_that.retriedAs,_that.requestContentType,_that.responseContentType,_that.hasFileUpload,_that.requestBodyIncomplete,_that.simulation,_that.graphql,_that.graphqlStatus,_that.graphqlErrorCount,_that.socketEventCount,_that.socketEnd);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `when` that fallback to returning `null`
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function(@JsonKey(name: 'id')  String id, @JsonKey(name: 'method')  String method, @JsonKey(name: 'uri')  Uri uri, @JsonKey(name: 'started_at')  DateTime startedAt, @JsonKey(name: 'state')  RequestState state, @JsonKey(name: 'status_code')  int? statusCode, @JsonKey(name: 'valid_status')  bool? validStatus, @JsonKey(name: 'duration')  Duration? duration, @JsonKey(name: 'response_size')  int? responseSize, @JsonKey(name: 'error_type')  DioExceptionType? errorType, @JsonKey(name: 'retried_as')  int? retriedAs, @JsonKey(name: 'request_content_type')  String? requestContentType, @JsonKey(name: 'response_content_type')  String? responseContentType, @JsonKey(name: 'has_file_upload')  bool hasFileUpload, @JsonKey(name: 'request_body_incomplete')  bool requestBodyIncomplete, @JsonKey(name: 'simulation')  RequestSimulationEntity? simulation, @JsonKey(name: 'graphql')  GraphQLInfoEntity? graphql, @JsonKey(name: 'graphql_status')  GraphQLStatus? graphqlStatus, @JsonKey(name: 'graphql_error_count')  int graphqlErrorCount, @JsonKey(name: 'socket_event_count')  int? socketEventCount, @JsonKey(name: 'socket_end')  SocketEnd? socketEnd)?  $default,) {final _that = this;
switch (_that) {
case _RequestListItemEntity() when $default != null:
return $default(_that.id,_that.method,_that.uri,_that.startedAt,_that.state,_that.statusCode,_that.validStatus,_that.duration,_that.responseSize,_that.errorType,_that.retriedAs,_that.requestContentType,_that.responseContentType,_that.hasFileUpload,_that.requestBodyIncomplete,_that.simulation,_that.graphql,_that.graphqlStatus,_that.graphqlErrorCount,_that.socketEventCount,_that.socketEnd);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _RequestListItemEntity extends RequestListItemEntity {
  const _RequestListItemEntity({@JsonKey(name: 'id') required this.id, @JsonKey(name: 'method') required this.method, @JsonKey(name: 'uri') required this.uri, @JsonKey(name: 'started_at') required this.startedAt, @JsonKey(name: 'state') required this.state, @JsonKey(name: 'status_code') this.statusCode, @JsonKey(name: 'valid_status') this.validStatus, @JsonKey(name: 'duration') this.duration, @JsonKey(name: 'response_size') this.responseSize, @JsonKey(name: 'error_type') this.errorType, @JsonKey(name: 'retried_as') this.retriedAs, @JsonKey(name: 'request_content_type') this.requestContentType, @JsonKey(name: 'response_content_type') this.responseContentType, @JsonKey(name: 'has_file_upload') this.hasFileUpload = false, @JsonKey(name: 'request_body_incomplete') this.requestBodyIncomplete = false, @JsonKey(name: 'simulation') this.simulation, @JsonKey(name: 'graphql') this.graphql, @JsonKey(name: 'graphql_status') this.graphqlStatus, @JsonKey(name: 'graphql_error_count') this.graphqlErrorCount = 0, @JsonKey(name: 'socket_event_count') this.socketEventCount, @JsonKey(name: 'socket_end') this.socketEnd}): super._();
  factory _RequestListItemEntity.fromJson(Map<String, dynamic> json) => _$RequestListItemEntityFromJson(json);

/// Unique id of the capture.
@override@JsonKey(name: 'id') final  String id;
/// Upper-case HTTP method, e.g. `GET`, `POST`.
@override@JsonKey(name: 'method') final  String method;
/// Full request URL.
@override@JsonKey(name: 'uri') final  Uri uri;
/// When the request was sent.
@override@JsonKey(name: 'started_at') final  DateTime startedAt;
/// Whether the request is pending, completed or failed.
@override@JsonKey(name: 'state') final  RequestState state;
/// HTTP status code; null while pending or when no response arrived.
@override@JsonKey(name: 'status_code') final  int? statusCode;
/// Whether the Dio's `validateStatus` accepted [statusCode]; null when
/// unknown.
@override@JsonKey(name: 'valid_status') final  bool? validStatus;
/// Time from send to response or error; null while pending.
@override@JsonKey(name: 'duration') final  Duration? duration;
/// Response body size in bytes; null when unknown.
@override@JsonKey(name: 'response_size') final  int? responseSize;
/// Why the request failed without a response; null otherwise.
@override@JsonKey(name: 'error_type') final  DioExceptionType? errorType;
/// The retry number that replaced this attempt; null otherwise.
@override@JsonKey(name: 'retried_as') final  int? retriedAs;
/// MIME type of the request body; null when there is none.
@override@JsonKey(name: 'request_content_type') final  String? requestContentType;
/// MIME type of the response body; null when there is none.
@override@JsonKey(name: 'response_content_type') final  String? responseContentType;
/// Whether the request uploaded files, whose contents are not captured.
@override@JsonKey(name: 'has_file_upload') final  bool hasFileUpload;
/// Whether the captured request body differs from what was sent.
@override@JsonKey(name: 'request_body_incomplete') final  bool requestBodyIncomplete;
/// The simulation rule that faked this request; null for real requests.
@override@JsonKey(name: 'simulation') final  RequestSimulationEntity? simulation;
/// What Dio Lens knows about a GraphQL request; null for other requests.
@override@JsonKey(name: 'graphql') final  GraphQLInfoEntity? graphql;
/// The GraphQL outcome of the response; null for other requests, while
/// pending, after a failure without a response, or when unknown.
@override@JsonKey(name: 'graphql_status') final  GraphQLStatus? graphqlStatus;
/// Errors in the GraphQL response.
@override@JsonKey(name: 'graphql_error_count') final  int graphqlErrorCount;
/// Events recorded, for a subscription recorded from a WebSocket; null
/// for requests sent through Dio.
@override@JsonKey(name: 'socket_event_count') final  int? socketEventCount;
/// How a recorded subscription ended; null while live and for requests
/// sent through Dio.
@override@JsonKey(name: 'socket_end') final  SocketEnd? socketEnd;

/// Create a copy of RequestListItemEntity
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$RequestListItemEntityCopyWith<_RequestListItemEntity> get copyWith => __$RequestListItemEntityCopyWithImpl<_RequestListItemEntity>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$RequestListItemEntityToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _RequestListItemEntity&&(identical(other.id, id) || other.id == id)&&(identical(other.method, method) || other.method == method)&&(identical(other.uri, uri) || other.uri == uri)&&(identical(other.startedAt, startedAt) || other.startedAt == startedAt)&&(identical(other.state, state) || other.state == state)&&(identical(other.statusCode, statusCode) || other.statusCode == statusCode)&&(identical(other.validStatus, validStatus) || other.validStatus == validStatus)&&(identical(other.duration, duration) || other.duration == duration)&&(identical(other.responseSize, responseSize) || other.responseSize == responseSize)&&(identical(other.errorType, errorType) || other.errorType == errorType)&&(identical(other.retriedAs, retriedAs) || other.retriedAs == retriedAs)&&(identical(other.requestContentType, requestContentType) || other.requestContentType == requestContentType)&&(identical(other.responseContentType, responseContentType) || other.responseContentType == responseContentType)&&(identical(other.hasFileUpload, hasFileUpload) || other.hasFileUpload == hasFileUpload)&&(identical(other.requestBodyIncomplete, requestBodyIncomplete) || other.requestBodyIncomplete == requestBodyIncomplete)&&(identical(other.simulation, simulation) || other.simulation == simulation)&&(identical(other.graphql, graphql) || other.graphql == graphql)&&(identical(other.graphqlStatus, graphqlStatus) || other.graphqlStatus == graphqlStatus)&&(identical(other.graphqlErrorCount, graphqlErrorCount) || other.graphqlErrorCount == graphqlErrorCount)&&(identical(other.socketEventCount, socketEventCount) || other.socketEventCount == socketEventCount)&&(identical(other.socketEnd, socketEnd) || other.socketEnd == socketEnd));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hashAll([runtimeType,id,method,uri,startedAt,state,statusCode,validStatus,duration,responseSize,errorType,retriedAs,requestContentType,responseContentType,hasFileUpload,requestBodyIncomplete,simulation,graphql,graphqlStatus,graphqlErrorCount,socketEventCount,socketEnd]);
}

@override
String toString() {
    return 'RequestListItemEntity(id: $id, method: $method, uri: $uri, startedAt: $startedAt, state: $state, statusCode: $statusCode, validStatus: $validStatus, duration: $duration, responseSize: $responseSize, errorType: $errorType, retriedAs: $retriedAs, requestContentType: $requestContentType, responseContentType: $responseContentType, hasFileUpload: $hasFileUpload, requestBodyIncomplete: $requestBodyIncomplete, simulation: $simulation, graphql: $graphql, graphqlStatus: $graphqlStatus, graphqlErrorCount: $graphqlErrorCount, socketEventCount: $socketEventCount, socketEnd: $socketEnd)';
}


}

/// @nodoc
abstract mixin class _$RequestListItemEntityCopyWith<$Res> implements $RequestListItemEntityCopyWith<$Res> {
  factory _$RequestListItemEntityCopyWith(_RequestListItemEntity value, $Res Function(_RequestListItemEntity) _then) = __$RequestListItemEntityCopyWithImpl;
@override @useResult
$Res call({
@JsonKey(name: 'id') String id,@JsonKey(name: 'method') String method,@JsonKey(name: 'uri') Uri uri,@JsonKey(name: 'started_at') DateTime startedAt,@JsonKey(name: 'state') RequestState state,@JsonKey(name: 'status_code') int? statusCode,@JsonKey(name: 'valid_status') bool? validStatus,@JsonKey(name: 'duration') Duration? duration,@JsonKey(name: 'response_size') int? responseSize,@JsonKey(name: 'error_type') DioExceptionType? errorType,@JsonKey(name: 'retried_as') int? retriedAs,@JsonKey(name: 'request_content_type') String? requestContentType,@JsonKey(name: 'response_content_type') String? responseContentType,@JsonKey(name: 'has_file_upload') bool hasFileUpload,@JsonKey(name: 'request_body_incomplete') bool requestBodyIncomplete,@JsonKey(name: 'simulation') RequestSimulationEntity? simulation,@JsonKey(name: 'graphql') GraphQLInfoEntity? graphql,@JsonKey(name: 'graphql_status') GraphQLStatus? graphqlStatus,@JsonKey(name: 'graphql_error_count') int graphqlErrorCount,@JsonKey(name: 'socket_event_count') int? socketEventCount,@JsonKey(name: 'socket_end') SocketEnd? socketEnd
});




}
/// @nodoc
class __$RequestListItemEntityCopyWithImpl<$Res>
    implements _$RequestListItemEntityCopyWith<$Res> {
  __$RequestListItemEntityCopyWithImpl(this._self, this._then);

  final _RequestListItemEntity _self;
  final $Res Function(_RequestListItemEntity) _then;

/// Create a copy of RequestListItemEntity
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? method = null,Object? uri = null,Object? startedAt = null,Object? state = null,Object? statusCode = freezed,Object? validStatus = freezed,Object? duration = freezed,Object? responseSize = freezed,Object? errorType = freezed,Object? retriedAs = freezed,Object? requestContentType = freezed,Object? responseContentType = freezed,Object? hasFileUpload = null,Object? requestBodyIncomplete = null,Object? simulation = freezed,Object? graphql = freezed,Object? graphqlStatus = freezed,Object? graphqlErrorCount = null,Object? socketEventCount = freezed,Object? socketEnd = freezed,}) {
  return _then(_RequestListItemEntity(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,method: null == method ? _self.method : method // ignore: cast_nullable_to_non_nullable
as String,uri: null == uri ? _self.uri : uri // ignore: cast_nullable_to_non_nullable
as Uri,startedAt: null == startedAt ? _self.startedAt : startedAt // ignore: cast_nullable_to_non_nullable
as DateTime,state: null == state ? _self.state : state // ignore: cast_nullable_to_non_nullable
as RequestState,statusCode: freezed == statusCode ? _self.statusCode : statusCode // ignore: cast_nullable_to_non_nullable
as int?,validStatus: freezed == validStatus ? _self.validStatus : validStatus // ignore: cast_nullable_to_non_nullable
as bool?,duration: freezed == duration ? _self.duration : duration // ignore: cast_nullable_to_non_nullable
as Duration?,responseSize: freezed == responseSize ? _self.responseSize : responseSize // ignore: cast_nullable_to_non_nullable
as int?,errorType: freezed == errorType ? _self.errorType : errorType // ignore: cast_nullable_to_non_nullable
as DioExceptionType?,retriedAs: freezed == retriedAs ? _self.retriedAs : retriedAs // ignore: cast_nullable_to_non_nullable
as int?,requestContentType: freezed == requestContentType ? _self.requestContentType : requestContentType // ignore: cast_nullable_to_non_nullable
as String?,responseContentType: freezed == responseContentType ? _self.responseContentType : responseContentType // ignore: cast_nullable_to_non_nullable
as String?,hasFileUpload: null == hasFileUpload ? _self.hasFileUpload : hasFileUpload // ignore: cast_nullable_to_non_nullable
as bool,requestBodyIncomplete: null == requestBodyIncomplete ? _self.requestBodyIncomplete : requestBodyIncomplete // ignore: cast_nullable_to_non_nullable
as bool,simulation: freezed == simulation ? _self.simulation : simulation // ignore: cast_nullable_to_non_nullable
as RequestSimulationEntity?,graphql: freezed == graphql ? _self.graphql : graphql // ignore: cast_nullable_to_non_nullable
as GraphQLInfoEntity?,graphqlStatus: freezed == graphqlStatus ? _self.graphqlStatus : graphqlStatus // ignore: cast_nullable_to_non_nullable
as GraphQLStatus?,graphqlErrorCount: null == graphqlErrorCount ? _self.graphqlErrorCount : graphqlErrorCount // ignore: cast_nullable_to_non_nullable
as int,socketEventCount: freezed == socketEventCount ? _self.socketEventCount : socketEventCount // ignore: cast_nullable_to_non_nullable
as int?,socketEnd: freezed == socketEnd ? _self.socketEnd : socketEnd // ignore: cast_nullable_to_non_nullable
as SocketEnd?,
  ));
}


}

// dart format on
