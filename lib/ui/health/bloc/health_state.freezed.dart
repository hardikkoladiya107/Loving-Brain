// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'health_state.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$HealthState {

 bool get isLoading; String get childId; String get childName; int get selectedRangeDays; bool get canViewHealth; List<HealthLogModel> get logs; ApiResultStatus<dynamic> get saveStatus;
/// Create a copy of HealthState
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$HealthStateCopyWith<HealthState> get copyWith => _$HealthStateCopyWithImpl<HealthState>(this as HealthState, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as HealthState;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is HealthState&&(identical(other.isLoading, _this.isLoading) || other.isLoading == _this.isLoading)&&(identical(other.childId, _this.childId) || other.childId == _this.childId)&&(identical(other.childName, _this.childName) || other.childName == _this.childName)&&(identical(other.selectedRangeDays, _this.selectedRangeDays) || other.selectedRangeDays == _this.selectedRangeDays)&&(identical(other.canViewHealth, _this.canViewHealth) || other.canViewHealth == _this.canViewHealth)&&const DeepCollectionEquality().equals(other.logs, _this.logs)&&(identical(other.saveStatus, _this.saveStatus) || other.saveStatus == _this.saveStatus));
}


@override
int get hashCode {
  final _this = this as HealthState;
  return Object.hash(runtimeType,_this.isLoading,_this.childId,_this.childName,_this.selectedRangeDays,_this.canViewHealth,const DeepCollectionEquality().hash(_this.logs),_this.saveStatus);
}

@override
String toString() {
  final _this = this as HealthState;
  return 'HealthState(isLoading: ${_this.isLoading}, childId: ${_this.childId}, childName: ${_this.childName}, selectedRangeDays: ${_this.selectedRangeDays}, canViewHealth: ${_this.canViewHealth}, logs: ${_this.logs}, saveStatus: ${_this.saveStatus})';
}


}

/// @nodoc
abstract mixin class $HealthStateCopyWith<$Res>  {
  factory $HealthStateCopyWith(HealthState value, $Res Function(HealthState) _then) = _$HealthStateCopyWithImpl;
@useResult
$Res call({
 bool isLoading, String childId, String childName, int selectedRangeDays, bool canViewHealth, List<HealthLogModel> logs, ApiResultStatus<dynamic> saveStatus
});


$ApiResultStatusCopyWith<dynamic, $Res> get saveStatus;

}
/// @nodoc
class _$HealthStateCopyWithImpl<$Res>
    implements $HealthStateCopyWith<$Res> {
  _$HealthStateCopyWithImpl(this._self, this._then);

  final HealthState _self;
  final $Res Function(HealthState) _then;

/// Create a copy of HealthState
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? isLoading = null,Object? childId = null,Object? childName = null,Object? selectedRangeDays = null,Object? canViewHealth = null,Object? logs = null,Object? saveStatus = null,}) {
  return _then(HealthState(
isLoading: null == isLoading ? _self.isLoading : isLoading // ignore: cast_nullable_to_non_nullable
as bool,childId: null == childId ? _self.childId : childId // ignore: cast_nullable_to_non_nullable
as String,childName: null == childName ? _self.childName : childName // ignore: cast_nullable_to_non_nullable
as String,selectedRangeDays: null == selectedRangeDays ? _self.selectedRangeDays : selectedRangeDays // ignore: cast_nullable_to_non_nullable
as int,canViewHealth: null == canViewHealth ? _self.canViewHealth : canViewHealth // ignore: cast_nullable_to_non_nullable
as bool,logs: null == logs ? _self.logs : logs // ignore: cast_nullable_to_non_nullable
as List<HealthLogModel>,saveStatus: null == saveStatus ? _self.saveStatus : saveStatus // ignore: cast_nullable_to_non_nullable
as ApiResultStatus<dynamic>,
  ));
}
/// Create a copy of HealthState
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$ApiResultStatusCopyWith<dynamic, $Res> get saveStatus {
  
  return $ApiResultStatusCopyWith<dynamic, $Res>(_self.saveStatus, (value) {
    return _then(_self.copyWith(saveStatus: value));
  });
}
}


/// Adds pattern-matching-related methods to [HealthState].
extension HealthStatePatterns on HealthState {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _HealthState value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _HealthState() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _HealthState value)  $default,){
final _that = this;
switch (_that) {
case _HealthState():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _HealthState value)?  $default,){
final _that = this;
switch (_that) {
case _HealthState() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( bool isLoading,  String childId,  String childName,  int selectedRangeDays,  bool canViewHealth,  List<HealthLogModel> logs,  ApiResultStatus<dynamic> saveStatus)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _HealthState() when $default != null:
return $default(_that.isLoading,_that.childId,_that.childName,_that.selectedRangeDays,_that.canViewHealth,_that.logs,_that.saveStatus);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( bool isLoading,  String childId,  String childName,  int selectedRangeDays,  bool canViewHealth,  List<HealthLogModel> logs,  ApiResultStatus<dynamic> saveStatus)  $default,) {final _that = this;
switch (_that) {
case _HealthState():
return $default(_that.isLoading,_that.childId,_that.childName,_that.selectedRangeDays,_that.canViewHealth,_that.logs,_that.saveStatus);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( bool isLoading,  String childId,  String childName,  int selectedRangeDays,  bool canViewHealth,  List<HealthLogModel> logs,  ApiResultStatus<dynamic> saveStatus)?  $default,) {final _that = this;
switch (_that) {
case _HealthState() when $default != null:
return $default(_that.isLoading,_that.childId,_that.childName,_that.selectedRangeDays,_that.canViewHealth,_that.logs,_that.saveStatus);case _:
  return null;

}
}

}

/// @nodoc


class _HealthState implements HealthState {
  const _HealthState({this.isLoading = false, this.childId = '', this.childName = 'Child', this.selectedRangeDays = 7, this.canViewHealth = true,  List<HealthLogModel> logs = const [], this.saveStatus = const ApiResultStatus.initial()}): _logs = logs;
  

@override@JsonKey() final  bool isLoading;
@override@JsonKey() final  String childId;
@override@JsonKey() final  String childName;
@override@JsonKey() final  int selectedRangeDays;
@override@JsonKey() final  bool canViewHealth;
 final  List<HealthLogModel> _logs;
@override@JsonKey() List<HealthLogModel> get logs {
  if (_logs is EqualUnmodifiableListView) return _logs;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_logs);
}

@override@JsonKey() final  ApiResultStatus<dynamic> saveStatus;

/// Create a copy of HealthState
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$HealthStateCopyWith<_HealthState> get copyWith => __$HealthStateCopyWithImpl<_HealthState>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _HealthState&&(identical(other.isLoading, isLoading) || other.isLoading == isLoading)&&(identical(other.childId, childId) || other.childId == childId)&&(identical(other.childName, childName) || other.childName == childName)&&(identical(other.selectedRangeDays, selectedRangeDays) || other.selectedRangeDays == selectedRangeDays)&&(identical(other.canViewHealth, canViewHealth) || other.canViewHealth == canViewHealth)&&const DeepCollectionEquality().equals(other.logs, _logs)&&(identical(other.saveStatus, saveStatus) || other.saveStatus == saveStatus));
}


@override
int get hashCode {
    return Object.hash(runtimeType,isLoading,childId,childName,selectedRangeDays,canViewHealth,const DeepCollectionEquality().hash(_logs),saveStatus);
}

@override
String toString() {
    return 'HealthState(isLoading: $isLoading, childId: $childId, childName: $childName, selectedRangeDays: $selectedRangeDays, canViewHealth: $canViewHealth, logs: $logs, saveStatus: $saveStatus)';
}


}

/// @nodoc
abstract mixin class _$HealthStateCopyWith<$Res> implements $HealthStateCopyWith<$Res> {
  factory _$HealthStateCopyWith(_HealthState value, $Res Function(_HealthState) _then) = __$HealthStateCopyWithImpl;
@override @useResult
$Res call({
 bool isLoading, String childId, String childName, int selectedRangeDays, bool canViewHealth, List<HealthLogModel> logs, ApiResultStatus<dynamic> saveStatus
});


@override $ApiResultStatusCopyWith<dynamic, $Res> get saveStatus;

}
/// @nodoc
class __$HealthStateCopyWithImpl<$Res>
    implements _$HealthStateCopyWith<$Res> {
  __$HealthStateCopyWithImpl(this._self, this._then);

  final _HealthState _self;
  final $Res Function(_HealthState) _then;

/// Create a copy of HealthState
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? isLoading = null,Object? childId = null,Object? childName = null,Object? selectedRangeDays = null,Object? canViewHealth = null,Object? logs = null,Object? saveStatus = null,}) {
  return _then(_HealthState(
isLoading: null == isLoading ? _self.isLoading : isLoading // ignore: cast_nullable_to_non_nullable
as bool,childId: null == childId ? _self.childId : childId // ignore: cast_nullable_to_non_nullable
as String,childName: null == childName ? _self.childName : childName // ignore: cast_nullable_to_non_nullable
as String,selectedRangeDays: null == selectedRangeDays ? _self.selectedRangeDays : selectedRangeDays // ignore: cast_nullable_to_non_nullable
as int,canViewHealth: null == canViewHealth ? _self.canViewHealth : canViewHealth // ignore: cast_nullable_to_non_nullable
as bool,logs: null == logs ? _self._logs : logs // ignore: cast_nullable_to_non_nullable
as List<HealthLogModel>,saveStatus: null == saveStatus ? _self.saveStatus : saveStatus // ignore: cast_nullable_to_non_nullable
as ApiResultStatus<dynamic>,
  ));
}

/// Create a copy of HealthState
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$ApiResultStatusCopyWith<dynamic, $Res> get saveStatus {
  
  return $ApiResultStatusCopyWith<dynamic, $Res>(_self.saveStatus, (value) {
    return _then(_self.copyWith(saveStatus: value));
  });
}
}

// dart format on
