// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'rest_together_state.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$RestTogetherState {

 MembershipStateData get membership; MembershipConfig get config; int get expandedWeek; bool get showEnrolledView; int get enrolledTabIndex; ApiResultStatus<dynamic> get loadStatus; ApiResultStatus<dynamic> get actionStatus;
/// Create a copy of RestTogetherState
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$RestTogetherStateCopyWith<RestTogetherState> get copyWith => _$RestTogetherStateCopyWithImpl<RestTogetherState>(this as RestTogetherState, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as RestTogetherState;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is RestTogetherState&&(identical(other.membership, _this.membership) || other.membership == _this.membership)&&(identical(other.config, _this.config) || other.config == _this.config)&&(identical(other.expandedWeek, _this.expandedWeek) || other.expandedWeek == _this.expandedWeek)&&(identical(other.showEnrolledView, _this.showEnrolledView) || other.showEnrolledView == _this.showEnrolledView)&&(identical(other.enrolledTabIndex, _this.enrolledTabIndex) || other.enrolledTabIndex == _this.enrolledTabIndex)&&(identical(other.loadStatus, _this.loadStatus) || other.loadStatus == _this.loadStatus)&&(identical(other.actionStatus, _this.actionStatus) || other.actionStatus == _this.actionStatus));
}


@override
int get hashCode {
  final _this = this as RestTogetherState;
  return Object.hash(runtimeType,_this.membership,_this.config,_this.expandedWeek,_this.showEnrolledView,_this.enrolledTabIndex,_this.loadStatus,_this.actionStatus);
}

@override
String toString() {
  final _this = this as RestTogetherState;
  return 'RestTogetherState(membership: ${_this.membership}, config: ${_this.config}, expandedWeek: ${_this.expandedWeek}, showEnrolledView: ${_this.showEnrolledView}, enrolledTabIndex: ${_this.enrolledTabIndex}, loadStatus: ${_this.loadStatus}, actionStatus: ${_this.actionStatus})';
}


}

/// @nodoc
abstract mixin class $RestTogetherStateCopyWith<$Res>  {
  factory $RestTogetherStateCopyWith(RestTogetherState value, $Res Function(RestTogetherState) _then) = _$RestTogetherStateCopyWithImpl;
@useResult
$Res call({
 MembershipStateData membership, MembershipConfig config, int expandedWeek, bool showEnrolledView, int enrolledTabIndex, ApiResultStatus<dynamic> loadStatus, ApiResultStatus<dynamic> actionStatus
});


$ApiResultStatusCopyWith<dynamic, $Res> get loadStatus;$ApiResultStatusCopyWith<dynamic, $Res> get actionStatus;

}
/// @nodoc
class _$RestTogetherStateCopyWithImpl<$Res>
    implements $RestTogetherStateCopyWith<$Res> {
  _$RestTogetherStateCopyWithImpl(this._self, this._then);

  final RestTogetherState _self;
  final $Res Function(RestTogetherState) _then;

/// Create a copy of RestTogetherState
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? membership = null,Object? config = null,Object? expandedWeek = null,Object? showEnrolledView = null,Object? enrolledTabIndex = null,Object? loadStatus = null,Object? actionStatus = null,}) {
  return _then(RestTogetherState(
membership: null == membership ? _self.membership : membership // ignore: cast_nullable_to_non_nullable
as MembershipStateData,config: null == config ? _self.config : config // ignore: cast_nullable_to_non_nullable
as MembershipConfig,expandedWeek: null == expandedWeek ? _self.expandedWeek : expandedWeek // ignore: cast_nullable_to_non_nullable
as int,showEnrolledView: null == showEnrolledView ? _self.showEnrolledView : showEnrolledView // ignore: cast_nullable_to_non_nullable
as bool,enrolledTabIndex: null == enrolledTabIndex ? _self.enrolledTabIndex : enrolledTabIndex // ignore: cast_nullable_to_non_nullable
as int,loadStatus: null == loadStatus ? _self.loadStatus : loadStatus // ignore: cast_nullable_to_non_nullable
as ApiResultStatus<dynamic>,actionStatus: null == actionStatus ? _self.actionStatus : actionStatus // ignore: cast_nullable_to_non_nullable
as ApiResultStatus<dynamic>,
  ));
}
/// Create a copy of RestTogetherState
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$ApiResultStatusCopyWith<dynamic, $Res> get loadStatus {
  
  return $ApiResultStatusCopyWith<dynamic, $Res>(_self.loadStatus, (value) {
    return _then(_self.copyWith(loadStatus: value));
  });
}/// Create a copy of RestTogetherState
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$ApiResultStatusCopyWith<dynamic, $Res> get actionStatus {
  
  return $ApiResultStatusCopyWith<dynamic, $Res>(_self.actionStatus, (value) {
    return _then(_self.copyWith(actionStatus: value));
  });
}
}


/// Adds pattern-matching-related methods to [RestTogetherState].
extension RestTogetherStatePatterns on RestTogetherState {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _RestTogetherState value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _RestTogetherState() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _RestTogetherState value)  $default,){
final _that = this;
switch (_that) {
case _RestTogetherState():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _RestTogetherState value)?  $default,){
final _that = this;
switch (_that) {
case _RestTogetherState() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( MembershipStateData membership,  MembershipConfig config,  int expandedWeek,  bool showEnrolledView,  int enrolledTabIndex,  ApiResultStatus<dynamic> loadStatus,  ApiResultStatus<dynamic> actionStatus)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _RestTogetherState() when $default != null:
return $default(_that.membership,_that.config,_that.expandedWeek,_that.showEnrolledView,_that.enrolledTabIndex,_that.loadStatus,_that.actionStatus);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( MembershipStateData membership,  MembershipConfig config,  int expandedWeek,  bool showEnrolledView,  int enrolledTabIndex,  ApiResultStatus<dynamic> loadStatus,  ApiResultStatus<dynamic> actionStatus)  $default,) {final _that = this;
switch (_that) {
case _RestTogetherState():
return $default(_that.membership,_that.config,_that.expandedWeek,_that.showEnrolledView,_that.enrolledTabIndex,_that.loadStatus,_that.actionStatus);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( MembershipStateData membership,  MembershipConfig config,  int expandedWeek,  bool showEnrolledView,  int enrolledTabIndex,  ApiResultStatus<dynamic> loadStatus,  ApiResultStatus<dynamic> actionStatus)?  $default,) {final _that = this;
switch (_that) {
case _RestTogetherState() when $default != null:
return $default(_that.membership,_that.config,_that.expandedWeek,_that.showEnrolledView,_that.enrolledTabIndex,_that.loadStatus,_that.actionStatus);case _:
  return null;

}
}

}

/// @nodoc


class _RestTogetherState implements RestTogetherState {
  const _RestTogetherState({this.membership = const MembershipStateData(), this.config = ProgramsAndExpertContent.defaultConfig, this.expandedWeek = 1, this.showEnrolledView = false, this.enrolledTabIndex = 0, this.loadStatus = const ApiResultStatus.initial(), this.actionStatus = const ApiResultStatus.initial()});
  

@override@JsonKey() final  MembershipStateData membership;
@override@JsonKey() final  MembershipConfig config;
@override@JsonKey() final  int expandedWeek;
@override@JsonKey() final  bool showEnrolledView;
@override@JsonKey() final  int enrolledTabIndex;
@override@JsonKey() final  ApiResultStatus<dynamic> loadStatus;
@override@JsonKey() final  ApiResultStatus<dynamic> actionStatus;

/// Create a copy of RestTogetherState
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$RestTogetherStateCopyWith<_RestTogetherState> get copyWith => __$RestTogetherStateCopyWithImpl<_RestTogetherState>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _RestTogetherState&&(identical(other.membership, membership) || other.membership == membership)&&(identical(other.config, config) || other.config == config)&&(identical(other.expandedWeek, expandedWeek) || other.expandedWeek == expandedWeek)&&(identical(other.showEnrolledView, showEnrolledView) || other.showEnrolledView == showEnrolledView)&&(identical(other.enrolledTabIndex, enrolledTabIndex) || other.enrolledTabIndex == enrolledTabIndex)&&(identical(other.loadStatus, loadStatus) || other.loadStatus == loadStatus)&&(identical(other.actionStatus, actionStatus) || other.actionStatus == actionStatus));
}


@override
int get hashCode {
    return Object.hash(runtimeType,membership,config,expandedWeek,showEnrolledView,enrolledTabIndex,loadStatus,actionStatus);
}

@override
String toString() {
    return 'RestTogetherState(membership: $membership, config: $config, expandedWeek: $expandedWeek, showEnrolledView: $showEnrolledView, enrolledTabIndex: $enrolledTabIndex, loadStatus: $loadStatus, actionStatus: $actionStatus)';
}


}

/// @nodoc
abstract mixin class _$RestTogetherStateCopyWith<$Res> implements $RestTogetherStateCopyWith<$Res> {
  factory _$RestTogetherStateCopyWith(_RestTogetherState value, $Res Function(_RestTogetherState) _then) = __$RestTogetherStateCopyWithImpl;
@override @useResult
$Res call({
 MembershipStateData membership, MembershipConfig config, int expandedWeek, bool showEnrolledView, int enrolledTabIndex, ApiResultStatus<dynamic> loadStatus, ApiResultStatus<dynamic> actionStatus
});


@override $ApiResultStatusCopyWith<dynamic, $Res> get loadStatus;@override $ApiResultStatusCopyWith<dynamic, $Res> get actionStatus;

}
/// @nodoc
class __$RestTogetherStateCopyWithImpl<$Res>
    implements _$RestTogetherStateCopyWith<$Res> {
  __$RestTogetherStateCopyWithImpl(this._self, this._then);

  final _RestTogetherState _self;
  final $Res Function(_RestTogetherState) _then;

/// Create a copy of RestTogetherState
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? membership = null,Object? config = null,Object? expandedWeek = null,Object? showEnrolledView = null,Object? enrolledTabIndex = null,Object? loadStatus = null,Object? actionStatus = null,}) {
  return _then(_RestTogetherState(
membership: null == membership ? _self.membership : membership // ignore: cast_nullable_to_non_nullable
as MembershipStateData,config: null == config ? _self.config : config // ignore: cast_nullable_to_non_nullable
as MembershipConfig,expandedWeek: null == expandedWeek ? _self.expandedWeek : expandedWeek // ignore: cast_nullable_to_non_nullable
as int,showEnrolledView: null == showEnrolledView ? _self.showEnrolledView : showEnrolledView // ignore: cast_nullable_to_non_nullable
as bool,enrolledTabIndex: null == enrolledTabIndex ? _self.enrolledTabIndex : enrolledTabIndex // ignore: cast_nullable_to_non_nullable
as int,loadStatus: null == loadStatus ? _self.loadStatus : loadStatus // ignore: cast_nullable_to_non_nullable
as ApiResultStatus<dynamic>,actionStatus: null == actionStatus ? _self.actionStatus : actionStatus // ignore: cast_nullable_to_non_nullable
as ApiResultStatus<dynamic>,
  ));
}

/// Create a copy of RestTogetherState
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$ApiResultStatusCopyWith<dynamic, $Res> get loadStatus {
  
  return $ApiResultStatusCopyWith<dynamic, $Res>(_self.loadStatus, (value) {
    return _then(_self.copyWith(loadStatus: value));
  });
}/// Create a copy of RestTogetherState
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
