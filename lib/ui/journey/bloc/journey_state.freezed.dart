// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'journey_state.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$JourneyState {

 JourneyMode get mode; ChildModel? get child; WeeklyInsightsResult? get weeklyInsights; ActiveExperimentModel? get activeExperiment; PostSessionPlanModel? get postSessionPlan; int get savedGuidanceCount; int get timelineEventCount; bool get isSleepJourneyEnrolled; int get sleepJourneyWeek; int get sleepJourneyTotalWeeks; bool get isRestTogetherEnrolled; int get restTogetherDay; bool get isCarePassActive; bool get isPlusActive; int? get childAgeMonths; List<MilestoneDefinition> get milestonePrompts; Map<String, MilestoneObservationModel> get milestoneObservations; ApiResultStatus<dynamic> get fetchStatus;
/// Create a copy of JourneyState
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$JourneyStateCopyWith<JourneyState> get copyWith => _$JourneyStateCopyWithImpl<JourneyState>(this as JourneyState, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as JourneyState;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is JourneyState&&(identical(other.mode, _this.mode) || other.mode == _this.mode)&&(identical(other.child, _this.child) || other.child == _this.child)&&(identical(other.weeklyInsights, _this.weeklyInsights) || other.weeklyInsights == _this.weeklyInsights)&&(identical(other.activeExperiment, _this.activeExperiment) || other.activeExperiment == _this.activeExperiment)&&(identical(other.postSessionPlan, _this.postSessionPlan) || other.postSessionPlan == _this.postSessionPlan)&&(identical(other.savedGuidanceCount, _this.savedGuidanceCount) || other.savedGuidanceCount == _this.savedGuidanceCount)&&(identical(other.timelineEventCount, _this.timelineEventCount) || other.timelineEventCount == _this.timelineEventCount)&&(identical(other.isSleepJourneyEnrolled, _this.isSleepJourneyEnrolled) || other.isSleepJourneyEnrolled == _this.isSleepJourneyEnrolled)&&(identical(other.sleepJourneyWeek, _this.sleepJourneyWeek) || other.sleepJourneyWeek == _this.sleepJourneyWeek)&&(identical(other.sleepJourneyTotalWeeks, _this.sleepJourneyTotalWeeks) || other.sleepJourneyTotalWeeks == _this.sleepJourneyTotalWeeks)&&(identical(other.isRestTogetherEnrolled, _this.isRestTogetherEnrolled) || other.isRestTogetherEnrolled == _this.isRestTogetherEnrolled)&&(identical(other.restTogetherDay, _this.restTogetherDay) || other.restTogetherDay == _this.restTogetherDay)&&(identical(other.isCarePassActive, _this.isCarePassActive) || other.isCarePassActive == _this.isCarePassActive)&&(identical(other.isPlusActive, _this.isPlusActive) || other.isPlusActive == _this.isPlusActive)&&(identical(other.childAgeMonths, _this.childAgeMonths) || other.childAgeMonths == _this.childAgeMonths)&&const DeepCollectionEquality().equals(other.milestonePrompts, _this.milestonePrompts)&&const DeepCollectionEquality().equals(other.milestoneObservations, _this.milestoneObservations)&&(identical(other.fetchStatus, _this.fetchStatus) || other.fetchStatus == _this.fetchStatus));
}


@override
int get hashCode {
  final _this = this as JourneyState;
  return Object.hash(runtimeType,_this.mode,_this.child,_this.weeklyInsights,_this.activeExperiment,_this.postSessionPlan,_this.savedGuidanceCount,_this.timelineEventCount,_this.isSleepJourneyEnrolled,_this.sleepJourneyWeek,_this.sleepJourneyTotalWeeks,_this.isRestTogetherEnrolled,_this.restTogetherDay,_this.isCarePassActive,_this.isPlusActive,_this.childAgeMonths,const DeepCollectionEquality().hash(_this.milestonePrompts),const DeepCollectionEquality().hash(_this.milestoneObservations),_this.fetchStatus);
}

@override
String toString() {
  final _this = this as JourneyState;
  return 'JourneyState(mode: ${_this.mode}, child: ${_this.child}, weeklyInsights: ${_this.weeklyInsights}, activeExperiment: ${_this.activeExperiment}, postSessionPlan: ${_this.postSessionPlan}, savedGuidanceCount: ${_this.savedGuidanceCount}, timelineEventCount: ${_this.timelineEventCount}, isSleepJourneyEnrolled: ${_this.isSleepJourneyEnrolled}, sleepJourneyWeek: ${_this.sleepJourneyWeek}, sleepJourneyTotalWeeks: ${_this.sleepJourneyTotalWeeks}, isRestTogetherEnrolled: ${_this.isRestTogetherEnrolled}, restTogetherDay: ${_this.restTogetherDay}, isCarePassActive: ${_this.isCarePassActive}, isPlusActive: ${_this.isPlusActive}, childAgeMonths: ${_this.childAgeMonths}, milestonePrompts: ${_this.milestonePrompts}, milestoneObservations: ${_this.milestoneObservations}, fetchStatus: ${_this.fetchStatus})';
}


}

/// @nodoc
abstract mixin class $JourneyStateCopyWith<$Res>  {
  factory $JourneyStateCopyWith(JourneyState value, $Res Function(JourneyState) _then) = _$JourneyStateCopyWithImpl;
@useResult
$Res call({
 JourneyMode mode, ChildModel? child, WeeklyInsightsResult? weeklyInsights, ActiveExperimentModel? activeExperiment, PostSessionPlanModel? postSessionPlan, int savedGuidanceCount, int timelineEventCount, bool isSleepJourneyEnrolled, int sleepJourneyWeek, int sleepJourneyTotalWeeks, bool isRestTogetherEnrolled, int restTogetherDay, bool isCarePassActive, bool isPlusActive, int? childAgeMonths, List<MilestoneDefinition> milestonePrompts, Map<String, MilestoneObservationModel> milestoneObservations, ApiResultStatus<dynamic> fetchStatus
});


$ApiResultStatusCopyWith<dynamic, $Res> get fetchStatus;

}
/// @nodoc
class _$JourneyStateCopyWithImpl<$Res>
    implements $JourneyStateCopyWith<$Res> {
  _$JourneyStateCopyWithImpl(this._self, this._then);

  final JourneyState _self;
  final $Res Function(JourneyState) _then;

/// Create a copy of JourneyState
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? mode = null,Object? child = freezed,Object? weeklyInsights = freezed,Object? activeExperiment = freezed,Object? postSessionPlan = freezed,Object? savedGuidanceCount = null,Object? timelineEventCount = null,Object? isSleepJourneyEnrolled = null,Object? sleepJourneyWeek = null,Object? sleepJourneyTotalWeeks = null,Object? isRestTogetherEnrolled = null,Object? restTogetherDay = null,Object? isCarePassActive = null,Object? isPlusActive = null,Object? childAgeMonths = freezed,Object? milestonePrompts = null,Object? milestoneObservations = null,Object? fetchStatus = null,}) {
  return _then(JourneyState(
mode: null == mode ? _self.mode : mode // ignore: cast_nullable_to_non_nullable
as JourneyMode,child: freezed == child ? _self.child : child // ignore: cast_nullable_to_non_nullable
as ChildModel?,weeklyInsights: freezed == weeklyInsights ? _self.weeklyInsights : weeklyInsights // ignore: cast_nullable_to_non_nullable
as WeeklyInsightsResult?,activeExperiment: freezed == activeExperiment ? _self.activeExperiment : activeExperiment // ignore: cast_nullable_to_non_nullable
as ActiveExperimentModel?,postSessionPlan: freezed == postSessionPlan ? _self.postSessionPlan : postSessionPlan // ignore: cast_nullable_to_non_nullable
as PostSessionPlanModel?,savedGuidanceCount: null == savedGuidanceCount ? _self.savedGuidanceCount : savedGuidanceCount // ignore: cast_nullable_to_non_nullable
as int,timelineEventCount: null == timelineEventCount ? _self.timelineEventCount : timelineEventCount // ignore: cast_nullable_to_non_nullable
as int,isSleepJourneyEnrolled: null == isSleepJourneyEnrolled ? _self.isSleepJourneyEnrolled : isSleepJourneyEnrolled // ignore: cast_nullable_to_non_nullable
as bool,sleepJourneyWeek: null == sleepJourneyWeek ? _self.sleepJourneyWeek : sleepJourneyWeek // ignore: cast_nullable_to_non_nullable
as int,sleepJourneyTotalWeeks: null == sleepJourneyTotalWeeks ? _self.sleepJourneyTotalWeeks : sleepJourneyTotalWeeks // ignore: cast_nullable_to_non_nullable
as int,isRestTogetherEnrolled: null == isRestTogetherEnrolled ? _self.isRestTogetherEnrolled : isRestTogetherEnrolled // ignore: cast_nullable_to_non_nullable
as bool,restTogetherDay: null == restTogetherDay ? _self.restTogetherDay : restTogetherDay // ignore: cast_nullable_to_non_nullable
as int,isCarePassActive: null == isCarePassActive ? _self.isCarePassActive : isCarePassActive // ignore: cast_nullable_to_non_nullable
as bool,isPlusActive: null == isPlusActive ? _self.isPlusActive : isPlusActive // ignore: cast_nullable_to_non_nullable
as bool,childAgeMonths: freezed == childAgeMonths ? _self.childAgeMonths : childAgeMonths // ignore: cast_nullable_to_non_nullable
as int?,milestonePrompts: null == milestonePrompts ? _self.milestonePrompts : milestonePrompts // ignore: cast_nullable_to_non_nullable
as List<MilestoneDefinition>,milestoneObservations: null == milestoneObservations ? _self.milestoneObservations : milestoneObservations // ignore: cast_nullable_to_non_nullable
as Map<String, MilestoneObservationModel>,fetchStatus: null == fetchStatus ? _self.fetchStatus : fetchStatus // ignore: cast_nullable_to_non_nullable
as ApiResultStatus<dynamic>,
  ));
}
/// Create a copy of JourneyState
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$ApiResultStatusCopyWith<dynamic, $Res> get fetchStatus {
  
  return $ApiResultStatusCopyWith<dynamic, $Res>(_self.fetchStatus, (value) {
    return _then(_self.copyWith(fetchStatus: value));
  });
}
}


/// Adds pattern-matching-related methods to [JourneyState].
extension JourneyStatePatterns on JourneyState {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _JourneyState value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _JourneyState() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _JourneyState value)  $default,){
final _that = this;
switch (_that) {
case _JourneyState():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _JourneyState value)?  $default,){
final _that = this;
switch (_that) {
case _JourneyState() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( JourneyMode mode,  ChildModel? child,  WeeklyInsightsResult? weeklyInsights,  ActiveExperimentModel? activeExperiment,  PostSessionPlanModel? postSessionPlan,  int savedGuidanceCount,  int timelineEventCount,  bool isSleepJourneyEnrolled,  int sleepJourneyWeek,  int sleepJourneyTotalWeeks,  bool isRestTogetherEnrolled,  int restTogetherDay,  bool isCarePassActive,  bool isPlusActive,  int? childAgeMonths,  List<MilestoneDefinition> milestonePrompts,  Map<String, MilestoneObservationModel> milestoneObservations,  ApiResultStatus<dynamic> fetchStatus)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _JourneyState() when $default != null:
return $default(_that.mode,_that.child,_that.weeklyInsights,_that.activeExperiment,_that.postSessionPlan,_that.savedGuidanceCount,_that.timelineEventCount,_that.isSleepJourneyEnrolled,_that.sleepJourneyWeek,_that.sleepJourneyTotalWeeks,_that.isRestTogetherEnrolled,_that.restTogetherDay,_that.isCarePassActive,_that.isPlusActive,_that.childAgeMonths,_that.milestonePrompts,_that.milestoneObservations,_that.fetchStatus);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( JourneyMode mode,  ChildModel? child,  WeeklyInsightsResult? weeklyInsights,  ActiveExperimentModel? activeExperiment,  PostSessionPlanModel? postSessionPlan,  int savedGuidanceCount,  int timelineEventCount,  bool isSleepJourneyEnrolled,  int sleepJourneyWeek,  int sleepJourneyTotalWeeks,  bool isRestTogetherEnrolled,  int restTogetherDay,  bool isCarePassActive,  bool isPlusActive,  int? childAgeMonths,  List<MilestoneDefinition> milestonePrompts,  Map<String, MilestoneObservationModel> milestoneObservations,  ApiResultStatus<dynamic> fetchStatus)  $default,) {final _that = this;
switch (_that) {
case _JourneyState():
return $default(_that.mode,_that.child,_that.weeklyInsights,_that.activeExperiment,_that.postSessionPlan,_that.savedGuidanceCount,_that.timelineEventCount,_that.isSleepJourneyEnrolled,_that.sleepJourneyWeek,_that.sleepJourneyTotalWeeks,_that.isRestTogetherEnrolled,_that.restTogetherDay,_that.isCarePassActive,_that.isPlusActive,_that.childAgeMonths,_that.milestonePrompts,_that.milestoneObservations,_that.fetchStatus);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( JourneyMode mode,  ChildModel? child,  WeeklyInsightsResult? weeklyInsights,  ActiveExperimentModel? activeExperiment,  PostSessionPlanModel? postSessionPlan,  int savedGuidanceCount,  int timelineEventCount,  bool isSleepJourneyEnrolled,  int sleepJourneyWeek,  int sleepJourneyTotalWeeks,  bool isRestTogetherEnrolled,  int restTogetherDay,  bool isCarePassActive,  bool isPlusActive,  int? childAgeMonths,  List<MilestoneDefinition> milestonePrompts,  Map<String, MilestoneObservationModel> milestoneObservations,  ApiResultStatus<dynamic> fetchStatus)?  $default,) {final _that = this;
switch (_that) {
case _JourneyState() when $default != null:
return $default(_that.mode,_that.child,_that.weeklyInsights,_that.activeExperiment,_that.postSessionPlan,_that.savedGuidanceCount,_that.timelineEventCount,_that.isSleepJourneyEnrolled,_that.sleepJourneyWeek,_that.sleepJourneyTotalWeeks,_that.isRestTogetherEnrolled,_that.restTogetherDay,_that.isCarePassActive,_that.isPlusActive,_that.childAgeMonths,_that.milestonePrompts,_that.milestoneObservations,_that.fetchStatus);case _:
  return null;

}
}

}

/// @nodoc


class _JourneyState implements JourneyState {
  const _JourneyState({this.mode = JourneyMode.normal, this.child, this.weeklyInsights, this.activeExperiment, this.postSessionPlan, this.savedGuidanceCount = 0, this.timelineEventCount = 0, this.isSleepJourneyEnrolled = false, this.sleepJourneyWeek = 1, this.sleepJourneyTotalWeeks = 6, this.isRestTogetherEnrolled = false, this.restTogetherDay = 1, this.isCarePassActive = false, this.isPlusActive = false, this.childAgeMonths = null,  List<MilestoneDefinition> milestonePrompts = const [],  Map<String, MilestoneObservationModel> milestoneObservations = const {}, this.fetchStatus = const ApiResultStatus.initial()}): _milestonePrompts = milestonePrompts,_milestoneObservations = milestoneObservations;
  

@override@JsonKey() final  JourneyMode mode;
@override final  ChildModel? child;
@override final  WeeklyInsightsResult? weeklyInsights;
@override final  ActiveExperimentModel? activeExperiment;
@override final  PostSessionPlanModel? postSessionPlan;
@override@JsonKey() final  int savedGuidanceCount;
@override@JsonKey() final  int timelineEventCount;
@override@JsonKey() final  bool isSleepJourneyEnrolled;
@override@JsonKey() final  int sleepJourneyWeek;
@override@JsonKey() final  int sleepJourneyTotalWeeks;
@override@JsonKey() final  bool isRestTogetherEnrolled;
@override@JsonKey() final  int restTogetherDay;
@override@JsonKey() final  bool isCarePassActive;
@override@JsonKey() final  bool isPlusActive;
@override@JsonKey() final  int? childAgeMonths;
 final  List<MilestoneDefinition> _milestonePrompts;
@override@JsonKey() List<MilestoneDefinition> get milestonePrompts {
  if (_milestonePrompts is EqualUnmodifiableListView) return _milestonePrompts;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_milestonePrompts);
}

 final  Map<String, MilestoneObservationModel> _milestoneObservations;
@override@JsonKey() Map<String, MilestoneObservationModel> get milestoneObservations {
  if (_milestoneObservations is EqualUnmodifiableMapView) return _milestoneObservations;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableMapView(_milestoneObservations);
}

@override@JsonKey() final  ApiResultStatus<dynamic> fetchStatus;

/// Create a copy of JourneyState
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$JourneyStateCopyWith<_JourneyState> get copyWith => __$JourneyStateCopyWithImpl<_JourneyState>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _JourneyState&&(identical(other.mode, mode) || other.mode == mode)&&(identical(other.child, child) || other.child == child)&&(identical(other.weeklyInsights, weeklyInsights) || other.weeklyInsights == weeklyInsights)&&(identical(other.activeExperiment, activeExperiment) || other.activeExperiment == activeExperiment)&&(identical(other.postSessionPlan, postSessionPlan) || other.postSessionPlan == postSessionPlan)&&(identical(other.savedGuidanceCount, savedGuidanceCount) || other.savedGuidanceCount == savedGuidanceCount)&&(identical(other.timelineEventCount, timelineEventCount) || other.timelineEventCount == timelineEventCount)&&(identical(other.isSleepJourneyEnrolled, isSleepJourneyEnrolled) || other.isSleepJourneyEnrolled == isSleepJourneyEnrolled)&&(identical(other.sleepJourneyWeek, sleepJourneyWeek) || other.sleepJourneyWeek == sleepJourneyWeek)&&(identical(other.sleepJourneyTotalWeeks, sleepJourneyTotalWeeks) || other.sleepJourneyTotalWeeks == sleepJourneyTotalWeeks)&&(identical(other.isRestTogetherEnrolled, isRestTogetherEnrolled) || other.isRestTogetherEnrolled == isRestTogetherEnrolled)&&(identical(other.restTogetherDay, restTogetherDay) || other.restTogetherDay == restTogetherDay)&&(identical(other.isCarePassActive, isCarePassActive) || other.isCarePassActive == isCarePassActive)&&(identical(other.isPlusActive, isPlusActive) || other.isPlusActive == isPlusActive)&&(identical(other.childAgeMonths, childAgeMonths) || other.childAgeMonths == childAgeMonths)&&const DeepCollectionEquality().equals(other.milestonePrompts, _milestonePrompts)&&const DeepCollectionEquality().equals(other.milestoneObservations, _milestoneObservations)&&(identical(other.fetchStatus, fetchStatus) || other.fetchStatus == fetchStatus));
}


@override
int get hashCode {
    return Object.hash(runtimeType,mode,child,weeklyInsights,activeExperiment,postSessionPlan,savedGuidanceCount,timelineEventCount,isSleepJourneyEnrolled,sleepJourneyWeek,sleepJourneyTotalWeeks,isRestTogetherEnrolled,restTogetherDay,isCarePassActive,isPlusActive,childAgeMonths,const DeepCollectionEquality().hash(_milestonePrompts),const DeepCollectionEquality().hash(_milestoneObservations),fetchStatus);
}

@override
String toString() {
    return 'JourneyState(mode: $mode, child: $child, weeklyInsights: $weeklyInsights, activeExperiment: $activeExperiment, postSessionPlan: $postSessionPlan, savedGuidanceCount: $savedGuidanceCount, timelineEventCount: $timelineEventCount, isSleepJourneyEnrolled: $isSleepJourneyEnrolled, sleepJourneyWeek: $sleepJourneyWeek, sleepJourneyTotalWeeks: $sleepJourneyTotalWeeks, isRestTogetherEnrolled: $isRestTogetherEnrolled, restTogetherDay: $restTogetherDay, isCarePassActive: $isCarePassActive, isPlusActive: $isPlusActive, childAgeMonths: $childAgeMonths, milestonePrompts: $milestonePrompts, milestoneObservations: $milestoneObservations, fetchStatus: $fetchStatus)';
}


}

/// @nodoc
abstract mixin class _$JourneyStateCopyWith<$Res> implements $JourneyStateCopyWith<$Res> {
  factory _$JourneyStateCopyWith(_JourneyState value, $Res Function(_JourneyState) _then) = __$JourneyStateCopyWithImpl;
@override @useResult
$Res call({
 JourneyMode mode, ChildModel? child, WeeklyInsightsResult? weeklyInsights, ActiveExperimentModel? activeExperiment, PostSessionPlanModel? postSessionPlan, int savedGuidanceCount, int timelineEventCount, bool isSleepJourneyEnrolled, int sleepJourneyWeek, int sleepJourneyTotalWeeks, bool isRestTogetherEnrolled, int restTogetherDay, bool isCarePassActive, bool isPlusActive, int? childAgeMonths, List<MilestoneDefinition> milestonePrompts, Map<String, MilestoneObservationModel> milestoneObservations, ApiResultStatus<dynamic> fetchStatus
});


@override $ApiResultStatusCopyWith<dynamic, $Res> get fetchStatus;

}
/// @nodoc
class __$JourneyStateCopyWithImpl<$Res>
    implements _$JourneyStateCopyWith<$Res> {
  __$JourneyStateCopyWithImpl(this._self, this._then);

  final _JourneyState _self;
  final $Res Function(_JourneyState) _then;

/// Create a copy of JourneyState
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? mode = null,Object? child = freezed,Object? weeklyInsights = freezed,Object? activeExperiment = freezed,Object? postSessionPlan = freezed,Object? savedGuidanceCount = null,Object? timelineEventCount = null,Object? isSleepJourneyEnrolled = null,Object? sleepJourneyWeek = null,Object? sleepJourneyTotalWeeks = null,Object? isRestTogetherEnrolled = null,Object? restTogetherDay = null,Object? isCarePassActive = null,Object? isPlusActive = null,Object? childAgeMonths = freezed,Object? milestonePrompts = null,Object? milestoneObservations = null,Object? fetchStatus = null,}) {
  return _then(_JourneyState(
mode: null == mode ? _self.mode : mode // ignore: cast_nullable_to_non_nullable
as JourneyMode,child: freezed == child ? _self.child : child // ignore: cast_nullable_to_non_nullable
as ChildModel?,weeklyInsights: freezed == weeklyInsights ? _self.weeklyInsights : weeklyInsights // ignore: cast_nullable_to_non_nullable
as WeeklyInsightsResult?,activeExperiment: freezed == activeExperiment ? _self.activeExperiment : activeExperiment // ignore: cast_nullable_to_non_nullable
as ActiveExperimentModel?,postSessionPlan: freezed == postSessionPlan ? _self.postSessionPlan : postSessionPlan // ignore: cast_nullable_to_non_nullable
as PostSessionPlanModel?,savedGuidanceCount: null == savedGuidanceCount ? _self.savedGuidanceCount : savedGuidanceCount // ignore: cast_nullable_to_non_nullable
as int,timelineEventCount: null == timelineEventCount ? _self.timelineEventCount : timelineEventCount // ignore: cast_nullable_to_non_nullable
as int,isSleepJourneyEnrolled: null == isSleepJourneyEnrolled ? _self.isSleepJourneyEnrolled : isSleepJourneyEnrolled // ignore: cast_nullable_to_non_nullable
as bool,sleepJourneyWeek: null == sleepJourneyWeek ? _self.sleepJourneyWeek : sleepJourneyWeek // ignore: cast_nullable_to_non_nullable
as int,sleepJourneyTotalWeeks: null == sleepJourneyTotalWeeks ? _self.sleepJourneyTotalWeeks : sleepJourneyTotalWeeks // ignore: cast_nullable_to_non_nullable
as int,isRestTogetherEnrolled: null == isRestTogetherEnrolled ? _self.isRestTogetherEnrolled : isRestTogetherEnrolled // ignore: cast_nullable_to_non_nullable
as bool,restTogetherDay: null == restTogetherDay ? _self.restTogetherDay : restTogetherDay // ignore: cast_nullable_to_non_nullable
as int,isCarePassActive: null == isCarePassActive ? _self.isCarePassActive : isCarePassActive // ignore: cast_nullable_to_non_nullable
as bool,isPlusActive: null == isPlusActive ? _self.isPlusActive : isPlusActive // ignore: cast_nullable_to_non_nullable
as bool,childAgeMonths: freezed == childAgeMonths ? _self.childAgeMonths : childAgeMonths // ignore: cast_nullable_to_non_nullable
as int?,milestonePrompts: null == milestonePrompts ? _self._milestonePrompts : milestonePrompts // ignore: cast_nullable_to_non_nullable
as List<MilestoneDefinition>,milestoneObservations: null == milestoneObservations ? _self._milestoneObservations : milestoneObservations // ignore: cast_nullable_to_non_nullable
as Map<String, MilestoneObservationModel>,fetchStatus: null == fetchStatus ? _self.fetchStatus : fetchStatus // ignore: cast_nullable_to_non_nullable
as ApiResultStatus<dynamic>,
  ));
}

/// Create a copy of JourneyState
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$ApiResultStatusCopyWith<dynamic, $Res> get fetchStatus {
  
  return $ApiResultStatusCopyWith<dynamic, $Res>(_self.fetchStatus, (value) {
    return _then(_self.copyWith(fetchStatus: value));
  });
}
}

// dart format on
