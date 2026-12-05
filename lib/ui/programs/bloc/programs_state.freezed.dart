// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'programs_state.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$ProgramsState {

 CarePartnerSnapshot? get snapshot; String get selectedProgramId; String get selectedModuleId; ApiResultStatus<dynamic> get loadStatus; ApiResultStatus<dynamic> get progressStatus;
/// Create a copy of ProgramsState
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$ProgramsStateCopyWith<ProgramsState> get copyWith => _$ProgramsStateCopyWithImpl<ProgramsState>(this as ProgramsState, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as ProgramsState;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is ProgramsState&&(identical(other.snapshot, _this.snapshot) || other.snapshot == _this.snapshot)&&(identical(other.selectedProgramId, _this.selectedProgramId) || other.selectedProgramId == _this.selectedProgramId)&&(identical(other.selectedModuleId, _this.selectedModuleId) || other.selectedModuleId == _this.selectedModuleId)&&(identical(other.loadStatus, _this.loadStatus) || other.loadStatus == _this.loadStatus)&&(identical(other.progressStatus, _this.progressStatus) || other.progressStatus == _this.progressStatus));
}


@override
int get hashCode {
  final _this = this as ProgramsState;
  return Object.hash(runtimeType,_this.snapshot,_this.selectedProgramId,_this.selectedModuleId,_this.loadStatus,_this.progressStatus);
}

@override
String toString() {
  final _this = this as ProgramsState;
  return 'ProgramsState(snapshot: ${_this.snapshot}, selectedProgramId: ${_this.selectedProgramId}, selectedModuleId: ${_this.selectedModuleId}, loadStatus: ${_this.loadStatus}, progressStatus: ${_this.progressStatus})';
}


}

/// @nodoc
abstract mixin class $ProgramsStateCopyWith<$Res>  {
  factory $ProgramsStateCopyWith(ProgramsState value, $Res Function(ProgramsState) _then) = _$ProgramsStateCopyWithImpl;
@useResult
$Res call({
 CarePartnerSnapshot? snapshot, String selectedProgramId, String selectedModuleId, ApiResultStatus<dynamic> loadStatus, ApiResultStatus<dynamic> progressStatus
});


$ApiResultStatusCopyWith<dynamic, $Res> get loadStatus;$ApiResultStatusCopyWith<dynamic, $Res> get progressStatus;

}
/// @nodoc
class _$ProgramsStateCopyWithImpl<$Res>
    implements $ProgramsStateCopyWith<$Res> {
  _$ProgramsStateCopyWithImpl(this._self, this._then);

  final ProgramsState _self;
  final $Res Function(ProgramsState) _then;

/// Create a copy of ProgramsState
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? snapshot = freezed,Object? selectedProgramId = null,Object? selectedModuleId = null,Object? loadStatus = null,Object? progressStatus = null,}) {
  return _then(ProgramsState(
snapshot: freezed == snapshot ? _self.snapshot : snapshot // ignore: cast_nullable_to_non_nullable
as CarePartnerSnapshot?,selectedProgramId: null == selectedProgramId ? _self.selectedProgramId : selectedProgramId // ignore: cast_nullable_to_non_nullable
as String,selectedModuleId: null == selectedModuleId ? _self.selectedModuleId : selectedModuleId // ignore: cast_nullable_to_non_nullable
as String,loadStatus: null == loadStatus ? _self.loadStatus : loadStatus // ignore: cast_nullable_to_non_nullable
as ApiResultStatus<dynamic>,progressStatus: null == progressStatus ? _self.progressStatus : progressStatus // ignore: cast_nullable_to_non_nullable
as ApiResultStatus<dynamic>,
  ));
}
/// Create a copy of ProgramsState
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$ApiResultStatusCopyWith<dynamic, $Res> get loadStatus {
  
  return $ApiResultStatusCopyWith<dynamic, $Res>(_self.loadStatus, (value) {
    return _then(_self.copyWith(loadStatus: value));
  });
}/// Create a copy of ProgramsState
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$ApiResultStatusCopyWith<dynamic, $Res> get progressStatus {
  
  return $ApiResultStatusCopyWith<dynamic, $Res>(_self.progressStatus, (value) {
    return _then(_self.copyWith(progressStatus: value));
  });
}
}


/// Adds pattern-matching-related methods to [ProgramsState].
extension ProgramsStatePatterns on ProgramsState {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _ProgramsState value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _ProgramsState() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _ProgramsState value)  $default,){
final _that = this;
switch (_that) {
case _ProgramsState():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _ProgramsState value)?  $default,){
final _that = this;
switch (_that) {
case _ProgramsState() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( CarePartnerSnapshot? snapshot,  String selectedProgramId,  String selectedModuleId,  ApiResultStatus<dynamic> loadStatus,  ApiResultStatus<dynamic> progressStatus)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _ProgramsState() when $default != null:
return $default(_that.snapshot,_that.selectedProgramId,_that.selectedModuleId,_that.loadStatus,_that.progressStatus);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( CarePartnerSnapshot? snapshot,  String selectedProgramId,  String selectedModuleId,  ApiResultStatus<dynamic> loadStatus,  ApiResultStatus<dynamic> progressStatus)  $default,) {final _that = this;
switch (_that) {
case _ProgramsState():
return $default(_that.snapshot,_that.selectedProgramId,_that.selectedModuleId,_that.loadStatus,_that.progressStatus);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( CarePartnerSnapshot? snapshot,  String selectedProgramId,  String selectedModuleId,  ApiResultStatus<dynamic> loadStatus,  ApiResultStatus<dynamic> progressStatus)?  $default,) {final _that = this;
switch (_that) {
case _ProgramsState() when $default != null:
return $default(_that.snapshot,_that.selectedProgramId,_that.selectedModuleId,_that.loadStatus,_that.progressStatus);case _:
  return null;

}
}

}

/// @nodoc


class _ProgramsState implements ProgramsState {
  const _ProgramsState({this.snapshot, this.selectedProgramId = '', this.selectedModuleId = '', this.loadStatus = const ApiResultStatus.initial(), this.progressStatus = const ApiResultStatus.initial()});
  

@override final  CarePartnerSnapshot? snapshot;
@override@JsonKey() final  String selectedProgramId;
@override@JsonKey() final  String selectedModuleId;
@override@JsonKey() final  ApiResultStatus<dynamic> loadStatus;
@override@JsonKey() final  ApiResultStatus<dynamic> progressStatus;

/// Create a copy of ProgramsState
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$ProgramsStateCopyWith<_ProgramsState> get copyWith => __$ProgramsStateCopyWithImpl<_ProgramsState>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _ProgramsState&&(identical(other.snapshot, snapshot) || other.snapshot == snapshot)&&(identical(other.selectedProgramId, selectedProgramId) || other.selectedProgramId == selectedProgramId)&&(identical(other.selectedModuleId, selectedModuleId) || other.selectedModuleId == selectedModuleId)&&(identical(other.loadStatus, loadStatus) || other.loadStatus == loadStatus)&&(identical(other.progressStatus, progressStatus) || other.progressStatus == progressStatus));
}


@override
int get hashCode {
    return Object.hash(runtimeType,snapshot,selectedProgramId,selectedModuleId,loadStatus,progressStatus);
}

@override
String toString() {
    return 'ProgramsState(snapshot: $snapshot, selectedProgramId: $selectedProgramId, selectedModuleId: $selectedModuleId, loadStatus: $loadStatus, progressStatus: $progressStatus)';
}


}

/// @nodoc
abstract mixin class _$ProgramsStateCopyWith<$Res> implements $ProgramsStateCopyWith<$Res> {
  factory _$ProgramsStateCopyWith(_ProgramsState value, $Res Function(_ProgramsState) _then) = __$ProgramsStateCopyWithImpl;
@override @useResult
$Res call({
 CarePartnerSnapshot? snapshot, String selectedProgramId, String selectedModuleId, ApiResultStatus<dynamic> loadStatus, ApiResultStatus<dynamic> progressStatus
});


@override $ApiResultStatusCopyWith<dynamic, $Res> get loadStatus;@override $ApiResultStatusCopyWith<dynamic, $Res> get progressStatus;

}
/// @nodoc
class __$ProgramsStateCopyWithImpl<$Res>
    implements _$ProgramsStateCopyWith<$Res> {
  __$ProgramsStateCopyWithImpl(this._self, this._then);

  final _ProgramsState _self;
  final $Res Function(_ProgramsState) _then;

/// Create a copy of ProgramsState
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? snapshot = freezed,Object? selectedProgramId = null,Object? selectedModuleId = null,Object? loadStatus = null,Object? progressStatus = null,}) {
  return _then(_ProgramsState(
snapshot: freezed == snapshot ? _self.snapshot : snapshot // ignore: cast_nullable_to_non_nullable
as CarePartnerSnapshot?,selectedProgramId: null == selectedProgramId ? _self.selectedProgramId : selectedProgramId // ignore: cast_nullable_to_non_nullable
as String,selectedModuleId: null == selectedModuleId ? _self.selectedModuleId : selectedModuleId // ignore: cast_nullable_to_non_nullable
as String,loadStatus: null == loadStatus ? _self.loadStatus : loadStatus // ignore: cast_nullable_to_non_nullable
as ApiResultStatus<dynamic>,progressStatus: null == progressStatus ? _self.progressStatus : progressStatus // ignore: cast_nullable_to_non_nullable
as ApiResultStatus<dynamic>,
  ));
}

/// Create a copy of ProgramsState
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$ApiResultStatusCopyWith<dynamic, $Res> get loadStatus {
  
  return $ApiResultStatusCopyWith<dynamic, $Res>(_self.loadStatus, (value) {
    return _then(_self.copyWith(loadStatus: value));
  });
}/// Create a copy of ProgramsState
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$ApiResultStatusCopyWith<dynamic, $Res> get progressStatus {
  
  return $ApiResultStatusCopyWith<dynamic, $Res>(_self.progressStatus, (value) {
    return _then(_self.copyWith(progressStatus: value));
  });
}
}

// dart format on
