// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'short_program_state.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$ShortProgramState {

 ShortProgramItem? get program; List<String> get completedLessonIds; bool get hasFullAccess; bool get startedLearningView; bool get isNotFound; int get activeTabIndex; ApiResultStatus<dynamic> get loadStatus; ApiResultStatus<dynamic> get lessonStatus;
/// Create a copy of ShortProgramState
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$ShortProgramStateCopyWith<ShortProgramState> get copyWith => _$ShortProgramStateCopyWithImpl<ShortProgramState>(this as ShortProgramState, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as ShortProgramState;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is ShortProgramState&&(identical(other.program, _this.program) || other.program == _this.program)&&const DeepCollectionEquality().equals(other.completedLessonIds, _this.completedLessonIds)&&(identical(other.hasFullAccess, _this.hasFullAccess) || other.hasFullAccess == _this.hasFullAccess)&&(identical(other.startedLearningView, _this.startedLearningView) || other.startedLearningView == _this.startedLearningView)&&(identical(other.isNotFound, _this.isNotFound) || other.isNotFound == _this.isNotFound)&&(identical(other.activeTabIndex, _this.activeTabIndex) || other.activeTabIndex == _this.activeTabIndex)&&(identical(other.loadStatus, _this.loadStatus) || other.loadStatus == _this.loadStatus)&&(identical(other.lessonStatus, _this.lessonStatus) || other.lessonStatus == _this.lessonStatus));
}


@override
int get hashCode {
  final _this = this as ShortProgramState;
  return Object.hash(runtimeType,_this.program,const DeepCollectionEquality().hash(_this.completedLessonIds),_this.hasFullAccess,_this.startedLearningView,_this.isNotFound,_this.activeTabIndex,_this.loadStatus,_this.lessonStatus);
}

@override
String toString() {
  final _this = this as ShortProgramState;
  return 'ShortProgramState(program: ${_this.program}, completedLessonIds: ${_this.completedLessonIds}, hasFullAccess: ${_this.hasFullAccess}, startedLearningView: ${_this.startedLearningView}, isNotFound: ${_this.isNotFound}, activeTabIndex: ${_this.activeTabIndex}, loadStatus: ${_this.loadStatus}, lessonStatus: ${_this.lessonStatus})';
}


}

/// @nodoc
abstract mixin class $ShortProgramStateCopyWith<$Res>  {
  factory $ShortProgramStateCopyWith(ShortProgramState value, $Res Function(ShortProgramState) _then) = _$ShortProgramStateCopyWithImpl;
@useResult
$Res call({
 ShortProgramItem? program, List<String> completedLessonIds, bool hasFullAccess, bool startedLearningView, bool isNotFound, int activeTabIndex, ApiResultStatus<dynamic> loadStatus, ApiResultStatus<dynamic> lessonStatus
});


$ApiResultStatusCopyWith<dynamic, $Res> get loadStatus;$ApiResultStatusCopyWith<dynamic, $Res> get lessonStatus;

}
/// @nodoc
class _$ShortProgramStateCopyWithImpl<$Res>
    implements $ShortProgramStateCopyWith<$Res> {
  _$ShortProgramStateCopyWithImpl(this._self, this._then);

  final ShortProgramState _self;
  final $Res Function(ShortProgramState) _then;

/// Create a copy of ShortProgramState
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? program = freezed,Object? completedLessonIds = null,Object? hasFullAccess = null,Object? startedLearningView = null,Object? isNotFound = null,Object? activeTabIndex = null,Object? loadStatus = null,Object? lessonStatus = null,}) {
  return _then(ShortProgramState(
program: freezed == program ? _self.program : program // ignore: cast_nullable_to_non_nullable
as ShortProgramItem?,completedLessonIds: null == completedLessonIds ? _self.completedLessonIds : completedLessonIds // ignore: cast_nullable_to_non_nullable
as List<String>,hasFullAccess: null == hasFullAccess ? _self.hasFullAccess : hasFullAccess // ignore: cast_nullable_to_non_nullable
as bool,startedLearningView: null == startedLearningView ? _self.startedLearningView : startedLearningView // ignore: cast_nullable_to_non_nullable
as bool,isNotFound: null == isNotFound ? _self.isNotFound : isNotFound // ignore: cast_nullable_to_non_nullable
as bool,activeTabIndex: null == activeTabIndex ? _self.activeTabIndex : activeTabIndex // ignore: cast_nullable_to_non_nullable
as int,loadStatus: null == loadStatus ? _self.loadStatus : loadStatus // ignore: cast_nullable_to_non_nullable
as ApiResultStatus<dynamic>,lessonStatus: null == lessonStatus ? _self.lessonStatus : lessonStatus // ignore: cast_nullable_to_non_nullable
as ApiResultStatus<dynamic>,
  ));
}
/// Create a copy of ShortProgramState
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$ApiResultStatusCopyWith<dynamic, $Res> get loadStatus {
  
  return $ApiResultStatusCopyWith<dynamic, $Res>(_self.loadStatus, (value) {
    return _then(_self.copyWith(loadStatus: value));
  });
}/// Create a copy of ShortProgramState
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$ApiResultStatusCopyWith<dynamic, $Res> get lessonStatus {
  
  return $ApiResultStatusCopyWith<dynamic, $Res>(_self.lessonStatus, (value) {
    return _then(_self.copyWith(lessonStatus: value));
  });
}
}


/// Adds pattern-matching-related methods to [ShortProgramState].
extension ShortProgramStatePatterns on ShortProgramState {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _ShortProgramState value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _ShortProgramState() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _ShortProgramState value)  $default,){
final _that = this;
switch (_that) {
case _ShortProgramState():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _ShortProgramState value)?  $default,){
final _that = this;
switch (_that) {
case _ShortProgramState() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( ShortProgramItem? program,  List<String> completedLessonIds,  bool hasFullAccess,  bool startedLearningView,  bool isNotFound,  int activeTabIndex,  ApiResultStatus<dynamic> loadStatus,  ApiResultStatus<dynamic> lessonStatus)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _ShortProgramState() when $default != null:
return $default(_that.program,_that.completedLessonIds,_that.hasFullAccess,_that.startedLearningView,_that.isNotFound,_that.activeTabIndex,_that.loadStatus,_that.lessonStatus);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( ShortProgramItem? program,  List<String> completedLessonIds,  bool hasFullAccess,  bool startedLearningView,  bool isNotFound,  int activeTabIndex,  ApiResultStatus<dynamic> loadStatus,  ApiResultStatus<dynamic> lessonStatus)  $default,) {final _that = this;
switch (_that) {
case _ShortProgramState():
return $default(_that.program,_that.completedLessonIds,_that.hasFullAccess,_that.startedLearningView,_that.isNotFound,_that.activeTabIndex,_that.loadStatus,_that.lessonStatus);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( ShortProgramItem? program,  List<String> completedLessonIds,  bool hasFullAccess,  bool startedLearningView,  bool isNotFound,  int activeTabIndex,  ApiResultStatus<dynamic> loadStatus,  ApiResultStatus<dynamic> lessonStatus)?  $default,) {final _that = this;
switch (_that) {
case _ShortProgramState() when $default != null:
return $default(_that.program,_that.completedLessonIds,_that.hasFullAccess,_that.startedLearningView,_that.isNotFound,_that.activeTabIndex,_that.loadStatus,_that.lessonStatus);case _:
  return null;

}
}

}

/// @nodoc


class _ShortProgramState implements ShortProgramState {
  const _ShortProgramState({this.program,  List<String> completedLessonIds = const <String>[], this.hasFullAccess = false, this.startedLearningView = false, this.isNotFound = false, this.activeTabIndex = 0, this.loadStatus = const ApiResultStatus.initial(), this.lessonStatus = const ApiResultStatus.initial()}): _completedLessonIds = completedLessonIds;
  

@override final  ShortProgramItem? program;
 final  List<String> _completedLessonIds;
@override@JsonKey() List<String> get completedLessonIds {
  if (_completedLessonIds is EqualUnmodifiableListView) return _completedLessonIds;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_completedLessonIds);
}

@override@JsonKey() final  bool hasFullAccess;
@override@JsonKey() final  bool startedLearningView;
@override@JsonKey() final  bool isNotFound;
@override@JsonKey() final  int activeTabIndex;
@override@JsonKey() final  ApiResultStatus<dynamic> loadStatus;
@override@JsonKey() final  ApiResultStatus<dynamic> lessonStatus;

/// Create a copy of ShortProgramState
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$ShortProgramStateCopyWith<_ShortProgramState> get copyWith => __$ShortProgramStateCopyWithImpl<_ShortProgramState>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _ShortProgramState&&(identical(other.program, program) || other.program == program)&&const DeepCollectionEquality().equals(other.completedLessonIds, _completedLessonIds)&&(identical(other.hasFullAccess, hasFullAccess) || other.hasFullAccess == hasFullAccess)&&(identical(other.startedLearningView, startedLearningView) || other.startedLearningView == startedLearningView)&&(identical(other.isNotFound, isNotFound) || other.isNotFound == isNotFound)&&(identical(other.activeTabIndex, activeTabIndex) || other.activeTabIndex == activeTabIndex)&&(identical(other.loadStatus, loadStatus) || other.loadStatus == loadStatus)&&(identical(other.lessonStatus, lessonStatus) || other.lessonStatus == lessonStatus));
}


@override
int get hashCode {
    return Object.hash(runtimeType,program,const DeepCollectionEquality().hash(_completedLessonIds),hasFullAccess,startedLearningView,isNotFound,activeTabIndex,loadStatus,lessonStatus);
}

@override
String toString() {
    return 'ShortProgramState(program: $program, completedLessonIds: $completedLessonIds, hasFullAccess: $hasFullAccess, startedLearningView: $startedLearningView, isNotFound: $isNotFound, activeTabIndex: $activeTabIndex, loadStatus: $loadStatus, lessonStatus: $lessonStatus)';
}


}

/// @nodoc
abstract mixin class _$ShortProgramStateCopyWith<$Res> implements $ShortProgramStateCopyWith<$Res> {
  factory _$ShortProgramStateCopyWith(_ShortProgramState value, $Res Function(_ShortProgramState) _then) = __$ShortProgramStateCopyWithImpl;
@override @useResult
$Res call({
 ShortProgramItem? program, List<String> completedLessonIds, bool hasFullAccess, bool startedLearningView, bool isNotFound, int activeTabIndex, ApiResultStatus<dynamic> loadStatus, ApiResultStatus<dynamic> lessonStatus
});


@override $ApiResultStatusCopyWith<dynamic, $Res> get loadStatus;@override $ApiResultStatusCopyWith<dynamic, $Res> get lessonStatus;

}
/// @nodoc
class __$ShortProgramStateCopyWithImpl<$Res>
    implements _$ShortProgramStateCopyWith<$Res> {
  __$ShortProgramStateCopyWithImpl(this._self, this._then);

  final _ShortProgramState _self;
  final $Res Function(_ShortProgramState) _then;

/// Create a copy of ShortProgramState
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? program = freezed,Object? completedLessonIds = null,Object? hasFullAccess = null,Object? startedLearningView = null,Object? isNotFound = null,Object? activeTabIndex = null,Object? loadStatus = null,Object? lessonStatus = null,}) {
  return _then(_ShortProgramState(
program: freezed == program ? _self.program : program // ignore: cast_nullable_to_non_nullable
as ShortProgramItem?,completedLessonIds: null == completedLessonIds ? _self._completedLessonIds : completedLessonIds // ignore: cast_nullable_to_non_nullable
as List<String>,hasFullAccess: null == hasFullAccess ? _self.hasFullAccess : hasFullAccess // ignore: cast_nullable_to_non_nullable
as bool,startedLearningView: null == startedLearningView ? _self.startedLearningView : startedLearningView // ignore: cast_nullable_to_non_nullable
as bool,isNotFound: null == isNotFound ? _self.isNotFound : isNotFound // ignore: cast_nullable_to_non_nullable
as bool,activeTabIndex: null == activeTabIndex ? _self.activeTabIndex : activeTabIndex // ignore: cast_nullable_to_non_nullable
as int,loadStatus: null == loadStatus ? _self.loadStatus : loadStatus // ignore: cast_nullable_to_non_nullable
as ApiResultStatus<dynamic>,lessonStatus: null == lessonStatus ? _self.lessonStatus : lessonStatus // ignore: cast_nullable_to_non_nullable
as ApiResultStatus<dynamic>,
  ));
}

/// Create a copy of ShortProgramState
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$ApiResultStatusCopyWith<dynamic, $Res> get loadStatus {
  
  return $ApiResultStatusCopyWith<dynamic, $Res>(_self.loadStatus, (value) {
    return _then(_self.copyWith(loadStatus: value));
  });
}/// Create a copy of ShortProgramState
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$ApiResultStatusCopyWith<dynamic, $Res> get lessonStatus {
  
  return $ApiResultStatusCopyWith<dynamic, $Res>(_self.lessonStatus, (value) {
    return _then(_self.copyWith(lessonStatus: value));
  });
}
}

// dart format on
