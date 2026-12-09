// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'request_detail_entity.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$RequestDetailEntity {

/// Unique id of the capture.
@JsonKey(name: 'id') String get id;/// Upper-case HTTP method, e.g. `GET`, `QUERY`.
@JsonKey(name: 'method') String get method;/// Full request URL.
@JsonKey(name: 'uri') Uri get uri;/// When the request was sent.
@JsonKey(name: 'started_at') DateTime get startedAt;/// Whether the request is pending, completed or failed.
@JsonKey(name: 'state') RequestState get state;/// HTTP status code; null while pending or when no response arrived.
@JsonKey(name: 'status_code') int? get statusCode;/// Whether the Dio's `validateStatus` accepted [statusCode]; null while
/// pending, when no response arrived, or for requests captured before
/// this was recorded.
@JsonKey(name: 'valid_status') bool? get validStatus;/// Time from send to response or error; null while pending.
@JsonKey(name: 'duration') Duration? get duration;/// Protocol, e.g. `HTTP/2`; null when unknown.
@JsonKey(name: 'protocol') String? get protocol;/// Request body size in bytes; null when unknown.
@JsonKey(name: 'request_size') int? get requestSize;/// Response body size in bytes; null when unknown.
@JsonKey(name: 'response_size') int? get responseSize;/// MIME type of the request body; null when there is none.
@JsonKey(name: 'request_content_type') String? get requestContentType;/// MIME type of the response body; null when there is none.
@JsonKey(name: 'response_content_type') String? get responseContentType;/// Request headers.
@JsonKey(name: 'request_headers') Map<String, String> get requestHeaders;/// Response headers, multiple values joined with commas.
@JsonKey(name: 'response_headers') Map<String, String> get responseHeaders;/// Decoded request body: a JSON map or list, a form map, text, or null.
@JsonKey(name: 'request_body') Object? get requestBody;/// Decoded response body: a JSON map or list, text, base64 image bytes, or
/// null.
@JsonKey(name: 'response_body') Object? get responseBody;/// Why the request failed without a response; null otherwise.
@JsonKey(name: 'error_type') DioExceptionType? get errorType;/// The retry number that replaced this attempt, when an interceptor
/// before Dio Lens answered it with a retry; null otherwise.
@JsonKey(name: 'retried_as') int? get retriedAs;/// Error message of a failed request.
@JsonKey(name: 'error_message') String? get errorMessage;/// Stack trace of a failed request.
@JsonKey(name: 'stack_trace') String? get stackTrace;/// Name of the interceptor's Dio, used to pick the Dio on replay.
@JsonKey(name: 'client_name') String? get clientName;/// Whether the request uploaded files, whose contents are not captured.
@JsonKey(name: 'has_file_upload') bool get hasFileUpload;/// Whether the captured request body differs from what was sent (truncated
/// or not captured).
@JsonKey(name: 'request_body_incomplete') bool get requestBodyIncomplete;/// The simulation rule that faked this request; null for real requests.
@JsonKey(name: 'simulation') RequestSimulationEntity? get simulation;/// What Dio Lens knows about a GraphQL request; null for other requests.
@JsonKey(name: 'graphql') GraphQLInfoEntity? get graphql;/// The subscription's frames, for a GraphQL subscription recorded from a
/// WebSocket; null for requests sent through Dio.
@JsonKey(name: 'socket') SocketSessionEntity? get socket;
/// Create a copy of RequestDetailEntity
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$RequestDetailEntityCopyWith<RequestDetailEntity> get copyWith => _$RequestDetailEntityCopyWithImpl<RequestDetailEntity>(this as RequestDetailEntity, _$identity);

  /// Serializes this RequestDetailEntity to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as RequestDetailEntity;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is RequestDetailEntity&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.method, _this.method) || other.method == _this.method)&&(identical(other.uri, _this.uri) || other.uri == _this.uri)&&(identical(other.startedAt, _this.startedAt) || other.startedAt == _this.startedAt)&&(identical(other.state, _this.state) || other.state == _this.state)&&(identical(other.statusCode, _this.statusCode) || other.statusCode == _this.statusCode)&&(identical(other.validStatus, _this.validStatus) || other.validStatus == _this.validStatus)&&(identical(other.duration, _this.duration) || other.duration == _this.duration)&&(identical(other.protocol, _this.protocol) || other.protocol == _this.protocol)&&(identical(other.requestSize, _this.requestSize) || other.requestSize == _this.requestSize)&&(identical(other.responseSize, _this.responseSize) || other.responseSize == _this.responseSize)&&(identical(other.requestContentType, _this.requestContentType) || other.requestContentType == _this.requestContentType)&&(identical(other.responseContentType, _this.responseContentType) || other.responseContentType == _this.responseContentType)&&const DeepCollectionEquality().equals(other.requestHeaders, _this.requestHeaders)&&const DeepCollectionEquality().equals(other.responseHeaders, _this.responseHeaders)&&const DeepCollectionEquality().equals(other.requestBody, _this.requestBody)&&const DeepCollectionEquality().equals(other.responseBody, _this.responseBody)&&(identical(other.errorType, _this.errorType) || other.errorType == _this.errorType)&&(identical(other.retriedAs, _this.retriedAs) || other.retriedAs == _this.retriedAs)&&(identical(other.errorMessage, _this.errorMessage) || other.errorMessage == _this.errorMessage)&&(identical(other.stackTrace, _this.stackTrace) || other.stackTrace == _this.stackTrace)&&(identical(other.clientName, _this.clientName) || other.clientName == _this.clientName)&&(identical(other.hasFileUpload, _this.hasFileUpload) || other.hasFileUpload == _this.hasFileUpload)&&(identical(other.requestBodyIncomplete, _this.requestBodyIncomplete) || other.requestBodyIncomplete == _this.requestBodyIncomplete)&&(identical(other.simulation, _this.simulation) || other.simulation == _this.simulation)&&(identical(other.graphql, _this.graphql) || other.graphql == _this.graphql)&&(identical(other.socket, _this.socket) || other.socket == _this.socket));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as RequestDetailEntity;
  return Object.hashAll([runtimeType,_this.id,_this.method,_this.uri,_this.startedAt,_this.state,_this.statusCode,_this.validStatus,_this.duration,_this.protocol,_this.requestSize,_this.responseSize,_this.requestContentType,_this.responseContentType,const DeepCollectionEquality().hash(_this.requestHeaders),const DeepCollectionEquality().hash(_this.responseHeaders),const DeepCollectionEquality().hash(_this.requestBody),const DeepCollectionEquality().hash(_this.responseBody),_this.errorType,_this.retriedAs,_this.errorMessage,_this.stackTrace,_this.clientName,_this.hasFileUpload,_this.requestBodyIncomplete,_this.simulation,_this.graphql,_this.socket]);
}

@override
String toString() {
  final _this = this as RequestDetailEntity;
  return 'RequestDetailEntity(id: ${_this.id}, method: ${_this.method}, uri: ${_this.uri}, startedAt: ${_this.startedAt}, state: ${_this.state}, statusCode: ${_this.statusCode}, validStatus: ${_this.validStatus}, duration: ${_this.duration}, protocol: ${_this.protocol}, requestSize: ${_this.requestSize}, responseSize: ${_this.responseSize}, requestContentType: ${_this.requestContentType}, responseContentType: ${_this.responseContentType}, requestHeaders: ${_this.requestHeaders}, responseHeaders: ${_this.responseHeaders}, requestBody: ${_this.requestBody}, responseBody: ${_this.responseBody}, errorType: ${_this.errorType}, retriedAs: ${_this.retriedAs}, errorMessage: ${_this.errorMessage}, stackTrace: ${_this.stackTrace}, clientName: ${_this.clientName}, hasFileUpload: ${_this.hasFileUpload}, requestBodyIncomplete: ${_this.requestBodyIncomplete}, simulation: ${_this.simulation}, graphql: ${_this.graphql}, socket: ${_this.socket})';
}


}

/// @nodoc
abstract mixin class $RequestDetailEntityCopyWith<$Res>  {
  factory $RequestDetailEntityCopyWith(RequestDetailEntity value, $Res Function(RequestDetailEntity) _then) = _$RequestDetailEntityCopyWithImpl;
@useResult
$Res call({
@JsonKey(name: 'id') String id,@JsonKey(name: 'method') String method,@JsonKey(name: 'uri') Uri uri,@JsonKey(name: 'started_at') DateTime startedAt,@JsonKey(name: 'state') RequestState state,@JsonKey(name: 'status_code') int? statusCode,@JsonKey(name: 'valid_status') bool? validStatus,@JsonKey(name: 'duration') Duration? duration,@JsonKey(name: 'protocol') String? protocol,@JsonKey(name: 'request_size') int? requestSize,@JsonKey(name: 'response_size') int? responseSize,@JsonKey(name: 'request_content_type') String? requestContentType,@JsonKey(name: 'response_content_type') String? responseContentType,@JsonKey(name: 'request_headers') Map<String, String> requestHeaders,@JsonKey(name: 'response_headers') Map<String, String> responseHeaders,@JsonKey(name: 'request_body') Object? requestBody,@JsonKey(name: 'response_body') Object? responseBody,@JsonKey(name: 'error_type') DioExceptionType? errorType,@JsonKey(name: 'retried_as') int? retriedAs,@JsonKey(name: 'error_message') String? errorMessage,@JsonKey(name: 'stack_trace') String? stackTrace,@JsonKey(name: 'client_name') String? clientName,@JsonKey(name: 'has_file_upload') bool hasFileUpload,@JsonKey(name: 'request_body_incomplete') bool requestBodyIncomplete,@JsonKey(name: 'simulation') RequestSimulationEntity? simulation,@JsonKey(name: 'graphql') GraphQLInfoEntity? graphql,@JsonKey(name: 'socket') SocketSessionEntity? socket
});




}
/// @nodoc
class _$RequestDetailEntityCopyWithImpl<$Res>
    implements $RequestDetailEntityCopyWith<$Res> {
  _$RequestDetailEntityCopyWithImpl(this._self, this._then);

  final RequestDetailEntity _self;
  final $Res Function(RequestDetailEntity) _then;

/// Create a copy of RequestDetailEntity
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? method = null,Object? uri = null,Object? startedAt = null,Object? state = null,Object? statusCode = freezed,Object? validStatus = freezed,Object? duration = freezed,Object? protocol = freezed,Object? requestSize = freezed,Object? responseSize = freezed,Object? requestContentType = freezed,Object? responseContentType = freezed,Object? requestHeaders = null,Object? responseHeaders = null,Object? requestBody = freezed,Object? responseBody = freezed,Object? errorType = freezed,Object? retriedAs = freezed,Object? errorMessage = freezed,Object? stackTrace = freezed,Object? clientName = freezed,Object? hasFileUpload = null,Object? requestBodyIncomplete = null,Object? simulation = freezed,Object? graphql = freezed,Object? socket = freezed,}) {
  return _then(RequestDetailEntity(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,method: null == method ? _self.method : method // ignore: cast_nullable_to_non_nullable
as String,uri: null == uri ? _self.uri : uri // ignore: cast_nullable_to_non_nullable
as Uri,startedAt: null == startedAt ? _self.startedAt : startedAt // ignore: cast_nullable_to_non_nullable
as DateTime,state: null == state ? _self.state : state // ignore: cast_nullable_to_non_nullable
as RequestState,statusCode: freezed == statusCode ? _self.statusCode : statusCode // ignore: cast_nullable_to_non_nullable
as int?,validStatus: freezed == validStatus ? _self.validStatus : validStatus // ignore: cast_nullable_to_non_nullable
as bool?,duration: freezed == duration ? _self.duration : duration // ignore: cast_nullable_to_non_nullable
as Duration?,protocol: freezed == protocol ? _self.protocol : protocol // ignore: cast_nullable_to_non_nullable
as String?,requestSize: freezed == requestSize ? _self.requestSize : requestSize // ignore: cast_nullable_to_non_nullable
as int?,responseSize: freezed == responseSize ? _self.responseSize : responseSize // ignore: cast_nullable_to_non_nullable
as int?,requestContentType: freezed == requestContentType ? _self.requestContentType : requestContentType // ignore: cast_nullable_to_non_nullable
as String?,responseContentType: freezed == responseContentType ? _self.responseContentType : responseContentType // ignore: cast_nullable_to_non_nullable
as String?,requestHeaders: null == requestHeaders ? _self.requestHeaders : requestHeaders // ignore: cast_nullable_to_non_nullable
as Map<String, String>,responseHeaders: null == responseHeaders ? _self.responseHeaders : responseHeaders // ignore: cast_nullable_to_non_nullable
as Map<String, String>,requestBody: freezed == requestBody ? _self.requestBody : requestBody ,responseBody: freezed == responseBody ? _self.responseBody : responseBody ,errorType: freezed == errorType ? _self.errorType : errorType // ignore: cast_nullable_to_non_nullable
as DioExceptionType?,retriedAs: freezed == retriedAs ? _self.retriedAs : retriedAs // ignore: cast_nullable_to_non_nullable
as int?,errorMessage: freezed == errorMessage ? _self.errorMessage : errorMessage // ignore: cast_nullable_to_non_nullable
as String?,stackTrace: freezed == stackTrace ? _self.stackTrace : stackTrace // ignore: cast_nullable_to_non_nullable
as String?,clientName: freezed == clientName ? _self.clientName : clientName // ignore: cast_nullable_to_non_nullable
as String?,hasFileUpload: null == hasFileUpload ? _self.hasFileUpload : hasFileUpload // ignore: cast_nullable_to_non_nullable
as bool,requestBodyIncomplete: null == requestBodyIncomplete ? _self.requestBodyIncomplete : requestBodyIncomplete // ignore: cast_nullable_to_non_nullable
as bool,simulation: freezed == simulation ? _self.simulation : simulation // ignore: cast_nullable_to_non_nullable
as RequestSimulationEntity?,graphql: freezed == graphql ? _self.graphql : graphql // ignore: cast_nullable_to_non_nullable
as GraphQLInfoEntity?,socket: freezed == socket ? _self.socket : socket // ignore: cast_nullable_to_non_nullable
as SocketSessionEntity?,
  ));
}

}


/// Adds pattern-matching-related methods to [RequestDetailEntity].
extension RequestDetailEntityPatterns on RequestDetailEntity {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _RequestDetailEntity value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _RequestDetailEntity() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _RequestDetailEntity value)  $default,){
final _that = this;
switch (_that) {
case _RequestDetailEntity():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _RequestDetailEntity value)?  $default,){
final _that = this;
switch (_that) {
case _RequestDetailEntity() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function(@JsonKey(name: 'id')  String id, @JsonKey(name: 'method')  String method, @JsonKey(name: 'uri')  Uri uri, @JsonKey(name: 'started_at')  DateTime startedAt, @JsonKey(name: 'state')  RequestState state, @JsonKey(name: 'status_code')  int? statusCode, @JsonKey(name: 'valid_status')  bool? validStatus, @JsonKey(name: 'duration')  Duration? duration, @JsonKey(name: 'protocol')  String? protocol, @JsonKey(name: 'request_size')  int? requestSize, @JsonKey(name: 'response_size')  int? responseSize, @JsonKey(name: 'request_content_type')  String? requestContentType, @JsonKey(name: 'response_content_type')  String? responseContentType, @JsonKey(name: 'request_headers')  Map<String, String> requestHeaders, @JsonKey(name: 'response_headers')  Map<String, String> responseHeaders, @JsonKey(name: 'request_body')  Object? requestBody, @JsonKey(name: 'response_body')  Object? responseBody, @JsonKey(name: 'error_type')  DioExceptionType? errorType, @JsonKey(name: 'retried_as')  int? retriedAs, @JsonKey(name: 'error_message')  String? errorMessage, @JsonKey(name: 'stack_trace')  String? stackTrace, @JsonKey(name: 'client_name')  String? clientName, @JsonKey(name: 'has_file_upload')  bool hasFileUpload, @JsonKey(name: 'request_body_incomplete')  bool requestBodyIncomplete, @JsonKey(name: 'simulation')  RequestSimulationEntity? simulation, @JsonKey(name: 'graphql')  GraphQLInfoEntity? graphql, @JsonKey(name: 'socket')  SocketSessionEntity? socket)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _RequestDetailEntity() when $default != null:
return $default(_that.id,_that.method,_that.uri,_that.startedAt,_that.state,_that.statusCode,_that.validStatus,_that.duration,_that.protocol,_that.requestSize,_that.responseSize,_that.requestContentType,_that.responseContentType,_that.requestHeaders,_that.responseHeaders,_that.requestBody,_that.responseBody,_that.errorType,_that.retriedAs,_that.errorMessage,_that.stackTrace,_that.clientName,_that.hasFileUpload,_that.requestBodyIncomplete,_that.simulation,_that.graphql,_that.socket);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function(@JsonKey(name: 'id')  String id, @JsonKey(name: 'method')  String method, @JsonKey(name: 'uri')  Uri uri, @JsonKey(name: 'started_at')  DateTime startedAt, @JsonKey(name: 'state')  RequestState state, @JsonKey(name: 'status_code')  int? statusCode, @JsonKey(name: 'valid_status')  bool? validStatus, @JsonKey(name: 'duration')  Duration? duration, @JsonKey(name: 'protocol')  String? protocol, @JsonKey(name: 'request_size')  int? requestSize, @JsonKey(name: 'response_size')  int? responseSize, @JsonKey(name: 'request_content_type')  String? requestContentType, @JsonKey(name: 'response_content_type')  String? responseContentType, @JsonKey(name: 'request_headers')  Map<String, String> requestHeaders, @JsonKey(name: 'response_headers')  Map<String, String> responseHeaders, @JsonKey(name: 'request_body')  Object? requestBody, @JsonKey(name: 'response_body')  Object? responseBody, @JsonKey(name: 'error_type')  DioExceptionType? errorType, @JsonKey(name: 'retried_as')  int? retriedAs, @JsonKey(name: 'error_message')  String? errorMessage, @JsonKey(name: 'stack_trace')  String? stackTrace, @JsonKey(name: 'client_name')  String? clientName, @JsonKey(name: 'has_file_upload')  bool hasFileUpload, @JsonKey(name: 'request_body_incomplete')  bool requestBodyIncomplete, @JsonKey(name: 'simulation')  RequestSimulationEntity? simulation, @JsonKey(name: 'graphql')  GraphQLInfoEntity? graphql, @JsonKey(name: 'socket')  SocketSessionEntity? socket)  $default,) {final _that = this;
switch (_that) {
case _RequestDetailEntity():
return $default(_that.id,_that.method,_that.uri,_that.startedAt,_that.state,_that.statusCode,_that.validStatus,_that.duration,_that.protocol,_that.requestSize,_that.responseSize,_that.requestContentType,_that.responseContentType,_that.requestHeaders,_that.responseHeaders,_that.requestBody,_that.responseBody,_that.errorType,_that.retriedAs,_that.errorMessage,_that.stackTrace,_that.clientName,_that.hasFileUpload,_that.requestBodyIncomplete,_that.simulation,_that.graphql,_that.socket);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function(@JsonKey(name: 'id')  String id, @JsonKey(name: 'method')  String method, @JsonKey(name: 'uri')  Uri uri, @JsonKey(name: 'started_at')  DateTime startedAt, @JsonKey(name: 'state')  RequestState state, @JsonKey(name: 'status_code')  int? statusCode, @JsonKey(name: 'valid_status')  bool? validStatus, @JsonKey(name: 'duration')  Duration? duration, @JsonKey(name: 'protocol')  String? protocol, @JsonKey(name: 'request_size')  int? requestSize, @JsonKey(name: 'response_size')  int? responseSize, @JsonKey(name: 'request_content_type')  String? requestContentType, @JsonKey(name: 'response_content_type')  String? responseContentType, @JsonKey(name: 'request_headers')  Map<String, String> requestHeaders, @JsonKey(name: 'response_headers')  Map<String, String> responseHeaders, @JsonKey(name: 'request_body')  Object? requestBody, @JsonKey(name: 'response_body')  Object? responseBody, @JsonKey(name: 'error_type')  DioExceptionType? errorType, @JsonKey(name: 'retried_as')  int? retriedAs, @JsonKey(name: 'error_message')  String? errorMessage, @JsonKey(name: 'stack_trace')  String? stackTrace, @JsonKey(name: 'client_name')  String? clientName, @JsonKey(name: 'has_file_upload')  bool hasFileUpload, @JsonKey(name: 'request_body_incomplete')  bool requestBodyIncomplete, @JsonKey(name: 'simulation')  RequestSimulationEntity? simulation, @JsonKey(name: 'graphql')  GraphQLInfoEntity? graphql, @JsonKey(name: 'socket')  SocketSessionEntity? socket)?  $default,) {final _that = this;
switch (_that) {
case _RequestDetailEntity() when $default != null:
return $default(_that.id,_that.method,_that.uri,_that.startedAt,_that.state,_that.statusCode,_that.validStatus,_that.duration,_that.protocol,_that.requestSize,_that.responseSize,_that.requestContentType,_that.responseContentType,_that.requestHeaders,_that.responseHeaders,_that.requestBody,_that.responseBody,_that.errorType,_that.retriedAs,_that.errorMessage,_that.stackTrace,_that.clientName,_that.hasFileUpload,_that.requestBodyIncomplete,_that.simulation,_that.graphql,_that.socket);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _RequestDetailEntity extends RequestDetailEntity {
  const _RequestDetailEntity({@JsonKey(name: 'id') required this.id, @JsonKey(name: 'method') required this.method, @JsonKey(name: 'uri') required this.uri, @JsonKey(name: 'started_at') required this.startedAt, @JsonKey(name: 'state') required this.state, @JsonKey(name: 'status_code') this.statusCode, @JsonKey(name: 'valid_status') this.validStatus, @JsonKey(name: 'duration') this.duration, @JsonKey(name: 'protocol') this.protocol, @JsonKey(name: 'request_size') this.requestSize, @JsonKey(name: 'response_size') this.responseSize, @JsonKey(name: 'request_content_type') this.requestContentType, @JsonKey(name: 'response_content_type') this.responseContentType, @JsonKey(name: 'request_headers')  Map<String, String> requestHeaders = const <String, String>{}, @JsonKey(name: 'response_headers')  Map<String, String> responseHeaders = const <String, String>{}, @JsonKey(name: 'request_body') this.requestBody, @JsonKey(name: 'response_body') this.responseBody, @JsonKey(name: 'error_type') this.errorType, @JsonKey(name: 'retried_as') this.retriedAs, @JsonKey(name: 'error_message') this.errorMessage, @JsonKey(name: 'stack_trace') this.stackTrace, @JsonKey(name: 'client_name') this.clientName, @JsonKey(name: 'has_file_upload') this.hasFileUpload = false, @JsonKey(name: 'request_body_incomplete') this.requestBodyIncomplete = false, @JsonKey(name: 'simulation') this.simulation, @JsonKey(name: 'graphql') this.graphql, @JsonKey(name: 'socket') this.socket}): _requestHeaders = requestHeaders,_responseHeaders = responseHeaders,super._();
  factory _RequestDetailEntity.fromJson(Map<String, dynamic> json) => _$RequestDetailEntityFromJson(json);

/// Unique id of the capture.
@override@JsonKey(name: 'id') final  String id;
/// Upper-case HTTP method, e.g. `GET`, `QUERY`.
@override@JsonKey(name: 'method') final  String method;
/// Full request URL.
@override@JsonKey(name: 'uri') final  Uri uri;
/// When the request was sent.
@override@JsonKey(name: 'started_at') final  DateTime startedAt;
/// Whether the request is pending, completed or failed.
@override@JsonKey(name: 'state') final  RequestState state;
/// HTTP status code; null while pending or when no response arrived.
@override@JsonKey(name: 'status_code') final  int? statusCode;
/// Whether the Dio's `validateStatus` accepted [statusCode]; null while
/// pending, when no response arrived, or for requests captured before
/// this was recorded.
@override@JsonKey(name: 'valid_status') final  bool? validStatus;
/// Time from send to response or error; null while pending.
@override@JsonKey(name: 'duration') final  Duration? duration;
/// Protocol, e.g. `HTTP/2`; null when unknown.
@override@JsonKey(name: 'protocol') final  String? protocol;
/// Request body size in bytes; null when unknown.
@override@JsonKey(name: 'request_size') final  int? requestSize;
/// Response body size in bytes; null when unknown.
@override@JsonKey(name: 'response_size') final  int? responseSize;
/// MIME type of the request body; null when there is none.
@override@JsonKey(name: 'request_content_type') final  String? requestContentType;
/// MIME type of the response body; null when there is none.
@override@JsonKey(name: 'response_content_type') final  String? responseContentType;
/// Request headers.
 final  Map<String, String> _requestHeaders;
/// Request headers.
@override@JsonKey(name: 'request_headers') Map<String, String> get requestHeaders {
  if (_requestHeaders is EqualUnmodifiableMapView) return _requestHeaders;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableMapView(_requestHeaders);
}

/// Response headers, multiple values joined with commas.
 final  Map<String, String> _responseHeaders;
/// Response headers, multiple values joined with commas.
@override@JsonKey(name: 'response_headers') Map<String, String> get responseHeaders {
  if (_responseHeaders is EqualUnmodifiableMapView) return _responseHeaders;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableMapView(_responseHeaders);
}

/// Decoded request body: a JSON map or list, a form map, text, or null.
@override@JsonKey(name: 'request_body') final  Object? requestBody;
/// Decoded response body: a JSON map or list, text, base64 image bytes, or
/// null.
@override@JsonKey(name: 'response_body') final  Object? responseBody;
/// Why the request failed without a response; null otherwise.
@override@JsonKey(name: 'error_type') final  DioExceptionType? errorType;
/// The retry number that replaced this attempt, when an interceptor
/// before Dio Lens answered it with a retry; null otherwise.
@override@JsonKey(name: 'retried_as') final  int? retriedAs;
/// Error message of a failed request.
@override@JsonKey(name: 'error_message') final  String? errorMessage;
/// Stack trace of a failed request.
@override@JsonKey(name: 'stack_trace') final  String? stackTrace;
/// Name of the interceptor's Dio, used to pick the Dio on replay.
@override@JsonKey(name: 'client_name') final  String? clientName;
/// Whether the request uploaded files, whose contents are not captured.
@override@JsonKey(name: 'has_file_upload') final  bool hasFileUpload;
/// Whether the captured request body differs from what was sent (truncated
/// or not captured).
@override@JsonKey(name: 'request_body_incomplete') final  bool requestBodyIncomplete;
/// The simulation rule that faked this request; null for real requests.
@override@JsonKey(name: 'simulation') final  RequestSimulationEntity? simulation;
/// What Dio Lens knows about a GraphQL request; null for other requests.
@override@JsonKey(name: 'graphql') final  GraphQLInfoEntity? graphql;
/// The subscription's frames, for a GraphQL subscription recorded from a
/// WebSocket; null for requests sent through Dio.
@override@JsonKey(name: 'socket') final  SocketSessionEntity? socket;

/// Create a copy of RequestDetailEntity
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$RequestDetailEntityCopyWith<_RequestDetailEntity> get copyWith => __$RequestDetailEntityCopyWithImpl<_RequestDetailEntity>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$RequestDetailEntityToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _RequestDetailEntity&&(identical(other.id, id) || other.id == id)&&(identical(other.method, method) || other.method == method)&&(identical(other.uri, uri) || other.uri == uri)&&(identical(other.startedAt, startedAt) || other.startedAt == startedAt)&&(identical(other.state, state) || other.state == state)&&(identical(other.statusCode, statusCode) || other.statusCode == statusCode)&&(identical(other.validStatus, validStatus) || other.validStatus == validStatus)&&(identical(other.duration, duration) || other.duration == duration)&&(identical(other.protocol, protocol) || other.protocol == protocol)&&(identical(other.requestSize, requestSize) || other.requestSize == requestSize)&&(identical(other.responseSize, responseSize) || other.responseSize == responseSize)&&(identical(other.requestContentType, requestContentType) || other.requestContentType == requestContentType)&&(identical(other.responseContentType, responseContentType) || other.responseContentType == responseContentType)&&const DeepCollectionEquality().equals(other.requestHeaders, _requestHeaders)&&const DeepCollectionEquality().equals(other.responseHeaders, _responseHeaders)&&const DeepCollectionEquality().equals(other.requestBody, requestBody)&&const DeepCollectionEquality().equals(other.responseBody, responseBody)&&(identical(other.errorType, errorType) || other.errorType == errorType)&&(identical(other.retriedAs, retriedAs) || other.retriedAs == retriedAs)&&(identical(other.errorMessage, errorMessage) || other.errorMessage == errorMessage)&&(identical(other.stackTrace, stackTrace) || other.stackTrace == stackTrace)&&(identical(other.clientName, clientName) || other.clientName == clientName)&&(identical(other.hasFileUpload, hasFileUpload) || other.hasFileUpload == hasFileUpload)&&(identical(other.requestBodyIncomplete, requestBodyIncomplete) || other.requestBodyIncomplete == requestBodyIncomplete)&&(identical(other.simulation, simulation) || other.simulation == simulation)&&(identical(other.graphql, graphql) || other.graphql == graphql)&&(identical(other.socket, socket) || other.socket == socket));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hashAll([runtimeType,id,method,uri,startedAt,state,statusCode,validStatus,duration,protocol,requestSize,responseSize,requestContentType,responseContentType,const DeepCollectionEquality().hash(_requestHeaders),const DeepCollectionEquality().hash(_responseHeaders),const DeepCollectionEquality().hash(requestBody),const DeepCollectionEquality().hash(responseBody),errorType,retriedAs,errorMessage,stackTrace,clientName,hasFileUpload,requestBodyIncomplete,simulation,graphql,socket]);
}

@override
String toString() {
    return 'RequestDetailEntity(id: $id, method: $method, uri: $uri, startedAt: $startedAt, state: $state, statusCode: $statusCode, validStatus: $validStatus, duration: $duration, protocol: $protocol, requestSize: $requestSize, responseSize: $responseSize, requestContentType: $requestContentType, responseContentType: $responseContentType, requestHeaders: $requestHeaders, responseHeaders: $responseHeaders, requestBody: $requestBody, responseBody: $responseBody, errorType: $errorType, retriedAs: $retriedAs, errorMessage: $errorMessage, stackTrace: $stackTrace, clientName: $clientName, hasFileUpload: $hasFileUpload, requestBodyIncomplete: $requestBodyIncomplete, simulation: $simulation, graphql: $graphql, socket: $socket)';
}


}

/// @nodoc
abstract mixin class _$RequestDetailEntityCopyWith<$Res> implements $RequestDetailEntityCopyWith<$Res> {
  factory _$RequestDetailEntityCopyWith(_RequestDetailEntity value, $Res Function(_RequestDetailEntity) _then) = __$RequestDetailEntityCopyWithImpl;
@override @useResult
$Res call({
@JsonKey(name: 'id') String id,@JsonKey(name: 'method') String method,@JsonKey(name: 'uri') Uri uri,@JsonKey(name: 'started_at') DateTime startedAt,@JsonKey(name: 'state') RequestState state,@JsonKey(name: 'status_code') int? statusCode,@JsonKey(name: 'valid_status') bool? validStatus,@JsonKey(name: 'duration') Duration? duration,@JsonKey(name: 'protocol') String? protocol,@JsonKey(name: 'request_size') int? requestSize,@JsonKey(name: 'response_size') int? responseSize,@JsonKey(name: 'request_content_type') String? requestContentType,@JsonKey(name: 'response_content_type') String? responseContentType,@JsonKey(name: 'request_headers') Map<String, String> requestHeaders,@JsonKey(name: 'response_headers') Map<String, String> responseHeaders,@JsonKey(name: 'request_body') Object? requestBody,@JsonKey(name: 'response_body') Object? responseBody,@JsonKey(name: 'error_type') DioExceptionType? errorType,@JsonKey(name: 'retried_as') int? retriedAs,@JsonKey(name: 'error_message') String? errorMessage,@JsonKey(name: 'stack_trace') String? stackTrace,@JsonKey(name: 'client_name') String? clientName,@JsonKey(name: 'has_file_upload') bool hasFileUpload,@JsonKey(name: 'request_body_incomplete') bool requestBodyIncomplete,@JsonKey(name: 'simulation') RequestSimulationEntity? simulation,@JsonKey(name: 'graphql') GraphQLInfoEntity? graphql,@JsonKey(name: 'socket') SocketSessionEntity? socket
});




}
/// @nodoc
class __$RequestDetailEntityCopyWithImpl<$Res>
    implements _$RequestDetailEntityCopyWith<$Res> {
  __$RequestDetailEntityCopyWithImpl(this._self, this._then);

  final _RequestDetailEntity _self;
  final $Res Function(_RequestDetailEntity) _then;

/// Create a copy of RequestDetailEntity
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? method = null,Object? uri = null,Object? startedAt = null,Object? state = null,Object? statusCode = freezed,Object? validStatus = freezed,Object? duration = freezed,Object? protocol = freezed,Object? requestSize = freezed,Object? responseSize = freezed,Object? requestContentType = freezed,Object? responseContentType = freezed,Object? requestHeaders = null,Object? responseHeaders = null,Object? requestBody = freezed,Object? responseBody = freezed,Object? errorType = freezed,Object? retriedAs = freezed,Object? errorMessage = freezed,Object? stackTrace = freezed,Object? clientName = freezed,Object? hasFileUpload = null,Object? requestBodyIncomplete = null,Object? simulation = freezed,Object? graphql = freezed,Object? socket = freezed,}) {
  return _then(_RequestDetailEntity(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,method: null == method ? _self.method : method // ignore: cast_nullable_to_non_nullable
as String,uri: null == uri ? _self.uri : uri // ignore: cast_nullable_to_non_nullable
as Uri,startedAt: null == startedAt ? _self.startedAt : startedAt // ignore: cast_nullable_to_non_nullable
as DateTime,state: null == state ? _self.state : state // ignore: cast_nullable_to_non_nullable
as RequestState,statusCode: freezed == statusCode ? _self.statusCode : statusCode // ignore: cast_nullable_to_non_nullable
as int?,validStatus: freezed == validStatus ? _self.validStatus : validStatus // ignore: cast_nullable_to_non_nullable
as bool?,duration: freezed == duration ? _self.duration : duration // ignore: cast_nullable_to_non_nullable
as Duration?,protocol: freezed == protocol ? _self.protocol : protocol // ignore: cast_nullable_to_non_nullable
as String?,requestSize: freezed == requestSize ? _self.requestSize : requestSize // ignore: cast_nullable_to_non_nullable
as int?,responseSize: freezed == responseSize ? _self.responseSize : responseSize // ignore: cast_nullable_to_non_nullable
as int?,requestContentType: freezed == requestContentType ? _self.requestContentType : requestContentType // ignore: cast_nullable_to_non_nullable
as String?,responseContentType: freezed == responseContentType ? _self.responseContentType : responseContentType // ignore: cast_nullable_to_non_nullable
as String?,requestHeaders: null == requestHeaders ? _self._requestHeaders : requestHeaders // ignore: cast_nullable_to_non_nullable
as Map<String, String>,responseHeaders: null == responseHeaders ? _self._responseHeaders : responseHeaders // ignore: cast_nullable_to_non_nullable
as Map<String, String>,requestBody: freezed == requestBody ? _self.requestBody : requestBody ,responseBody: freezed == responseBody ? _self.responseBody : responseBody ,errorType: freezed == errorType ? _self.errorType : errorType // ignore: cast_nullable_to_non_nullable
as DioExceptionType?,retriedAs: freezed == retriedAs ? _self.retriedAs : retriedAs // ignore: cast_nullable_to_non_nullable
as int?,errorMessage: freezed == errorMessage ? _self.errorMessage : errorMessage // ignore: cast_nullable_to_non_nullable
as String?,stackTrace: freezed == stackTrace ? _self.stackTrace : stackTrace // ignore: cast_nullable_to_non_nullable
as String?,clientName: freezed == clientName ? _self.clientName : clientName // ignore: cast_nullable_to_non_nullable
as String?,hasFileUpload: null == hasFileUpload ? _self.hasFileUpload : hasFileUpload // ignore: cast_nullable_to_non_nullable
as bool,requestBodyIncomplete: null == requestBodyIncomplete ? _self.requestBodyIncomplete : requestBodyIncomplete // ignore: cast_nullable_to_non_nullable
as bool,simulation: freezed == simulation ? _self.simulation : simulation // ignore: cast_nullable_to_non_nullable
as RequestSimulationEntity?,graphql: freezed == graphql ? _self.graphql : graphql // ignore: cast_nullable_to_non_nullable
as GraphQLInfoEntity?,socket: freezed == socket ? _self.socket : socket // ignore: cast_nullable_to_non_nullable
as SocketSessionEntity?,
  ));
}


}

// dart format on
