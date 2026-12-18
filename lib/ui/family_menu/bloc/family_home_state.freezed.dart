// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'family_home_state.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$FamilyHomeState {

 bool get isLoading; String get childId; String get childName; String get connectedLeadLabel; int get connectedCount; int get pendingCount; bool get canViewSleep; bool get canViewFeeding; bool get canViewPlans; bool get canViewChildEssentials; bool get canViewFamilyNotes; SleepLogModel? get latestSleep; FeedingLogModel? get latestFeeding; String get nextVisitLabel; String get nextVisitSourceLabel; List<QuickNoteModel> get sharedNotes; ApiResultStatus<dynamic> get noteSaveStatus;
/// Create a copy of FamilyHomeState
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$FamilyHomeStateCopyWith<FamilyHomeState> get copyWith => _$FamilyHomeStateCopyWithImpl<FamilyHomeState>(this as FamilyHomeState, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as FamilyHomeState;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is FamilyHomeState&&(identical(other.isLoading, _this.isLoading) || other.isLoading == _this.isLoading)&&(identical(other.childId, _this.childId) || other.childId == _this.childId)&&(identical(other.childName, _this.childName) || other.childName == _this.childName)&&(identical(other.connectedLeadLabel, _this.connectedLeadLabel) || other.connectedLeadLabel == _this.connectedLeadLabel)&&(identical(other.connectedCount, _this.connectedCount) || other.connectedCount == _this.connectedCount)&&(identical(other.pendingCount, _this.pendingCount) || other.pendingCount == _this.pendingCount)&&(identical(other.canViewSleep, _this.canViewSleep) || other.canViewSleep == _this.canViewSleep)&&(identical(other.canViewFeeding, _this.canViewFeeding) || other.canViewFeeding == _this.canViewFeeding)&&(identical(other.canViewPlans, _this.canViewPlans) || other.canViewPlans == _this.canViewPlans)&&(identical(other.canViewChildEssentials, _this.canViewChildEssentials) || other.canViewChildEssentials == _this.canViewChildEssentials)&&(identical(other.canViewFamilyNotes, _this.canViewFamilyNotes) || other.canViewFamilyNotes == _this.canViewFamilyNotes)&&(identical(other.latestSleep, _this.latestSleep) || other.latestSleep == _this.latestSleep)&&(identical(other.latestFeeding, _this.latestFeeding) || other.latestFeeding == _this.latestFeeding)&&(identical(other.nextVisitLabel, _this.nextVisitLabel) || other.nextVisitLabel == _this.nextVisitLabel)&&(identical(other.nextVisitSourceLabel, _this.nextVisitSourceLabel) || other.nextVisitSourceLabel == _this.nextVisitSourceLabel)&&const DeepCollectionEquality().equals(other.sharedNotes, _this.sharedNotes)&&(identical(other.noteSaveStatus, _this.noteSaveStatus) || other.noteSaveStatus == _this.noteSaveStatus));
}


@override
int get hashCode {
  final _this = this as FamilyHomeState;
  return Object.hash(runtimeType,_this.isLoading,_this.childId,_this.childName,_this.connectedLeadLabel,_this.connectedCount,_this.pendingCount,_this.canViewSleep,_this.canViewFeeding,_this.canViewPlans,_this.canViewChildEssentials,_this.canViewFamilyNotes,_this.latestSleep,_this.latestFeeding,_this.nextVisitLabel,_this.nextVisitSourceLabel,const DeepCollectionEquality().hash(_this.sharedNotes),_this.noteSaveStatus);
}

@override
String toString() {
  final _this = this as FamilyHomeState;
  return 'FamilyHomeState(isLoading: ${_this.isLoading}, childId: ${_this.childId}, childName: ${_this.childName}, connectedLeadLabel: ${_this.connectedLeadLabel}, connectedCount: ${_this.connectedCount}, pendingCount: ${_this.pendingCount}, canViewSleep: ${_this.canViewSleep}, canViewFeeding: ${_this.canViewFeeding}, canViewPlans: ${_this.canViewPlans}, canViewChildEssentials: ${_this.canViewChildEssentials}, canViewFamilyNotes: ${_this.canViewFamilyNotes}, latestSleep: ${_this.latestSleep}, latestFeeding: ${_this.latestFeeding}, nextVisitLabel: ${_this.nextVisitLabel}, nextVisitSourceLabel: ${_this.nextVisitSourceLabel}, sharedNotes: ${_this.sharedNotes}, noteSaveStatus: ${_this.noteSaveStatus})';
}


}

/// @nodoc
abstract mixin class $FamilyHomeStateCopyWith<$Res>  {
  factory $FamilyHomeStateCopyWith(FamilyHomeState value, $Res Function(FamilyHomeState) _then) = _$FamilyHomeStateCopyWithImpl;
@useResult
$Res call({
 bool isLoading, String childId, String childName, String connectedLeadLabel, int connectedCount, int pendingCount, bool canViewSleep, bool canViewFeeding, bool canViewPlans, bool canViewChildEssentials, bool canViewFamilyNotes, SleepLogModel? latestSleep, FeedingLogModel? latestFeeding, String nextVisitLabel, String nextVisitSourceLabel, List<QuickNoteModel> sharedNotes, ApiResultStatus<dynamic> noteSaveStatus
});


$ApiResultStatusCopyWith<dynamic, $Res> get noteSaveStatus;

}
/// @nodoc
class _$FamilyHomeStateCopyWithImpl<$Res>
    implements $FamilyHomeStateCopyWith<$Res> {
  _$FamilyHomeStateCopyWithImpl(this._self, this._then);

  final FamilyHomeState _self;
  final $Res Function(FamilyHomeState) _then;

/// Create a copy of FamilyHomeState
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? isLoading = null,Object? childId = null,Object? childName = null,Object? connectedLeadLabel = null,Object? connectedCount = null,Object? pendingCount = null,Object? canViewSleep = null,Object? canViewFeeding = null,Object? canViewPlans = null,Object? canViewChildEssentials = null,Object? canViewFamilyNotes = null,Object? latestSleep = freezed,Object? latestFeeding = freezed,Object? nextVisitLabel = null,Object? nextVisitSourceLabel = null,Object? sharedNotes = null,Object? noteSaveStatus = null,}) {
  return _then(FamilyHomeState(
isLoading: null == isLoading ? _self.isLoading : isLoading // ignore: cast_nullable_to_non_nullable
as bool,childId: null == childId ? _self.childId : childId // ignore: cast_nullable_to_non_nullable
as String,childName: null == childName ? _self.childName : childName // ignore: cast_nullable_to_non_nullable
as String,connectedLeadLabel: null == connectedLeadLabel ? _self.connectedLeadLabel : connectedLeadLabel // ignore: cast_nullable_to_non_nullable
as String,connectedCount: null == connectedCount ? _self.connectedCount : connectedCount // ignore: cast_nullable_to_non_nullable
as int,pendingCount: null == pendingCount ? _self.pendingCount : pendingCount // ignore: cast_nullable_to_non_nullable
as int,canViewSleep: null == canViewSleep ? _self.canViewSleep : canViewSleep // ignore: cast_nullable_to_non_nullable
as bool,canViewFeeding: null == canViewFeeding ? _self.canViewFeeding : canViewFeeding // ignore: cast_nullable_to_non_nullable
as bool,canViewPlans: null == canViewPlans ? _self.canViewPlans : canViewPlans // ignore: cast_nullable_to_non_nullable
as bool,canViewChildEssentials: null == canViewChildEssentials ? _self.canViewChildEssentials : canViewChildEssentials // ignore: cast_nullable_to_non_nullable
as bool,canViewFamilyNotes: null == canViewFamilyNotes ? _self.canViewFamilyNotes : canViewFamilyNotes // ignore: cast_nullable_to_non_nullable
as bool,latestSleep: freezed == latestSleep ? _self.latestSleep : latestSleep // ignore: cast_nullable_to_non_nullable
as SleepLogModel?,latestFeeding: freezed == latestFeeding ? _self.latestFeeding : latestFeeding // ignore: cast_nullable_to_non_nullable
as FeedingLogModel?,nextVisitLabel: null == nextVisitLabel ? _self.nextVisitLabel : nextVisitLabel // ignore: cast_nullable_to_non_nullable
as String,nextVisitSourceLabel: null == nextVisitSourceLabel ? _self.nextVisitSourceLabel : nextVisitSourceLabel // ignore: cast_nullable_to_non_nullable
as String,sharedNotes: null == sharedNotes ? _self.sharedNotes : sharedNotes // ignore: cast_nullable_to_non_nullable
as List<QuickNoteModel>,noteSaveStatus: null == noteSaveStatus ? _self.noteSaveStatus : noteSaveStatus // ignore: cast_nullable_to_non_nullable
as ApiResultStatus<dynamic>,
  ));
}
/// Create a copy of FamilyHomeState
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$ApiResultStatusCopyWith<dynamic, $Res> get noteSaveStatus {
  
  return $ApiResultStatusCopyWith<dynamic, $Res>(_self.noteSaveStatus, (value) {
    return _then(_self.copyWith(noteSaveStatus: value));
  });
}
}


/// Adds pattern-matching-related methods to [FamilyHomeState].
extension FamilyHomeStatePatterns on FamilyHomeState {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _FamilyHomeState value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _FamilyHomeState() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _FamilyHomeState value)  $default,){
final _that = this;
switch (_that) {
case _FamilyHomeState():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _FamilyHomeState value)?  $default,){
final _that = this;
switch (_that) {
case _FamilyHomeState() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( bool isLoading,  String childId,  String childName,  String connectedLeadLabel,  int connectedCount,  int pendingCount,  bool canViewSleep,  bool canViewFeeding,  bool canViewPlans,  bool canViewChildEssentials,  bool canViewFamilyNotes,  SleepLogModel? latestSleep,  FeedingLogModel? latestFeeding,  String nextVisitLabel,  String nextVisitSourceLabel,  List<QuickNoteModel> sharedNotes,  ApiResultStatus<dynamic> noteSaveStatus)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _FamilyHomeState() when $default != null:
return $default(_that.isLoading,_that.childId,_that.childName,_that.connectedLeadLabel,_that.connectedCount,_that.pendingCount,_that.canViewSleep,_that.canViewFeeding,_that.canViewPlans,_that.canViewChildEssentials,_that.canViewFamilyNotes,_that.latestSleep,_that.latestFeeding,_that.nextVisitLabel,_that.nextVisitSourceLabel,_that.sharedNotes,_that.noteSaveStatus);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( bool isLoading,  String childId,  String childName,  String connectedLeadLabel,  int connectedCount,  int pendingCount,  bool canViewSleep,  bool canViewFeeding,  bool canViewPlans,  bool canViewChildEssentials,  bool canViewFamilyNotes,  SleepLogModel? latestSleep,  FeedingLogModel? latestFeeding,  String nextVisitLabel,  String nextVisitSourceLabel,  List<QuickNoteModel> sharedNotes,  ApiResultStatus<dynamic> noteSaveStatus)  $default,) {final _that = this;
switch (_that) {
case _FamilyHomeState():
return $default(_that.isLoading,_that.childId,_that.childName,_that.connectedLeadLabel,_that.connectedCount,_that.pendingCount,_that.canViewSleep,_that.canViewFeeding,_that.canViewPlans,_that.canViewChildEssentials,_that.canViewFamilyNotes,_that.latestSleep,_that.latestFeeding,_that.nextVisitLabel,_that.nextVisitSourceLabel,_that.sharedNotes,_that.noteSaveStatus);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( bool isLoading,  String childId,  String childName,  String connectedLeadLabel,  int connectedCount,  int pendingCount,  bool canViewSleep,  bool canViewFeeding,  bool canViewPlans,  bool canViewChildEssentials,  bool canViewFamilyNotes,  SleepLogModel? latestSleep,  FeedingLogModel? latestFeeding,  String nextVisitLabel,  String nextVisitSourceLabel,  List<QuickNoteModel> sharedNotes,  ApiResultStatus<dynamic> noteSaveStatus)?  $default,) {final _that = this;
switch (_that) {
case _FamilyHomeState() when $default != null:
return $default(_that.isLoading,_that.childId,_that.childName,_that.connectedLeadLabel,_that.connectedCount,_that.pendingCount,_that.canViewSleep,_that.canViewFeeding,_that.canViewPlans,_that.canViewChildEssentials,_that.canViewFamilyNotes,_that.latestSleep,_that.latestFeeding,_that.nextVisitLabel,_that.nextVisitSourceLabel,_that.sharedNotes,_that.noteSaveStatus);case _:
  return null;

}
}

}

/// @nodoc


class _FamilyHomeState implements FamilyHomeState {
  const _FamilyHomeState({this.isLoading = false, this.childId = '', this.childName = 'your child', this.connectedLeadLabel = '', this.connectedCount = 0, this.pendingCount = 0, this.canViewSleep = true, this.canViewFeeding = true, this.canViewPlans = true, this.canViewChildEssentials = true, this.canViewFamilyNotes = true, this.latestSleep, this.latestFeeding, this.nextVisitLabel = '', this.nextVisitSourceLabel = '',  List<QuickNoteModel> sharedNotes = const [], this.noteSaveStatus = const ApiResultStatus.initial()}): _sharedNotes = sharedNotes;
  

@override@JsonKey() final  bool isLoading;
@override@JsonKey() final  String childId;
@override@JsonKey() final  String childName;
@override@JsonKey() final  String connectedLeadLabel;
@override@JsonKey() final  int connectedCount;
@override@JsonKey() final  int pendingCount;
@override@JsonKey() final  bool canViewSleep;
@override@JsonKey() final  bool canViewFeeding;
@override@JsonKey() final  bool canViewPlans;
@override@JsonKey() final  bool canViewChildEssentials;
@override@JsonKey() final  bool canViewFamilyNotes;
@override final  SleepLogModel? latestSleep;
@override final  FeedingLogModel? latestFeeding;
@override@JsonKey() final  String nextVisitLabel;
@override@JsonKey() final  String nextVisitSourceLabel;
 final  List<QuickNoteModel> _sharedNotes;
@override@JsonKey() List<QuickNoteModel> get sharedNotes {
  if (_sharedNotes is EqualUnmodifiableListView) return _sharedNotes;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_sharedNotes);
}

@override@JsonKey() final  ApiResultStatus<dynamic> noteSaveStatus;

/// Create a copy of FamilyHomeState
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$FamilyHomeStateCopyWith<_FamilyHomeState> get copyWith => __$FamilyHomeStateCopyWithImpl<_FamilyHomeState>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _FamilyHomeState&&(identical(other.isLoading, isLoading) || other.isLoading == isLoading)&&(identical(other.childId, childId) || other.childId == childId)&&(identical(other.childName, childName) || other.childName == childName)&&(identical(other.connectedLeadLabel, connectedLeadLabel) || other.connectedLeadLabel == connectedLeadLabel)&&(identical(other.connectedCount, connectedCount) || other.connectedCount == connectedCount)&&(identical(other.pendingCount, pendingCount) || other.pendingCount == pendingCount)&&(identical(other.canViewSleep, canViewSleep) || other.canViewSleep == canViewSleep)&&(identical(other.canViewFeeding, canViewFeeding) || other.canViewFeeding == canViewFeeding)&&(identical(other.canViewPlans, canViewPlans) || other.canViewPlans == canViewPlans)&&(identical(other.canViewChildEssentials, canViewChildEssentials) || other.canViewChildEssentials == canViewChildEssentials)&&(identical(other.canViewFamilyNotes, canViewFamilyNotes) || other.canViewFamilyNotes == canViewFamilyNotes)&&(identical(other.latestSleep, latestSleep) || other.latestSleep == latestSleep)&&(identical(other.latestFeeding, latestFeeding) || other.latestFeeding == latestFeeding)&&(identical(other.nextVisitLabel, nextVisitLabel) || other.nextVisitLabel == nextVisitLabel)&&(identical(other.nextVisitSourceLabel, nextVisitSourceLabel) || other.nextVisitSourceLabel == nextVisitSourceLabel)&&const DeepCollectionEquality().equals(other.sharedNotes, _sharedNotes)&&(identical(other.noteSaveStatus, noteSaveStatus) || other.noteSaveStatus == noteSaveStatus));
}


@override
int get hashCode {
    return Object.hash(runtimeType,isLoading,childId,childName,connectedLeadLabel,connectedCount,pendingCount,canViewSleep,canViewFeeding,canViewPlans,canViewChildEssentials,canViewFamilyNotes,latestSleep,latestFeeding,nextVisitLabel,nextVisitSourceLabel,const DeepCollectionEquality().hash(_sharedNotes),noteSaveStatus);
}

@override
String toString() {
    return 'FamilyHomeState(isLoading: $isLoading, childId: $childId, childName: $childName, connectedLeadLabel: $connectedLeadLabel, connectedCount: $connectedCount, pendingCount: $pendingCount, canViewSleep: $canViewSleep, canViewFeeding: $canViewFeeding, canViewPlans: $canViewPlans, canViewChildEssentials: $canViewChildEssentials, canViewFamilyNotes: $canViewFamilyNotes, latestSleep: $latestSleep, latestFeeding: $latestFeeding, nextVisitLabel: $nextVisitLabel, nextVisitSourceLabel: $nextVisitSourceLabel, sharedNotes: $sharedNotes, noteSaveStatus: $noteSaveStatus)';
}


}

/// @nodoc
abstract mixin class _$FamilyHomeStateCopyWith<$Res> implements $FamilyHomeStateCopyWith<$Res> {
  factory _$FamilyHomeStateCopyWith(_FamilyHomeState value, $Res Function(_FamilyHomeState) _then) = __$FamilyHomeStateCopyWithImpl;
@override @useResult
$Res call({
 bool isLoading, String childId, String childName, String connectedLeadLabel, int connectedCount, int pendingCount, bool canViewSleep, bool canViewFeeding, bool canViewPlans, bool canViewChildEssentials, bool canViewFamilyNotes, SleepLogModel? latestSleep, FeedingLogModel? latestFeeding, String nextVisitLabel, String nextVisitSourceLabel, List<QuickNoteModel> sharedNotes, ApiResultStatus<dynamic> noteSaveStatus
});


@override $ApiResultStatusCopyWith<dynamic, $Res> get noteSaveStatus;

}
/// @nodoc
class __$FamilyHomeStateCopyWithImpl<$Res>
    implements _$FamilyHomeStateCopyWith<$Res> {
  __$FamilyHomeStateCopyWithImpl(this._self, this._then);

  final _FamilyHomeState _self;
  final $Res Function(_FamilyHomeState) _then;

/// Create a copy of FamilyHomeState
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? isLoading = null,Object? childId = null,Object? childName = null,Object? connectedLeadLabel = null,Object? connectedCount = null,Object? pendingCount = null,Object? canViewSleep = null,Object? canViewFeeding = null,Object? canViewPlans = null,Object? canViewChildEssentials = null,Object? canViewFamilyNotes = null,Object? latestSleep = freezed,Object? latestFeeding = freezed,Object? nextVisitLabel = null,Object? nextVisitSourceLabel = null,Object? sharedNotes = null,Object? noteSaveStatus = null,}) {
  return _then(_FamilyHomeState(
isLoading: null == isLoading ? _self.isLoading : isLoading // ignore: cast_nullable_to_non_nullable
as bool,childId: null == childId ? _self.childId : childId // ignore: cast_nullable_to_non_nullable
as String,childName: null == childName ? _self.childName : childName // ignore: cast_nullable_to_non_nullable
as String,connectedLeadLabel: null == connectedLeadLabel ? _self.connectedLeadLabel : connectedLeadLabel // ignore: cast_nullable_to_non_nullable
as String,connectedCount: null == connectedCount ? _self.connectedCount : connectedCount // ignore: cast_nullable_to_non_nullable
as int,pendingCount: null == pendingCount ? _self.pendingCount : pendingCount // ignore: cast_nullable_to_non_nullable
as int,canViewSleep: null == canViewSleep ? _self.canViewSleep : canViewSleep // ignore: cast_nullable_to_non_nullable
as bool,canViewFeeding: null == canViewFeeding ? _self.canViewFeeding : canViewFeeding // ignore: cast_nullable_to_non_nullable
as bool,canViewPlans: null == canViewPlans ? _self.canViewPlans : canViewPlans // ignore: cast_nullable_to_non_nullable
as bool,canViewChildEssentials: null == canViewChildEssentials ? _self.canViewChildEssentials : canViewChildEssentials // ignore: cast_nullable_to_non_nullable
as bool,canViewFamilyNotes: null == canViewFamilyNotes ? _self.canViewFamilyNotes : canViewFamilyNotes // ignore: cast_nullable_to_non_nullable
as bool,latestSleep: freezed == latestSleep ? _self.latestSleep : latestSleep // ignore: cast_nullable_to_non_nullable
as SleepLogModel?,latestFeeding: freezed == latestFeeding ? _self.latestFeeding : latestFeeding // ignore: cast_nullable_to_non_nullable
as FeedingLogModel?,nextVisitLabel: null == nextVisitLabel ? _self.nextVisitLabel : nextVisitLabel // ignore: cast_nullable_to_non_nullable
as String,nextVisitSourceLabel: null == nextVisitSourceLabel ? _self.nextVisitSourceLabel : nextVisitSourceLabel // ignore: cast_nullable_to_non_nullable
as String,sharedNotes: null == sharedNotes ? _self._sharedNotes : sharedNotes // ignore: cast_nullable_to_non_nullable
as List<QuickNoteModel>,noteSaveStatus: null == noteSaveStatus ? _self.noteSaveStatus : noteSaveStatus // ignore: cast_nullable_to_non_nullable
as ApiResultStatus<dynamic>,
  ));
}

/// Create a copy of FamilyHomeState
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$ApiResultStatusCopyWith<dynamic, $Res> get noteSaveStatus {
  
  return $ApiResultStatusCopyWith<dynamic, $Res>(_self.noteSaveStatus, (value) {
    return _then(_self.copyWith(noteSaveStatus: value));
  });
}
}

// dart format on
