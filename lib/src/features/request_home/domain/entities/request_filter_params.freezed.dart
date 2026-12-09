// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'request_filter_params.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$RequestFilterParams {

/// Status filter.
 RequestStatusFilter get status;/// All, plain HTTP, or GraphQL requests.
 DioLensRequestKind get kind;/// Upper-case methods to show; empty shows every method.
 Set<String> get methods;/// Text matched against method, host, path and query; empty matches
/// everything.
 String get search;/// Shows only simulated requests.
 bool get simulatedOnly;/// Shows only requests simulated by the rule with this id.
 String? get simulationRuleId;/// Shows only GraphQL requests whose answer has errors, partial data, or
/// is not GraphQL at all.
 bool get graphqlErrorsOnly;/// GraphQL operation types to show (`query`, `mutation`); empty shows
/// every request.
 Set<String> get graphqlTypes;
/// Create a copy of RequestFilterParams
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$RequestFilterParamsCopyWith<RequestFilterParams> get copyWith => _$RequestFilterParamsCopyWithImpl<RequestFilterParams>(this as RequestFilterParams, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as RequestFilterParams;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is RequestFilterParams&&(identical(other.status, _this.status) || other.status == _this.status)&&(identical(other.kind, _this.kind) || other.kind == _this.kind)&&const DeepCollectionEquality().equals(other.methods, _this.methods)&&(identical(other.search, _this.search) || other.search == _this.search)&&(identical(other.simulatedOnly, _this.simulatedOnly) || other.simulatedOnly == _this.simulatedOnly)&&(identical(other.simulationRuleId, _this.simulationRuleId) || other.simulationRuleId == _this.simulationRuleId)&&(identical(other.graphqlErrorsOnly, _this.graphqlErrorsOnly) || other.graphqlErrorsOnly == _this.graphqlErrorsOnly)&&const DeepCollectionEquality().equals(other.graphqlTypes, _this.graphqlTypes));
}


@override
int get hashCode {
  final _this = this as RequestFilterParams;
  return Object.hash(runtimeType,_this.status,_this.kind,const DeepCollectionEquality().hash(_this.methods),_this.search,_this.simulatedOnly,_this.simulationRuleId,_this.graphqlErrorsOnly,const DeepCollectionEquality().hash(_this.graphqlTypes));
}

@override
String toString() {
  final _this = this as RequestFilterParams;
  return 'RequestFilterParams(status: ${_this.status}, kind: ${_this.kind}, methods: ${_this.methods}, search: ${_this.search}, simulatedOnly: ${_this.simulatedOnly}, simulationRuleId: ${_this.simulationRuleId}, graphqlErrorsOnly: ${_this.graphqlErrorsOnly}, graphqlTypes: ${_this.graphqlTypes})';
}


}

/// @nodoc
abstract mixin class $RequestFilterParamsCopyWith<$Res>  {
  factory $RequestFilterParamsCopyWith(RequestFilterParams value, $Res Function(RequestFilterParams) _then) = _$RequestFilterParamsCopyWithImpl;
@useResult
$Res call({
 RequestStatusFilter status, DioLensRequestKind kind, Set<String> methods, String search, bool simulatedOnly, String? simulationRuleId, bool graphqlErrorsOnly, Set<String> graphqlTypes
});




}
/// @nodoc
class _$RequestFilterParamsCopyWithImpl<$Res>
    implements $RequestFilterParamsCopyWith<$Res> {
  _$RequestFilterParamsCopyWithImpl(this._self, this._then);

  final RequestFilterParams _self;
  final $Res Function(RequestFilterParams) _then;

/// Create a copy of RequestFilterParams
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? status = null,Object? kind = null,Object? methods = null,Object? search = null,Object? simulatedOnly = null,Object? simulationRuleId = freezed,Object? graphqlErrorsOnly = null,Object? graphqlTypes = null,}) {
  return _then(RequestFilterParams(
status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as RequestStatusFilter,kind: null == kind ? _self.kind : kind // ignore: cast_nullable_to_non_nullable
as DioLensRequestKind,methods: null == methods ? _self.methods : methods // ignore: cast_nullable_to_non_nullable
as Set<String>,search: null == search ? _self.search : search // ignore: cast_nullable_to_non_nullable
as String,simulatedOnly: null == simulatedOnly ? _self.simulatedOnly : simulatedOnly // ignore: cast_nullable_to_non_nullable
as bool,simulationRuleId: freezed == simulationRuleId ? _self.simulationRuleId : simulationRuleId // ignore: cast_nullable_to_non_nullable
as String?,graphqlErrorsOnly: null == graphqlErrorsOnly ? _self.graphqlErrorsOnly : graphqlErrorsOnly // ignore: cast_nullable_to_non_nullable
as bool,graphqlTypes: null == graphqlTypes ? _self.graphqlTypes : graphqlTypes // ignore: cast_nullable_to_non_nullable
as Set<String>,
  ));
}

}


/// Adds pattern-matching-related methods to [RequestFilterParams].
extension RequestFilterParamsPatterns on RequestFilterParams {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _RequestFilterParams value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _RequestFilterParams() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _RequestFilterParams value)  $default,){
final _that = this;
switch (_that) {
case _RequestFilterParams():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _RequestFilterParams value)?  $default,){
final _that = this;
switch (_that) {
case _RequestFilterParams() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( RequestStatusFilter status,  DioLensRequestKind kind,  Set<String> methods,  String search,  bool simulatedOnly,  String? simulationRuleId,  bool graphqlErrorsOnly,  Set<String> graphqlTypes)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _RequestFilterParams() when $default != null:
return $default(_that.status,_that.kind,_that.methods,_that.search,_that.simulatedOnly,_that.simulationRuleId,_that.graphqlErrorsOnly,_that.graphqlTypes);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( RequestStatusFilter status,  DioLensRequestKind kind,  Set<String> methods,  String search,  bool simulatedOnly,  String? simulationRuleId,  bool graphqlErrorsOnly,  Set<String> graphqlTypes)  $default,) {final _that = this;
switch (_that) {
case _RequestFilterParams():
return $default(_that.status,_that.kind,_that.methods,_that.search,_that.simulatedOnly,_that.simulationRuleId,_that.graphqlErrorsOnly,_that.graphqlTypes);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( RequestStatusFilter status,  DioLensRequestKind kind,  Set<String> methods,  String search,  bool simulatedOnly,  String? simulationRuleId,  bool graphqlErrorsOnly,  Set<String> graphqlTypes)?  $default,) {final _that = this;
switch (_that) {
case _RequestFilterParams() when $default != null:
return $default(_that.status,_that.kind,_that.methods,_that.search,_that.simulatedOnly,_that.simulationRuleId,_that.graphqlErrorsOnly,_that.graphqlTypes);case _:
  return null;

}
}

}

/// @nodoc


class _RequestFilterParams extends RequestFilterParams {
  const _RequestFilterParams({this.status = RequestStatusFilter.all, this.kind = DioLensRequestKind.all,  Set<String> methods = const <String>{}, this.search = '', this.simulatedOnly = false, this.simulationRuleId, this.graphqlErrorsOnly = false,  Set<String> graphqlTypes = const <String>{}}): _methods = methods,_graphqlTypes = graphqlTypes,super._();
  

/// Status filter.
@override@JsonKey() final  RequestStatusFilter status;
/// All, plain HTTP, or GraphQL requests.
@override@JsonKey() final  DioLensRequestKind kind;
/// Upper-case methods to show; empty shows every method.
 final  Set<String> _methods;
/// Upper-case methods to show; empty shows every method.
@override@JsonKey() Set<String> get methods {
  if (_methods is EqualUnmodifiableSetView) return _methods;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableSetView(_methods);
}

/// Text matched against method, host, path and query; empty matches
/// everything.
@override@JsonKey() final  String search;
/// Shows only simulated requests.
@override@JsonKey() final  bool simulatedOnly;
/// Shows only requests simulated by the rule with this id.
@override final  String? simulationRuleId;
/// Shows only GraphQL requests whose answer has errors, partial data, or
/// is not GraphQL at all.
@override@JsonKey() final  bool graphqlErrorsOnly;
/// GraphQL operation types to show (`query`, `mutation`); empty shows
/// every request.
 final  Set<String> _graphqlTypes;
/// GraphQL operation types to show (`query`, `mutation`); empty shows
/// every request.
@override@JsonKey() Set<String> get graphqlTypes {
  if (_graphqlTypes is EqualUnmodifiableSetView) return _graphqlTypes;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableSetView(_graphqlTypes);
}


/// Create a copy of RequestFilterParams
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$RequestFilterParamsCopyWith<_RequestFilterParams> get copyWith => __$RequestFilterParamsCopyWithImpl<_RequestFilterParams>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _RequestFilterParams&&(identical(other.status, status) || other.status == status)&&(identical(other.kind, kind) || other.kind == kind)&&const DeepCollectionEquality().equals(other.methods, _methods)&&(identical(other.search, search) || other.search == search)&&(identical(other.simulatedOnly, simulatedOnly) || other.simulatedOnly == simulatedOnly)&&(identical(other.simulationRuleId, simulationRuleId) || other.simulationRuleId == simulationRuleId)&&(identical(other.graphqlErrorsOnly, graphqlErrorsOnly) || other.graphqlErrorsOnly == graphqlErrorsOnly)&&const DeepCollectionEquality().equals(other.graphqlTypes, _graphqlTypes));
}


@override
int get hashCode {
    return Object.hash(runtimeType,status,kind,const DeepCollectionEquality().hash(_methods),search,simulatedOnly,simulationRuleId,graphqlErrorsOnly,const DeepCollectionEquality().hash(_graphqlTypes));
}

@override
String toString() {
    return 'RequestFilterParams(status: $status, kind: $kind, methods: $methods, search: $search, simulatedOnly: $simulatedOnly, simulationRuleId: $simulationRuleId, graphqlErrorsOnly: $graphqlErrorsOnly, graphqlTypes: $graphqlTypes)';
}


}

/// @nodoc
abstract mixin class _$RequestFilterParamsCopyWith<$Res> implements $RequestFilterParamsCopyWith<$Res> {
  factory _$RequestFilterParamsCopyWith(_RequestFilterParams value, $Res Function(_RequestFilterParams) _then) = __$RequestFilterParamsCopyWithImpl;
@override @useResult
$Res call({
 RequestStatusFilter status, DioLensRequestKind kind, Set<String> methods, String search, bool simulatedOnly, String? simulationRuleId, bool graphqlErrorsOnly, Set<String> graphqlTypes
});




}
/// @nodoc
class __$RequestFilterParamsCopyWithImpl<$Res>
    implements _$RequestFilterParamsCopyWith<$Res> {
  __$RequestFilterParamsCopyWithImpl(this._self, this._then);

  final _RequestFilterParams _self;
  final $Res Function(_RequestFilterParams) _then;

/// Create a copy of RequestFilterParams
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? status = null,Object? kind = null,Object? methods = null,Object? search = null,Object? simulatedOnly = null,Object? simulationRuleId = freezed,Object? graphqlErrorsOnly = null,Object? graphqlTypes = null,}) {
  return _then(_RequestFilterParams(
status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as RequestStatusFilter,kind: null == kind ? _self.kind : kind // ignore: cast_nullable_to_non_nullable
as DioLensRequestKind,methods: null == methods ? _self._methods : methods // ignore: cast_nullable_to_non_nullable
as Set<String>,search: null == search ? _self.search : search // ignore: cast_nullable_to_non_nullable
as String,simulatedOnly: null == simulatedOnly ? _self.simulatedOnly : simulatedOnly // ignore: cast_nullable_to_non_nullable
as bool,simulationRuleId: freezed == simulationRuleId ? _self.simulationRuleId : simulationRuleId // ignore: cast_nullable_to_non_nullable
as String?,graphqlErrorsOnly: null == graphqlErrorsOnly ? _self.graphqlErrorsOnly : graphqlErrorsOnly // ignore: cast_nullable_to_non_nullable
as bool,graphqlTypes: null == graphqlTypes ? _self._graphqlTypes : graphqlTypes // ignore: cast_nullable_to_non_nullable
as Set<String>,
  ));
}


}

// dart format on
