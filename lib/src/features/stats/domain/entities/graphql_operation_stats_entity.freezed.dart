// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'graphql_operation_stats_entity.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$GraphQLOperationStatsEntity {

/// `query` or `mutation`.
@JsonKey(name: 'type') String get type;/// The operation name; null for anonymous operations.
@JsonKey(name: 'name') String? get name;/// Requests sent for this operation.
@JsonKey(name: 'count') int get count;/// Failed requests: no response, a rejected status, a body that is not
/// GraphQL, or GraphQL errors when the `graphqlErrorsAreFailures` setting
/// is on.
@JsonKey(name: 'failures') int get failures;/// Responses with data and errors. Also in [failures] when the setting
/// counts GraphQL errors as failures.
@JsonKey(name: 'partials') int get partials;/// Average time to a response; null when none completed.
@JsonKey(name: 'average_latency') Duration? get averageLatency;
/// Create a copy of GraphQLOperationStatsEntity
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$GraphQLOperationStatsEntityCopyWith<GraphQLOperationStatsEntity> get copyWith => _$GraphQLOperationStatsEntityCopyWithImpl<GraphQLOperationStatsEntity>(this as GraphQLOperationStatsEntity, _$identity);

  /// Serializes this GraphQLOperationStatsEntity to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as GraphQLOperationStatsEntity;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is GraphQLOperationStatsEntity&&(identical(other.type, _this.type) || other.type == _this.type)&&(identical(other.name, _this.name) || other.name == _this.name)&&(identical(other.count, _this.count) || other.count == _this.count)&&(identical(other.failures, _this.failures) || other.failures == _this.failures)&&(identical(other.partials, _this.partials) || other.partials == _this.partials)&&(identical(other.averageLatency, _this.averageLatency) || other.averageLatency == _this.averageLatency));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as GraphQLOperationStatsEntity;
  return Object.hash(runtimeType,_this.type,_this.name,_this.count,_this.failures,_this.partials,_this.averageLatency);
}

@override
String toString() {
  final _this = this as GraphQLOperationStatsEntity;
  return 'GraphQLOperationStatsEntity(type: ${_this.type}, name: ${_this.name}, count: ${_this.count}, failures: ${_this.failures}, partials: ${_this.partials}, averageLatency: ${_this.averageLatency})';
}


}

/// @nodoc
abstract mixin class $GraphQLOperationStatsEntityCopyWith<$Res>  {
  factory $GraphQLOperationStatsEntityCopyWith(GraphQLOperationStatsEntity value, $Res Function(GraphQLOperationStatsEntity) _then) = _$GraphQLOperationStatsEntityCopyWithImpl;
@useResult
$Res call({
@JsonKey(name: 'type') String type,@JsonKey(name: 'name') String? name,@JsonKey(name: 'count') int count,@JsonKey(name: 'failures') int failures,@JsonKey(name: 'partials') int partials,@JsonKey(name: 'average_latency') Duration? averageLatency
});




}
/// @nodoc
class _$GraphQLOperationStatsEntityCopyWithImpl<$Res>
    implements $GraphQLOperationStatsEntityCopyWith<$Res> {
  _$GraphQLOperationStatsEntityCopyWithImpl(this._self, this._then);

  final GraphQLOperationStatsEntity _self;
  final $Res Function(GraphQLOperationStatsEntity) _then;

/// Create a copy of GraphQLOperationStatsEntity
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? type = null,Object? name = freezed,Object? count = null,Object? failures = null,Object? partials = null,Object? averageLatency = freezed,}) {
  return _then(GraphQLOperationStatsEntity(
type: null == type ? _self.type : type // ignore: cast_nullable_to_non_nullable
as String,name: freezed == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String?,count: null == count ? _self.count : count // ignore: cast_nullable_to_non_nullable
as int,failures: null == failures ? _self.failures : failures // ignore: cast_nullable_to_non_nullable
as int,partials: null == partials ? _self.partials : partials // ignore: cast_nullable_to_non_nullable
as int,averageLatency: freezed == averageLatency ? _self.averageLatency : averageLatency // ignore: cast_nullable_to_non_nullable
as Duration?,
  ));
}

}


/// Adds pattern-matching-related methods to [GraphQLOperationStatsEntity].
extension GraphQLOperationStatsEntityPatterns on GraphQLOperationStatsEntity {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _GraphQLOperationStatsEntity value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _GraphQLOperationStatsEntity() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _GraphQLOperationStatsEntity value)  $default,){
final _that = this;
switch (_that) {
case _GraphQLOperationStatsEntity():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _GraphQLOperationStatsEntity value)?  $default,){
final _that = this;
switch (_that) {
case _GraphQLOperationStatsEntity() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function(@JsonKey(name: 'type')  String type, @JsonKey(name: 'name')  String? name, @JsonKey(name: 'count')  int count, @JsonKey(name: 'failures')  int failures, @JsonKey(name: 'partials')  int partials, @JsonKey(name: 'average_latency')  Duration? averageLatency)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _GraphQLOperationStatsEntity() when $default != null:
return $default(_that.type,_that.name,_that.count,_that.failures,_that.partials,_that.averageLatency);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function(@JsonKey(name: 'type')  String type, @JsonKey(name: 'name')  String? name, @JsonKey(name: 'count')  int count, @JsonKey(name: 'failures')  int failures, @JsonKey(name: 'partials')  int partials, @JsonKey(name: 'average_latency')  Duration? averageLatency)  $default,) {final _that = this;
switch (_that) {
case _GraphQLOperationStatsEntity():
return $default(_that.type,_that.name,_that.count,_that.failures,_that.partials,_that.averageLatency);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function(@JsonKey(name: 'type')  String type, @JsonKey(name: 'name')  String? name, @JsonKey(name: 'count')  int count, @JsonKey(name: 'failures')  int failures, @JsonKey(name: 'partials')  int partials, @JsonKey(name: 'average_latency')  Duration? averageLatency)?  $default,) {final _that = this;
switch (_that) {
case _GraphQLOperationStatsEntity() when $default != null:
return $default(_that.type,_that.name,_that.count,_that.failures,_that.partials,_that.averageLatency);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _GraphQLOperationStatsEntity extends GraphQLOperationStatsEntity {
  const _GraphQLOperationStatsEntity({@JsonKey(name: 'type') required this.type, @JsonKey(name: 'name') this.name, @JsonKey(name: 'count') required this.count, @JsonKey(name: 'failures') this.failures = 0, @JsonKey(name: 'partials') this.partials = 0, @JsonKey(name: 'average_latency') this.averageLatency}): super._();
  factory _GraphQLOperationStatsEntity.fromJson(Map<String, dynamic> json) => _$GraphQLOperationStatsEntityFromJson(json);

/// `query` or `mutation`.
@override@JsonKey(name: 'type') final  String type;
/// The operation name; null for anonymous operations.
@override@JsonKey(name: 'name') final  String? name;
/// Requests sent for this operation.
@override@JsonKey(name: 'count') final  int count;
/// Failed requests: no response, a rejected status, a body that is not
/// GraphQL, or GraphQL errors when the `graphqlErrorsAreFailures` setting
/// is on.
@override@JsonKey(name: 'failures') final  int failures;
/// Responses with data and errors. Also in [failures] when the setting
/// counts GraphQL errors as failures.
@override@JsonKey(name: 'partials') final  int partials;
/// Average time to a response; null when none completed.
@override@JsonKey(name: 'average_latency') final  Duration? averageLatency;

/// Create a copy of GraphQLOperationStatsEntity
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$GraphQLOperationStatsEntityCopyWith<_GraphQLOperationStatsEntity> get copyWith => __$GraphQLOperationStatsEntityCopyWithImpl<_GraphQLOperationStatsEntity>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$GraphQLOperationStatsEntityToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _GraphQLOperationStatsEntity&&(identical(other.type, type) || other.type == type)&&(identical(other.name, name) || other.name == name)&&(identical(other.count, count) || other.count == count)&&(identical(other.failures, failures) || other.failures == failures)&&(identical(other.partials, partials) || other.partials == partials)&&(identical(other.averageLatency, averageLatency) || other.averageLatency == averageLatency));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,type,name,count,failures,partials,averageLatency);
}

@override
String toString() {
    return 'GraphQLOperationStatsEntity(type: $type, name: $name, count: $count, failures: $failures, partials: $partials, averageLatency: $averageLatency)';
}


}

/// @nodoc
abstract mixin class _$GraphQLOperationStatsEntityCopyWith<$Res> implements $GraphQLOperationStatsEntityCopyWith<$Res> {
  factory _$GraphQLOperationStatsEntityCopyWith(_GraphQLOperationStatsEntity value, $Res Function(_GraphQLOperationStatsEntity) _then) = __$GraphQLOperationStatsEntityCopyWithImpl;
@override @useResult
$Res call({
@JsonKey(name: 'type') String type,@JsonKey(name: 'name') String? name,@JsonKey(name: 'count') int count,@JsonKey(name: 'failures') int failures,@JsonKey(name: 'partials') int partials,@JsonKey(name: 'average_latency') Duration? averageLatency
});




}
/// @nodoc
class __$GraphQLOperationStatsEntityCopyWithImpl<$Res>
    implements _$GraphQLOperationStatsEntityCopyWith<$Res> {
  __$GraphQLOperationStatsEntityCopyWithImpl(this._self, this._then);

  final _GraphQLOperationStatsEntity _self;
  final $Res Function(_GraphQLOperationStatsEntity) _then;

/// Create a copy of GraphQLOperationStatsEntity
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? type = null,Object? name = freezed,Object? count = null,Object? failures = null,Object? partials = null,Object? averageLatency = freezed,}) {
  return _then(_GraphQLOperationStatsEntity(
type: null == type ? _self.type : type // ignore: cast_nullable_to_non_nullable
as String,name: freezed == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String?,count: null == count ? _self.count : count // ignore: cast_nullable_to_non_nullable
as int,failures: null == failures ? _self.failures : failures // ignore: cast_nullable_to_non_nullable
as int,partials: null == partials ? _self.partials : partials // ignore: cast_nullable_to_non_nullable
as int,averageLatency: freezed == averageLatency ? _self.averageLatency : averageLatency // ignore: cast_nullable_to_non_nullable
as Duration?,
  ));
}


}

// dart format on
