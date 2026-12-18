// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'pre_opd_brief_state.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$PreOpdBriefState {

 String get childId; String get childName; String get sleepObservation; String get feedingObservation; String get healthObservation; String get behaviourObservation; String get topQuestion; String get formError; PreOpdBriefModel? get savedBrief; CarePartnerSnapshot? get snapshot; ApiResultStatus<dynamic> get loadStatus; ApiResultStatus<dynamic> get saveStatus;
/// Create a copy of PreOpdBriefState
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$PreOpdBriefStateCopyWith<PreOpdBriefState> get copyWith => _$PreOpdBriefStateCopyWithImpl<PreOpdBriefState>(this as PreOpdBriefState, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as PreOpdBriefState;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is PreOpdBriefState&&(identical(other.childId, _this.childId) || other.childId == _this.childId)&&(identical(other.childName, _this.childName) || other.childName == _this.childName)&&(identical(other.sleepObservation, _this.sleepObservation) || other.sleepObservation == _this.sleepObservation)&&(identical(other.feedingObservation, _this.feedingObservation) || other.feedingObservation == _this.feedingObservation)&&(identical(other.healthObservation, _this.healthObservation) || other.healthObservation == _this.healthObservation)&&(identical(other.behaviourObservation, _this.behaviourObservation) || other.behaviourObservation == _this.behaviourObservation)&&(identical(other.topQuestion, _this.topQuestion) || other.topQuestion == _this.topQuestion)&&(identical(other.formError, _this.formError) || other.formError == _this.formError)&&(identical(other.savedBrief, _this.savedBrief) || other.savedBrief == _this.savedBrief)&&(identical(other.snapshot, _this.snapshot) || other.snapshot == _this.snapshot)&&(identical(other.loadStatus, _this.loadStatus) || other.loadStatus == _this.loadStatus)&&(identical(other.saveStatus, _this.saveStatus) || other.saveStatus == _this.saveStatus));
}


@override
int get hashCode {
  final _this = this as PreOpdBriefState;
  return Object.hash(runtimeType,_this.childId,_this.childName,_this.sleepObservation,_this.feedingObservation,_this.healthObservation,_this.behaviourObservation,_this.topQuestion,_this.formError,_this.savedBrief,_this.snapshot,_this.loadStatus,_this.saveStatus);
}

@override
String toString() {
  final _this = this as PreOpdBriefState;
  return 'PreOpdBriefState(childId: ${_this.childId}, childName: ${_this.childName}, sleepObservation: ${_this.sleepObservation}, feedingObservation: ${_this.feedingObservation}, healthObservation: ${_this.healthObservation}, behaviourObservation: ${_this.behaviourObservation}, topQuestion: ${_this.topQuestion}, formError: ${_this.formError}, savedBrief: ${_this.savedBrief}, snapshot: ${_this.snapshot}, loadStatus: ${_this.loadStatus}, saveStatus: ${_this.saveStatus})';
}


}

/// @nodoc
abstract mixin class $PreOpdBriefStateCopyWith<$Res>  {
  factory $PreOpdBriefStateCopyWith(PreOpdBriefState value, $Res Function(PreOpdBriefState) _then) = _$PreOpdBriefStateCopyWithImpl;
@useResult
$Res call({
 String childId, String childName, String sleepObservation, String feedingObservation, String healthObservation, String behaviourObservation, String topQuestion, String formError, PreOpdBriefModel? savedBrief, CarePartnerSnapshot? snapshot, ApiResultStatus<dynamic> loadStatus, ApiResultStatus<dynamic> saveStatus
});


$ApiResultStatusCopyWith<dynamic, $Res> get loadStatus;$ApiResultStatusCopyWith<dynamic, $Res> get saveStatus;

}
/// @nodoc
class _$PreOpdBriefStateCopyWithImpl<$Res>
    implements $PreOpdBriefStateCopyWith<$Res> {
  _$PreOpdBriefStateCopyWithImpl(this._self, this._then);

  final PreOpdBriefState _self;
  final $Res Function(PreOpdBriefState) _then;

/// Create a copy of PreOpdBriefState
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? childId = null,Object? childName = null,Object? sleepObservation = null,Object? feedingObservation = null,Object? healthObservation = null,Object? behaviourObservation = null,Object? topQuestion = null,Object? formError = null,Object? savedBrief = freezed,Object? snapshot = freezed,Object? loadStatus = null,Object? saveStatus = null,}) {
  return _then(PreOpdBriefState(
childId: null == childId ? _self.childId : childId // ignore: cast_nullable_to_non_nullable
as String,childName: null == childName ? _self.childName : childName // ignore: cast_nullable_to_non_nullable
as String,sleepObservation: null == sleepObservation ? _self.sleepObservation : sleepObservation // ignore: cast_nullable_to_non_nullable
as String,feedingObservation: null == feedingObservation ? _self.feedingObservation : feedingObservation // ignore: cast_nullable_to_non_nullable
as String,healthObservation: null == healthObservation ? _self.healthObservation : healthObservation // ignore: cast_nullable_to_non_nullable
as String,behaviourObservation: null == behaviourObservation ? _self.behaviourObservation : behaviourObservation // ignore: cast_nullable_to_non_nullable
as String,topQuestion: null == topQuestion ? _self.topQuestion : topQuestion // ignore: cast_nullable_to_non_nullable
as String,formError: null == formError ? _self.formError : formError // ignore: cast_nullable_to_non_nullable
as String,savedBrief: freezed == savedBrief ? _self.savedBrief : savedBrief // ignore: cast_nullable_to_non_nullable
as PreOpdBriefModel?,snapshot: freezed == snapshot ? _self.snapshot : snapshot // ignore: cast_nullable_to_non_nullable
as CarePartnerSnapshot?,loadStatus: null == loadStatus ? _self.loadStatus : loadStatus // ignore: cast_nullable_to_non_nullable
as ApiResultStatus<dynamic>,saveStatus: null == saveStatus ? _self.saveStatus : saveStatus // ignore: cast_nullable_to_non_nullable
as ApiResultStatus<dynamic>,
  ));
}
/// Create a copy of PreOpdBriefState
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$ApiResultStatusCopyWith<dynamic, $Res> get loadStatus {
  
  return $ApiResultStatusCopyWith<dynamic, $Res>(_self.loadStatus, (value) {
    return _then(_self.copyWith(loadStatus: value));
  });
}/// Create a copy of PreOpdBriefState
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$ApiResultStatusCopyWith<dynamic, $Res> get saveStatus {
  
  return $ApiResultStatusCopyWith<dynamic, $Res>(_self.saveStatus, (value) {
    return _then(_self.copyWith(saveStatus: value));
  });
}
}


/// Adds pattern-matching-related methods to [PreOpdBriefState].
extension PreOpdBriefStatePatterns on PreOpdBriefState {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _PreOpdBriefState value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _PreOpdBriefState() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _PreOpdBriefState value)  $default,){
final _that = this;
switch (_that) {
case _PreOpdBriefState():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _PreOpdBriefState value)?  $default,){
final _that = this;
switch (_that) {
case _PreOpdBriefState() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String childId,  String childName,  String sleepObservation,  String feedingObservation,  String healthObservation,  String behaviourObservation,  String topQuestion,  String formError,  PreOpdBriefModel? savedBrief,  CarePartnerSnapshot? snapshot,  ApiResultStatus<dynamic> loadStatus,  ApiResultStatus<dynamic> saveStatus)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _PreOpdBriefState() when $default != null:
return $default(_that.childId,_that.childName,_that.sleepObservation,_that.feedingObservation,_that.healthObservation,_that.behaviourObservation,_that.topQuestion,_that.formError,_that.savedBrief,_that.snapshot,_that.loadStatus,_that.saveStatus);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String childId,  String childName,  String sleepObservation,  String feedingObservation,  String healthObservation,  String behaviourObservation,  String topQuestion,  String formError,  PreOpdBriefModel? savedBrief,  CarePartnerSnapshot? snapshot,  ApiResultStatus<dynamic> loadStatus,  ApiResultStatus<dynamic> saveStatus)  $default,) {final _that = this;
switch (_that) {
case _PreOpdBriefState():
return $default(_that.childId,_that.childName,_that.sleepObservation,_that.feedingObservation,_that.healthObservation,_that.behaviourObservation,_that.topQuestion,_that.formError,_that.savedBrief,_that.snapshot,_that.loadStatus,_that.saveStatus);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String childId,  String childName,  String sleepObservation,  String feedingObservation,  String healthObservation,  String behaviourObservation,  String topQuestion,  String formError,  PreOpdBriefModel? savedBrief,  CarePartnerSnapshot? snapshot,  ApiResultStatus<dynamic> loadStatus,  ApiResultStatus<dynamic> saveStatus)?  $default,) {final _that = this;
switch (_that) {
case _PreOpdBriefState() when $default != null:
return $default(_that.childId,_that.childName,_that.sleepObservation,_that.feedingObservation,_that.healthObservation,_that.behaviourObservation,_that.topQuestion,_that.formError,_that.savedBrief,_that.snapshot,_that.loadStatus,_that.saveStatus);case _:
  return null;

}
}

}

/// @nodoc


class _PreOpdBriefState implements PreOpdBriefState {
  const _PreOpdBriefState({this.childId = '', this.childName = 'your child', this.sleepObservation = '', this.feedingObservation = '', this.healthObservation = '', this.behaviourObservation = '', this.topQuestion = '', this.formError = '', this.savedBrief, this.snapshot, this.loadStatus = const ApiResultStatus.initial(), this.saveStatus = const ApiResultStatus.initial()});
  

@override@JsonKey() final  String childId;
@override@JsonKey() final  String childName;
@override@JsonKey() final  String sleepObservation;
@override@JsonKey() final  String feedingObservation;
@override@JsonKey() final  String healthObservation;
@override@JsonKey() final  String behaviourObservation;
@override@JsonKey() final  String topQuestion;
@override@JsonKey() final  String formError;
@override final  PreOpdBriefModel? savedBrief;
@override final  CarePartnerSnapshot? snapshot;
@override@JsonKey() final  ApiResultStatus<dynamic> loadStatus;
@override@JsonKey() final  ApiResultStatus<dynamic> saveStatus;

/// Create a copy of PreOpdBriefState
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$PreOpdBriefStateCopyWith<_PreOpdBriefState> get copyWith => __$PreOpdBriefStateCopyWithImpl<_PreOpdBriefState>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _PreOpdBriefState&&(identical(other.childId, childId) || other.childId == childId)&&(identical(other.childName, childName) || other.childName == childName)&&(identical(other.sleepObservation, sleepObservation) || other.sleepObservation == sleepObservation)&&(identical(other.feedingObservation, feedingObservation) || other.feedingObservation == feedingObservation)&&(identical(other.healthObservation, healthObservation) || other.healthObservation == healthObservation)&&(identical(other.behaviourObservation, behaviourObservation) || other.behaviourObservation == behaviourObservation)&&(identical(other.topQuestion, topQuestion) || other.topQuestion == topQuestion)&&(identical(other.formError, formError) || other.formError == formError)&&(identical(other.savedBrief, savedBrief) || other.savedBrief == savedBrief)&&(identical(other.snapshot, snapshot) || other.snapshot == snapshot)&&(identical(other.loadStatus, loadStatus) || other.loadStatus == loadStatus)&&(identical(other.saveStatus, saveStatus) || other.saveStatus == saveStatus));
}


@override
int get hashCode {
    return Object.hash(runtimeType,childId,childName,sleepObservation,feedingObservation,healthObservation,behaviourObservation,topQuestion,formError,savedBrief,snapshot,loadStatus,saveStatus);
}

@override
String toString() {
    return 'PreOpdBriefState(childId: $childId, childName: $childName, sleepObservation: $sleepObservation, feedingObservation: $feedingObservation, healthObservation: $healthObservation, behaviourObservation: $behaviourObservation, topQuestion: $topQuestion, formError: $formError, savedBrief: $savedBrief, snapshot: $snapshot, loadStatus: $loadStatus, saveStatus: $saveStatus)';
}


}

/// @nodoc
abstract mixin class _$PreOpdBriefStateCopyWith<$Res> implements $PreOpdBriefStateCopyWith<$Res> {
  factory _$PreOpdBriefStateCopyWith(_PreOpdBriefState value, $Res Function(_PreOpdBriefState) _then) = __$PreOpdBriefStateCopyWithImpl;
@override @useResult
$Res call({
 String childId, String childName, String sleepObservation, String feedingObservation, String healthObservation, String behaviourObservation, String topQuestion, String formError, PreOpdBriefModel? savedBrief, CarePartnerSnapshot? snapshot, ApiResultStatus<dynamic> loadStatus, ApiResultStatus<dynamic> saveStatus
});


@override $ApiResultStatusCopyWith<dynamic, $Res> get loadStatus;@override $ApiResultStatusCopyWith<dynamic, $Res> get saveStatus;

}
/// @nodoc
class __$PreOpdBriefStateCopyWithImpl<$Res>
    implements _$PreOpdBriefStateCopyWith<$Res> {
  __$PreOpdBriefStateCopyWithImpl(this._self, this._then);

  final _PreOpdBriefState _self;
  final $Res Function(_PreOpdBriefState) _then;

/// Create a copy of PreOpdBriefState
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? childId = null,Object? childName = null,Object? sleepObservation = null,Object? feedingObservation = null,Object? healthObservation = null,Object? behaviourObservation = null,Object? topQuestion = null,Object? formError = null,Object? savedBrief = freezed,Object? snapshot = freezed,Object? loadStatus = null,Object? saveStatus = null,}) {
  return _then(_PreOpdBriefState(
childId: null == childId ? _self.childId : childId // ignore: cast_nullable_to_non_nullable
as String,childName: null == childName ? _self.childName : childName // ignore: cast_nullable_to_non_nullable
as String,sleepObservation: null == sleepObservation ? _self.sleepObservation : sleepObservation // ignore: cast_nullable_to_non_nullable
as String,feedingObservation: null == feedingObservation ? _self.feedingObservation : feedingObservation // ignore: cast_nullable_to_non_nullable
as String,healthObservation: null == healthObservation ? _self.healthObservation : healthObservation // ignore: cast_nullable_to_non_nullable
as String,behaviourObservation: null == behaviourObservation ? _self.behaviourObservation : behaviourObservation // ignore: cast_nullable_to_non_nullable
as String,topQuestion: null == topQuestion ? _self.topQuestion : topQuestion // ignore: cast_nullable_to_non_nullable
as String,formError: null == formError ? _self.formError : formError // ignore: cast_nullable_to_non_nullable
as String,savedBrief: freezed == savedBrief ? _self.savedBrief : savedBrief // ignore: cast_nullable_to_non_nullable
as PreOpdBriefModel?,snapshot: freezed == snapshot ? _self.snapshot : snapshot // ignore: cast_nullable_to_non_nullable
as CarePartnerSnapshot?,loadStatus: null == loadStatus ? _self.loadStatus : loadStatus // ignore: cast_nullable_to_non_nullable
as ApiResultStatus<dynamic>,saveStatus: null == saveStatus ? _self.saveStatus : saveStatus // ignore: cast_nullable_to_non_nullable
as ApiResultStatus<dynamic>,
  ));
}

/// Create a copy of PreOpdBriefState
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$ApiResultStatusCopyWith<dynamic, $Res> get loadStatus {
  
  return $ApiResultStatusCopyWith<dynamic, $Res>(_self.loadStatus, (value) {
    return _then(_self.copyWith(loadStatus: value));
  });
}/// Create a copy of PreOpdBriefState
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
