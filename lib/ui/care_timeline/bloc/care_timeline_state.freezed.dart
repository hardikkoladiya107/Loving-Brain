// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'care_timeline_state.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$CareTimelineState {

 String get childId; String get childName; CarePartnerSnapshot? get snapshot; ApiResultStatus<dynamic> get loadStatus; ApiResultStatus<dynamic> get actionStatus;
/// Create a copy of CareTimelineState
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$CareTimelineStateCopyWith<CareTimelineState> get copyWith => _$CareTimelineStateCopyWithImpl<CareTimelineState>(this as CareTimelineState, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as CareTimelineState;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is CareTimelineState&&(identical(other.childId, _this.childId) || other.childId == _this.childId)&&(identical(other.childName, _this.childName) || other.childName == _this.childName)&&(identical(other.snapshot, _this.snapshot) || other.snapshot == _this.snapshot)&&(identical(other.loadStatus, _this.loadStatus) || other.loadStatus == _this.loadStatus)&&(identical(other.actionStatus, _this.actionStatus) || other.actionStatus == _this.actionStatus));
}


@override
int get hashCode {
  final _this = this as CareTimelineState;
  return Object.hash(runtimeType,_this.childId,_this.childName,_this.snapshot,_this.loadStatus,_this.actionStatus);
}

@override
String toString() {
  final _this = this as CareTimelineState;
  return 'CareTimelineState(childId: ${_this.childId}, childName: ${_this.childName}, snapshot: ${_this.snapshot}, loadStatus: ${_this.loadStatus}, actionStatus: ${_this.actionStatus})';
}


}

/// @nodoc
abstract mixin class $CareTimelineStateCopyWith<$Res>  {
  factory $CareTimelineStateCopyWith(CareTimelineState value, $Res Function(CareTimelineState) _then) = _$CareTimelineStateCopyWithImpl;
@useResult
$Res call({
 String childId, String childName, CarePartnerSnapshot? snapshot, ApiResultStatus<dynamic> loadStatus, ApiResultStatus<dynamic> actionStatus
});


$ApiResultStatusCopyWith<dynamic, $Res> get loadStatus;$ApiResultStatusCopyWith<dynamic, $Res> get actionStatus;

}
/// @nodoc
class _$CareTimelineStateCopyWithImpl<$Res>
    implements $CareTimelineStateCopyWith<$Res> {
  _$CareTimelineStateCopyWithImpl(this._self, this._then);

  final CareTimelineState _self;
  final $Res Function(CareTimelineState) _then;

/// Create a copy of CareTimelineState
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? childId = null,Object? childName = null,Object? snapshot = freezed,Object? loadStatus = null,Object? actionStatus = null,}) {
  return _then(CareTimelineState(
childId: null == childId ? _self.childId : childId // ignore: cast_nullable_to_non_nullable
as String,childName: null == childName ? _self.childName : childName // ignore: cast_nullable_to_non_nullable
as String,snapshot: freezed == snapshot ? _self.snapshot : snapshot // ignore: cast_nullable_to_non_nullable
as CarePartnerSnapshot?,loadStatus: null == loadStatus ? _self.loadStatus : loadStatus // ignore: cast_nullable_to_non_nullable
as ApiResultStatus<dynamic>,actionStatus: null == actionStatus ? _self.actionStatus : actionStatus // ignore: cast_nullable_to_non_nullable
as ApiResultStatus<dynamic>,
  ));
}
/// Create a copy of CareTimelineState
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$ApiResultStatusCopyWith<dynamic, $Res> get loadStatus {
  
  return $ApiResultStatusCopyWith<dynamic, $Res>(_self.loadStatus, (value) {
    return _then(_self.copyWith(loadStatus: value));
  });
}/// Create a copy of CareTimelineState
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$ApiResultStatusCopyWith<dynamic, $Res> get actionStatus {
  
  return $ApiResultStatusCopyWith<dynamic, $Res>(_self.actionStatus, (value) {
    return _then(_self.copyWith(actionStatus: value));
  });
}
}


/// Adds pattern-matching-related methods to [CareTimelineState].
extension CareTimelineStatePatterns on CareTimelineState {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _CareTimelineState value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _CareTimelineState() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _CareTimelineState value)  $default,){
final _that = this;
switch (_that) {
case _CareTimelineState():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _CareTimelineState value)?  $default,){
final _that = this;
switch (_that) {
case _CareTimelineState() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String childId,  String childName,  CarePartnerSnapshot? snapshot,  ApiResultStatus<dynamic> loadStatus,  ApiResultStatus<dynamic> actionStatus)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _CareTimelineState() when $default != null:
return $default(_that.childId,_that.childName,_that.snapshot,_that.loadStatus,_that.actionStatus);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String childId,  String childName,  CarePartnerSnapshot? snapshot,  ApiResultStatus<dynamic> loadStatus,  ApiResultStatus<dynamic> actionStatus)  $default,) {final _that = this;
switch (_that) {
case _CareTimelineState():
return $default(_that.childId,_that.childName,_that.snapshot,_that.loadStatus,_that.actionStatus);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String childId,  String childName,  CarePartnerSnapshot? snapshot,  ApiResultStatus<dynamic> loadStatus,  ApiResultStatus<dynamic> actionStatus)?  $default,) {final _that = this;
switch (_that) {
case _CareTimelineState() when $default != null:
return $default(_that.childId,_that.childName,_that.snapshot,_that.loadStatus,_that.actionStatus);case _:
  return null;

}
}

}

/// @nodoc


class _CareTimelineState implements CareTimelineState {
  const _CareTimelineState({this.childId = '', this.childName = '', this.snapshot, this.loadStatus = const ApiResultStatus.initial(), this.actionStatus = const ApiResultStatus.initial()});
  

@override@JsonKey() final  String childId;
@override@JsonKey() final  String childName;
@override final  CarePartnerSnapshot? snapshot;
@override@JsonKey() final  ApiResultStatus<dynamic> loadStatus;
@override@JsonKey() final  ApiResultStatus<dynamic> actionStatus;

/// Create a copy of CareTimelineState
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$CareTimelineStateCopyWith<_CareTimelineState> get copyWith => __$CareTimelineStateCopyWithImpl<_CareTimelineState>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _CareTimelineState&&(identical(other.childId, childId) || other.childId == childId)&&(identical(other.childName, childName) || other.childName == childName)&&(identical(other.snapshot, snapshot) || other.snapshot == snapshot)&&(identical(other.loadStatus, loadStatus) || other.loadStatus == loadStatus)&&(identical(other.actionStatus, actionStatus) || other.actionStatus == actionStatus));
}


@override
int get hashCode {
    return Object.hash(runtimeType,childId,childName,snapshot,loadStatus,actionStatus);
}

@override
String toString() {
    return 'CareTimelineState(childId: $childId, childName: $childName, snapshot: $snapshot, loadStatus: $loadStatus, actionStatus: $actionStatus)';
}


}

/// @nodoc
abstract mixin class _$CareTimelineStateCopyWith<$Res> implements $CareTimelineStateCopyWith<$Res> {
  factory _$CareTimelineStateCopyWith(_CareTimelineState value, $Res Function(_CareTimelineState) _then) = __$CareTimelineStateCopyWithImpl;
@override @useResult
$Res call({
 String childId, String childName, CarePartnerSnapshot? snapshot, ApiResultStatus<dynamic> loadStatus, ApiResultStatus<dynamic> actionStatus
});


@override $ApiResultStatusCopyWith<dynamic, $Res> get loadStatus;@override $ApiResultStatusCopyWith<dynamic, $Res> get actionStatus;

}
/// @nodoc
class __$CareTimelineStateCopyWithImpl<$Res>
    implements _$CareTimelineStateCopyWith<$Res> {
  __$CareTimelineStateCopyWithImpl(this._self, this._then);

  final _CareTimelineState _self;
  final $Res Function(_CareTimelineState) _then;

/// Create a copy of CareTimelineState
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? childId = null,Object? childName = null,Object? snapshot = freezed,Object? loadStatus = null,Object? actionStatus = null,}) {
  return _then(_CareTimelineState(
childId: null == childId ? _self.childId : childId // ignore: cast_nullable_to_non_nullable
as String,childName: null == childName ? _self.childName : childName // ignore: cast_nullable_to_non_nullable
as String,snapshot: freezed == snapshot ? _self.snapshot : snapshot // ignore: cast_nullable_to_non_nullable
as CarePartnerSnapshot?,loadStatus: null == loadStatus ? _self.loadStatus : loadStatus // ignore: cast_nullable_to_non_nullable
as ApiResultStatus<dynamic>,actionStatus: null == actionStatus ? _self.actionStatus : actionStatus // ignore: cast_nullable_to_non_nullable
as ApiResultStatus<dynamic>,
  ));
}

/// Create a copy of CareTimelineState
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$ApiResultStatusCopyWith<dynamic, $Res> get loadStatus {
  
  return $ApiResultStatusCopyWith<dynamic, $Res>(_self.loadStatus, (value) {
    return _then(_self.copyWith(loadStatus: value));
  });
}/// Create a copy of CareTimelineState
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$ApiResultStatusCopyWith<dynamic, $Res> get actionStatus {
  
  return $ApiResultStatusCopyWith<dynamic, $Res>(_self.actionStatus, (value) {
    return _then(_self.copyWith(actionStatus: value));
  });
}
}

// dart format on
