// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'notifications_state.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$NotificationsState {

 bool get pushNotificationsEnabled; bool get sleepEnabled; bool get checkInEnabled; bool get mentorshipEnabled; bool get weeklyReviewEnabled; bool get carePartnerEnabled; String get sleepReminderTime; String get checkInReminderTime; bool get sleepReminderTimeCustomized; String get quietHoursStart; String get quietHoursEnd; int get maxDailyCap; bool get isPermissionDenied; bool get isExactAlarmDenied; ApiResultStatus<dynamic> get saveStatus;
/// Create a copy of NotificationsState
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$NotificationsStateCopyWith<NotificationsState> get copyWith => _$NotificationsStateCopyWithImpl<NotificationsState>(this as NotificationsState, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as NotificationsState;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is NotificationsState&&(identical(other.pushNotificationsEnabled, _this.pushNotificationsEnabled) || other.pushNotificationsEnabled == _this.pushNotificationsEnabled)&&(identical(other.sleepEnabled, _this.sleepEnabled) || other.sleepEnabled == _this.sleepEnabled)&&(identical(other.checkInEnabled, _this.checkInEnabled) || other.checkInEnabled == _this.checkInEnabled)&&(identical(other.mentorshipEnabled, _this.mentorshipEnabled) || other.mentorshipEnabled == _this.mentorshipEnabled)&&(identical(other.weeklyReviewEnabled, _this.weeklyReviewEnabled) || other.weeklyReviewEnabled == _this.weeklyReviewEnabled)&&(identical(other.carePartnerEnabled, _this.carePartnerEnabled) || other.carePartnerEnabled == _this.carePartnerEnabled)&&(identical(other.sleepReminderTime, _this.sleepReminderTime) || other.sleepReminderTime == _this.sleepReminderTime)&&(identical(other.checkInReminderTime, _this.checkInReminderTime) || other.checkInReminderTime == _this.checkInReminderTime)&&(identical(other.sleepReminderTimeCustomized, _this.sleepReminderTimeCustomized) || other.sleepReminderTimeCustomized == _this.sleepReminderTimeCustomized)&&(identical(other.quietHoursStart, _this.quietHoursStart) || other.quietHoursStart == _this.quietHoursStart)&&(identical(other.quietHoursEnd, _this.quietHoursEnd) || other.quietHoursEnd == _this.quietHoursEnd)&&(identical(other.maxDailyCap, _this.maxDailyCap) || other.maxDailyCap == _this.maxDailyCap)&&(identical(other.isPermissionDenied, _this.isPermissionDenied) || other.isPermissionDenied == _this.isPermissionDenied)&&(identical(other.isExactAlarmDenied, _this.isExactAlarmDenied) || other.isExactAlarmDenied == _this.isExactAlarmDenied)&&(identical(other.saveStatus, _this.saveStatus) || other.saveStatus == _this.saveStatus));
}


@override
int get hashCode {
  final _this = this as NotificationsState;
  return Object.hash(runtimeType,_this.pushNotificationsEnabled,_this.sleepEnabled,_this.checkInEnabled,_this.mentorshipEnabled,_this.weeklyReviewEnabled,_this.carePartnerEnabled,_this.sleepReminderTime,_this.checkInReminderTime,_this.sleepReminderTimeCustomized,_this.quietHoursStart,_this.quietHoursEnd,_this.maxDailyCap,_this.isPermissionDenied,_this.isExactAlarmDenied,_this.saveStatus);
}

@override
String toString() {
  final _this = this as NotificationsState;
  return 'NotificationsState(pushNotificationsEnabled: ${_this.pushNotificationsEnabled}, sleepEnabled: ${_this.sleepEnabled}, checkInEnabled: ${_this.checkInEnabled}, mentorshipEnabled: ${_this.mentorshipEnabled}, weeklyReviewEnabled: ${_this.weeklyReviewEnabled}, carePartnerEnabled: ${_this.carePartnerEnabled}, sleepReminderTime: ${_this.sleepReminderTime}, checkInReminderTime: ${_this.checkInReminderTime}, sleepReminderTimeCustomized: ${_this.sleepReminderTimeCustomized}, quietHoursStart: ${_this.quietHoursStart}, quietHoursEnd: ${_this.quietHoursEnd}, maxDailyCap: ${_this.maxDailyCap}, isPermissionDenied: ${_this.isPermissionDenied}, isExactAlarmDenied: ${_this.isExactAlarmDenied}, saveStatus: ${_this.saveStatus})';
}


}

/// @nodoc
abstract mixin class $NotificationsStateCopyWith<$Res>  {
  factory $NotificationsStateCopyWith(NotificationsState value, $Res Function(NotificationsState) _then) = _$NotificationsStateCopyWithImpl;
@useResult
$Res call({
 bool pushNotificationsEnabled, bool sleepEnabled, bool checkInEnabled, bool mentorshipEnabled, bool weeklyReviewEnabled, bool carePartnerEnabled, String sleepReminderTime, String checkInReminderTime, bool sleepReminderTimeCustomized, String quietHoursStart, String quietHoursEnd, int maxDailyCap, bool isPermissionDenied, bool isExactAlarmDenied, ApiResultStatus<dynamic> saveStatus
});


$ApiResultStatusCopyWith<dynamic, $Res> get saveStatus;

}
/// @nodoc
class _$NotificationsStateCopyWithImpl<$Res>
    implements $NotificationsStateCopyWith<$Res> {
  _$NotificationsStateCopyWithImpl(this._self, this._then);

  final NotificationsState _self;
  final $Res Function(NotificationsState) _then;

/// Create a copy of NotificationsState
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? pushNotificationsEnabled = null,Object? sleepEnabled = null,Object? checkInEnabled = null,Object? mentorshipEnabled = null,Object? weeklyReviewEnabled = null,Object? carePartnerEnabled = null,Object? sleepReminderTime = null,Object? checkInReminderTime = null,Object? sleepReminderTimeCustomized = null,Object? quietHoursStart = null,Object? quietHoursEnd = null,Object? maxDailyCap = null,Object? isPermissionDenied = null,Object? isExactAlarmDenied = null,Object? saveStatus = null,}) {
  return _then(NotificationsState(
pushNotificationsEnabled: null == pushNotificationsEnabled ? _self.pushNotificationsEnabled : pushNotificationsEnabled // ignore: cast_nullable_to_non_nullable
as bool,sleepEnabled: null == sleepEnabled ? _self.sleepEnabled : sleepEnabled // ignore: cast_nullable_to_non_nullable
as bool,checkInEnabled: null == checkInEnabled ? _self.checkInEnabled : checkInEnabled // ignore: cast_nullable_to_non_nullable
as bool,mentorshipEnabled: null == mentorshipEnabled ? _self.mentorshipEnabled : mentorshipEnabled // ignore: cast_nullable_to_non_nullable
as bool,weeklyReviewEnabled: null == weeklyReviewEnabled ? _self.weeklyReviewEnabled : weeklyReviewEnabled // ignore: cast_nullable_to_non_nullable
as bool,carePartnerEnabled: null == carePartnerEnabled ? _self.carePartnerEnabled : carePartnerEnabled // ignore: cast_nullable_to_non_nullable
as bool,sleepReminderTime: null == sleepReminderTime ? _self.sleepReminderTime : sleepReminderTime // ignore: cast_nullable_to_non_nullable
as String,checkInReminderTime: null == checkInReminderTime ? _self.checkInReminderTime : checkInReminderTime // ignore: cast_nullable_to_non_nullable
as String,sleepReminderTimeCustomized: null == sleepReminderTimeCustomized ? _self.sleepReminderTimeCustomized : sleepReminderTimeCustomized // ignore: cast_nullable_to_non_nullable
as bool,quietHoursStart: null == quietHoursStart ? _self.quietHoursStart : quietHoursStart // ignore: cast_nullable_to_non_nullable
as String,quietHoursEnd: null == quietHoursEnd ? _self.quietHoursEnd : quietHoursEnd // ignore: cast_nullable_to_non_nullable
as String,maxDailyCap: null == maxDailyCap ? _self.maxDailyCap : maxDailyCap // ignore: cast_nullable_to_non_nullable
as int,isPermissionDenied: null == isPermissionDenied ? _self.isPermissionDenied : isPermissionDenied // ignore: cast_nullable_to_non_nullable
as bool,isExactAlarmDenied: null == isExactAlarmDenied ? _self.isExactAlarmDenied : isExactAlarmDenied // ignore: cast_nullable_to_non_nullable
as bool,saveStatus: null == saveStatus ? _self.saveStatus : saveStatus // ignore: cast_nullable_to_non_nullable
as ApiResultStatus<dynamic>,
  ));
}
/// Create a copy of NotificationsState
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$ApiResultStatusCopyWith<dynamic, $Res> get saveStatus {
  
  return $ApiResultStatusCopyWith<dynamic, $Res>(_self.saveStatus, (value) {
    return _then(_self.copyWith(saveStatus: value));
  });
}
}


/// Adds pattern-matching-related methods to [NotificationsState].
extension NotificationsStatePatterns on NotificationsState {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _NotificationsState value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _NotificationsState() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _NotificationsState value)  $default,){
final _that = this;
switch (_that) {
case _NotificationsState():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _NotificationsState value)?  $default,){
final _that = this;
switch (_that) {
case _NotificationsState() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( bool pushNotificationsEnabled,  bool sleepEnabled,  bool checkInEnabled,  bool mentorshipEnabled,  bool weeklyReviewEnabled,  bool carePartnerEnabled,  String sleepReminderTime,  String checkInReminderTime,  bool sleepReminderTimeCustomized,  String quietHoursStart,  String quietHoursEnd,  int maxDailyCap,  bool isPermissionDenied,  bool isExactAlarmDenied,  ApiResultStatus<dynamic> saveStatus)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _NotificationsState() when $default != null:
return $default(_that.pushNotificationsEnabled,_that.sleepEnabled,_that.checkInEnabled,_that.mentorshipEnabled,_that.weeklyReviewEnabled,_that.carePartnerEnabled,_that.sleepReminderTime,_that.checkInReminderTime,_that.sleepReminderTimeCustomized,_that.quietHoursStart,_that.quietHoursEnd,_that.maxDailyCap,_that.isPermissionDenied,_that.isExactAlarmDenied,_that.saveStatus);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( bool pushNotificationsEnabled,  bool sleepEnabled,  bool checkInEnabled,  bool mentorshipEnabled,  bool weeklyReviewEnabled,  bool carePartnerEnabled,  String sleepReminderTime,  String checkInReminderTime,  bool sleepReminderTimeCustomized,  String quietHoursStart,  String quietHoursEnd,  int maxDailyCap,  bool isPermissionDenied,  bool isExactAlarmDenied,  ApiResultStatus<dynamic> saveStatus)  $default,) {final _that = this;
switch (_that) {
case _NotificationsState():
return $default(_that.pushNotificationsEnabled,_that.sleepEnabled,_that.checkInEnabled,_that.mentorshipEnabled,_that.weeklyReviewEnabled,_that.carePartnerEnabled,_that.sleepReminderTime,_that.checkInReminderTime,_that.sleepReminderTimeCustomized,_that.quietHoursStart,_that.quietHoursEnd,_that.maxDailyCap,_that.isPermissionDenied,_that.isExactAlarmDenied,_that.saveStatus);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( bool pushNotificationsEnabled,  bool sleepEnabled,  bool checkInEnabled,  bool mentorshipEnabled,  bool weeklyReviewEnabled,  bool carePartnerEnabled,  String sleepReminderTime,  String checkInReminderTime,  bool sleepReminderTimeCustomized,  String quietHoursStart,  String quietHoursEnd,  int maxDailyCap,  bool isPermissionDenied,  bool isExactAlarmDenied,  ApiResultStatus<dynamic> saveStatus)?  $default,) {final _that = this;
switch (_that) {
case _NotificationsState() when $default != null:
return $default(_that.pushNotificationsEnabled,_that.sleepEnabled,_that.checkInEnabled,_that.mentorshipEnabled,_that.weeklyReviewEnabled,_that.carePartnerEnabled,_that.sleepReminderTime,_that.checkInReminderTime,_that.sleepReminderTimeCustomized,_that.quietHoursStart,_that.quietHoursEnd,_that.maxDailyCap,_that.isPermissionDenied,_that.isExactAlarmDenied,_that.saveStatus);case _:
  return null;

}
}

}

/// @nodoc


class _NotificationsState implements NotificationsState {
  const _NotificationsState({this.pushNotificationsEnabled = true, this.sleepEnabled = true, this.checkInEnabled = true, this.mentorshipEnabled = false, this.weeklyReviewEnabled = true, this.carePartnerEnabled = true, this.sleepReminderTime = '7:15 PM', this.checkInReminderTime = '8:30 PM', this.sleepReminderTimeCustomized = false, this.quietHoursStart = '21:00', this.quietHoursEnd = '07:00', this.maxDailyCap = 3, this.isPermissionDenied = false, this.isExactAlarmDenied = false, this.saveStatus = const ApiResultStatus.initial()});
  

@override@JsonKey() final  bool pushNotificationsEnabled;
@override@JsonKey() final  bool sleepEnabled;
@override@JsonKey() final  bool checkInEnabled;
@override@JsonKey() final  bool mentorshipEnabled;
@override@JsonKey() final  bool weeklyReviewEnabled;
@override@JsonKey() final  bool carePartnerEnabled;
@override@JsonKey() final  String sleepReminderTime;
@override@JsonKey() final  String checkInReminderTime;
@override@JsonKey() final  bool sleepReminderTimeCustomized;
@override@JsonKey() final  String quietHoursStart;
@override@JsonKey() final  String quietHoursEnd;
@override@JsonKey() final  int maxDailyCap;
@override@JsonKey() final  bool isPermissionDenied;
@override@JsonKey() final  bool isExactAlarmDenied;
@override@JsonKey() final  ApiResultStatus<dynamic> saveStatus;

/// Create a copy of NotificationsState
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$NotificationsStateCopyWith<_NotificationsState> get copyWith => __$NotificationsStateCopyWithImpl<_NotificationsState>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _NotificationsState&&(identical(other.pushNotificationsEnabled, pushNotificationsEnabled) || other.pushNotificationsEnabled == pushNotificationsEnabled)&&(identical(other.sleepEnabled, sleepEnabled) || other.sleepEnabled == sleepEnabled)&&(identical(other.checkInEnabled, checkInEnabled) || other.checkInEnabled == checkInEnabled)&&(identical(other.mentorshipEnabled, mentorshipEnabled) || other.mentorshipEnabled == mentorshipEnabled)&&(identical(other.weeklyReviewEnabled, weeklyReviewEnabled) || other.weeklyReviewEnabled == weeklyReviewEnabled)&&(identical(other.carePartnerEnabled, carePartnerEnabled) || other.carePartnerEnabled == carePartnerEnabled)&&(identical(other.sleepReminderTime, sleepReminderTime) || other.sleepReminderTime == sleepReminderTime)&&(identical(other.checkInReminderTime, checkInReminderTime) || other.checkInReminderTime == checkInReminderTime)&&(identical(other.sleepReminderTimeCustomized, sleepReminderTimeCustomized) || other.sleepReminderTimeCustomized == sleepReminderTimeCustomized)&&(identical(other.quietHoursStart, quietHoursStart) || other.quietHoursStart == quietHoursStart)&&(identical(other.quietHoursEnd, quietHoursEnd) || other.quietHoursEnd == quietHoursEnd)&&(identical(other.maxDailyCap, maxDailyCap) || other.maxDailyCap == maxDailyCap)&&(identical(other.isPermissionDenied, isPermissionDenied) || other.isPermissionDenied == isPermissionDenied)&&(identical(other.isExactAlarmDenied, isExactAlarmDenied) || other.isExactAlarmDenied == isExactAlarmDenied)&&(identical(other.saveStatus, saveStatus) || other.saveStatus == saveStatus));
}


@override
int get hashCode {
    return Object.hash(runtimeType,pushNotificationsEnabled,sleepEnabled,checkInEnabled,mentorshipEnabled,weeklyReviewEnabled,carePartnerEnabled,sleepReminderTime,checkInReminderTime,sleepReminderTimeCustomized,quietHoursStart,quietHoursEnd,maxDailyCap,isPermissionDenied,isExactAlarmDenied,saveStatus);
}

@override
String toString() {
    return 'NotificationsState(pushNotificationsEnabled: $pushNotificationsEnabled, sleepEnabled: $sleepEnabled, checkInEnabled: $checkInEnabled, mentorshipEnabled: $mentorshipEnabled, weeklyReviewEnabled: $weeklyReviewEnabled, carePartnerEnabled: $carePartnerEnabled, sleepReminderTime: $sleepReminderTime, checkInReminderTime: $checkInReminderTime, sleepReminderTimeCustomized: $sleepReminderTimeCustomized, quietHoursStart: $quietHoursStart, quietHoursEnd: $quietHoursEnd, maxDailyCap: $maxDailyCap, isPermissionDenied: $isPermissionDenied, isExactAlarmDenied: $isExactAlarmDenied, saveStatus: $saveStatus)';
}


}

/// @nodoc
abstract mixin class _$NotificationsStateCopyWith<$Res> implements $NotificationsStateCopyWith<$Res> {
  factory _$NotificationsStateCopyWith(_NotificationsState value, $Res Function(_NotificationsState) _then) = __$NotificationsStateCopyWithImpl;
@override @useResult
$Res call({
 bool pushNotificationsEnabled, bool sleepEnabled, bool checkInEnabled, bool mentorshipEnabled, bool weeklyReviewEnabled, bool carePartnerEnabled, String sleepReminderTime, String checkInReminderTime, bool sleepReminderTimeCustomized, String quietHoursStart, String quietHoursEnd, int maxDailyCap, bool isPermissionDenied, bool isExactAlarmDenied, ApiResultStatus<dynamic> saveStatus
});


@override $ApiResultStatusCopyWith<dynamic, $Res> get saveStatus;

}
/// @nodoc
class __$NotificationsStateCopyWithImpl<$Res>
    implements _$NotificationsStateCopyWith<$Res> {
  __$NotificationsStateCopyWithImpl(this._self, this._then);

  final _NotificationsState _self;
  final $Res Function(_NotificationsState) _then;

/// Create a copy of NotificationsState
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? pushNotificationsEnabled = null,Object? sleepEnabled = null,Object? checkInEnabled = null,Object? mentorshipEnabled = null,Object? weeklyReviewEnabled = null,Object? carePartnerEnabled = null,Object? sleepReminderTime = null,Object? checkInReminderTime = null,Object? sleepReminderTimeCustomized = null,Object? quietHoursStart = null,Object? quietHoursEnd = null,Object? maxDailyCap = null,Object? isPermissionDenied = null,Object? isExactAlarmDenied = null,Object? saveStatus = null,}) {
  return _then(_NotificationsState(
pushNotificationsEnabled: null == pushNotificationsEnabled ? _self.pushNotificationsEnabled : pushNotificationsEnabled // ignore: cast_nullable_to_non_nullable
as bool,sleepEnabled: null == sleepEnabled ? _self.sleepEnabled : sleepEnabled // ignore: cast_nullable_to_non_nullable
as bool,checkInEnabled: null == checkInEnabled ? _self.checkInEnabled : checkInEnabled // ignore: cast_nullable_to_non_nullable
as bool,mentorshipEnabled: null == mentorshipEnabled ? _self.mentorshipEnabled : mentorshipEnabled // ignore: cast_nullable_to_non_nullable
as bool,weeklyReviewEnabled: null == weeklyReviewEnabled ? _self.weeklyReviewEnabled : weeklyReviewEnabled // ignore: cast_nullable_to_non_nullable
as bool,carePartnerEnabled: null == carePartnerEnabled ? _self.carePartnerEnabled : carePartnerEnabled // ignore: cast_nullable_to_non_nullable
as bool,sleepReminderTime: null == sleepReminderTime ? _self.sleepReminderTime : sleepReminderTime // ignore: cast_nullable_to_non_nullable
as String,checkInReminderTime: null == checkInReminderTime ? _self.checkInReminderTime : checkInReminderTime // ignore: cast_nullable_to_non_nullable
as String,sleepReminderTimeCustomized: null == sleepReminderTimeCustomized ? _self.sleepReminderTimeCustomized : sleepReminderTimeCustomized // ignore: cast_nullable_to_non_nullable
as bool,quietHoursStart: null == quietHoursStart ? _self.quietHoursStart : quietHoursStart // ignore: cast_nullable_to_non_nullable
as String,quietHoursEnd: null == quietHoursEnd ? _self.quietHoursEnd : quietHoursEnd // ignore: cast_nullable_to_non_nullable
as String,maxDailyCap: null == maxDailyCap ? _self.maxDailyCap : maxDailyCap // ignore: cast_nullable_to_non_nullable
as int,isPermissionDenied: null == isPermissionDenied ? _self.isPermissionDenied : isPermissionDenied // ignore: cast_nullable_to_non_nullable
as bool,isExactAlarmDenied: null == isExactAlarmDenied ? _self.isExactAlarmDenied : isExactAlarmDenied // ignore: cast_nullable_to_non_nullable
as bool,saveStatus: null == saveStatus ? _self.saveStatus : saveStatus // ignore: cast_nullable_to_non_nullable
as ApiResultStatus<dynamic>,
  ));
}

/// Create a copy of NotificationsState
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
