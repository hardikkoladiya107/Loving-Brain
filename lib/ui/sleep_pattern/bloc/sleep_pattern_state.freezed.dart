// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'sleep_pattern_state.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$SleepPatternState {

 bool get isLoading; int get selectedToggleIndex; String get childName; double get averageSleepHours; int get consistencyScore; String get patternInsight; String get patternDetail; List<double> get dailySleepHours; bool get hasData; List<SleepLogModel> get recordedSleepLogs; int get nightsLoggedThisWeek; String get earliestBedtime; String get latestBedtime; String get bedtimeSpreadSummary; bool get offerRestTogether;
/// Create a copy of SleepPatternState
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$SleepPatternStateCopyWith<SleepPatternState> get copyWith => _$SleepPatternStateCopyWithImpl<SleepPatternState>(this as SleepPatternState, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as SleepPatternState;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is SleepPatternState&&(identical(other.isLoading, _this.isLoading) || other.isLoading == _this.isLoading)&&(identical(other.selectedToggleIndex, _this.selectedToggleIndex) || other.selectedToggleIndex == _this.selectedToggleIndex)&&(identical(other.childName, _this.childName) || other.childName == _this.childName)&&(identical(other.averageSleepHours, _this.averageSleepHours) || other.averageSleepHours == _this.averageSleepHours)&&(identical(other.consistencyScore, _this.consistencyScore) || other.consistencyScore == _this.consistencyScore)&&(identical(other.patternInsight, _this.patternInsight) || other.patternInsight == _this.patternInsight)&&(identical(other.patternDetail, _this.patternDetail) || other.patternDetail == _this.patternDetail)&&const DeepCollectionEquality().equals(other.dailySleepHours, _this.dailySleepHours)&&(identical(other.hasData, _this.hasData) || other.hasData == _this.hasData)&&const DeepCollectionEquality().equals(other.recordedSleepLogs, _this.recordedSleepLogs)&&(identical(other.nightsLoggedThisWeek, _this.nightsLoggedThisWeek) || other.nightsLoggedThisWeek == _this.nightsLoggedThisWeek)&&(identical(other.earliestBedtime, _this.earliestBedtime) || other.earliestBedtime == _this.earliestBedtime)&&(identical(other.latestBedtime, _this.latestBedtime) || other.latestBedtime == _this.latestBedtime)&&(identical(other.bedtimeSpreadSummary, _this.bedtimeSpreadSummary) || other.bedtimeSpreadSummary == _this.bedtimeSpreadSummary)&&(identical(other.offerRestTogether, _this.offerRestTogether) || other.offerRestTogether == _this.offerRestTogether));
}


@override
int get hashCode {
  final _this = this as SleepPatternState;
  return Object.hash(runtimeType,_this.isLoading,_this.selectedToggleIndex,_this.childName,_this.averageSleepHours,_this.consistencyScore,_this.patternInsight,_this.patternDetail,const DeepCollectionEquality().hash(_this.dailySleepHours),_this.hasData,const DeepCollectionEquality().hash(_this.recordedSleepLogs),_this.nightsLoggedThisWeek,_this.earliestBedtime,_this.latestBedtime,_this.bedtimeSpreadSummary,_this.offerRestTogether);
}

@override
String toString() {
  final _this = this as SleepPatternState;
  return 'SleepPatternState(isLoading: ${_this.isLoading}, selectedToggleIndex: ${_this.selectedToggleIndex}, childName: ${_this.childName}, averageSleepHours: ${_this.averageSleepHours}, consistencyScore: ${_this.consistencyScore}, patternInsight: ${_this.patternInsight}, patternDetail: ${_this.patternDetail}, dailySleepHours: ${_this.dailySleepHours}, hasData: ${_this.hasData}, recordedSleepLogs: ${_this.recordedSleepLogs}, nightsLoggedThisWeek: ${_this.nightsLoggedThisWeek}, earliestBedtime: ${_this.earliestBedtime}, latestBedtime: ${_this.latestBedtime}, bedtimeSpreadSummary: ${_this.bedtimeSpreadSummary}, offerRestTogether: ${_this.offerRestTogether})';
}


}

/// @nodoc
abstract mixin class $SleepPatternStateCopyWith<$Res>  {
  factory $SleepPatternStateCopyWith(SleepPatternState value, $Res Function(SleepPatternState) _then) = _$SleepPatternStateCopyWithImpl;
@useResult
$Res call({
 bool isLoading, int selectedToggleIndex, String childName, double averageSleepHours, int consistencyScore, String patternInsight, String patternDetail, List<double> dailySleepHours, bool hasData, List<SleepLogModel> recordedSleepLogs, int nightsLoggedThisWeek, String earliestBedtime, String latestBedtime, String bedtimeSpreadSummary, bool offerRestTogether
});




}
/// @nodoc
class _$SleepPatternStateCopyWithImpl<$Res>
    implements $SleepPatternStateCopyWith<$Res> {
  _$SleepPatternStateCopyWithImpl(this._self, this._then);

  final SleepPatternState _self;
  final $Res Function(SleepPatternState) _then;

/// Create a copy of SleepPatternState
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? isLoading = null,Object? selectedToggleIndex = null,Object? childName = null,Object? averageSleepHours = null,Object? consistencyScore = null,Object? patternInsight = null,Object? patternDetail = null,Object? dailySleepHours = null,Object? hasData = null,Object? recordedSleepLogs = null,Object? nightsLoggedThisWeek = null,Object? earliestBedtime = null,Object? latestBedtime = null,Object? bedtimeSpreadSummary = null,Object? offerRestTogether = null,}) {
  return _then(SleepPatternState(
isLoading: null == isLoading ? _self.isLoading : isLoading // ignore: cast_nullable_to_non_nullable
as bool,selectedToggleIndex: null == selectedToggleIndex ? _self.selectedToggleIndex : selectedToggleIndex // ignore: cast_nullable_to_non_nullable
as int,childName: null == childName ? _self.childName : childName // ignore: cast_nullable_to_non_nullable
as String,averageSleepHours: null == averageSleepHours ? _self.averageSleepHours : averageSleepHours // ignore: cast_nullable_to_non_nullable
as double,consistencyScore: null == consistencyScore ? _self.consistencyScore : consistencyScore // ignore: cast_nullable_to_non_nullable
as int,patternInsight: null == patternInsight ? _self.patternInsight : patternInsight // ignore: cast_nullable_to_non_nullable
as String,patternDetail: null == patternDetail ? _self.patternDetail : patternDetail // ignore: cast_nullable_to_non_nullable
as String,dailySleepHours: null == dailySleepHours ? _self.dailySleepHours : dailySleepHours // ignore: cast_nullable_to_non_nullable
as List<double>,hasData: null == hasData ? _self.hasData : hasData // ignore: cast_nullable_to_non_nullable
as bool,recordedSleepLogs: null == recordedSleepLogs ? _self.recordedSleepLogs : recordedSleepLogs // ignore: cast_nullable_to_non_nullable
as List<SleepLogModel>,nightsLoggedThisWeek: null == nightsLoggedThisWeek ? _self.nightsLoggedThisWeek : nightsLoggedThisWeek // ignore: cast_nullable_to_non_nullable
as int,earliestBedtime: null == earliestBedtime ? _self.earliestBedtime : earliestBedtime // ignore: cast_nullable_to_non_nullable
as String,latestBedtime: null == latestBedtime ? _self.latestBedtime : latestBedtime // ignore: cast_nullable_to_non_nullable
as String,bedtimeSpreadSummary: null == bedtimeSpreadSummary ? _self.bedtimeSpreadSummary : bedtimeSpreadSummary // ignore: cast_nullable_to_non_nullable
as String,offerRestTogether: null == offerRestTogether ? _self.offerRestTogether : offerRestTogether // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}

}


/// Adds pattern-matching-related methods to [SleepPatternState].
extension SleepPatternStatePatterns on SleepPatternState {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _SleepPatternState value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _SleepPatternState() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _SleepPatternState value)  $default,){
final _that = this;
switch (_that) {
case _SleepPatternState():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _SleepPatternState value)?  $default,){
final _that = this;
switch (_that) {
case _SleepPatternState() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( bool isLoading,  int selectedToggleIndex,  String childName,  double averageSleepHours,  int consistencyScore,  String patternInsight,  String patternDetail,  List<double> dailySleepHours,  bool hasData,  List<SleepLogModel> recordedSleepLogs,  int nightsLoggedThisWeek,  String earliestBedtime,  String latestBedtime,  String bedtimeSpreadSummary,  bool offerRestTogether)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _SleepPatternState() when $default != null:
return $default(_that.isLoading,_that.selectedToggleIndex,_that.childName,_that.averageSleepHours,_that.consistencyScore,_that.patternInsight,_that.patternDetail,_that.dailySleepHours,_that.hasData,_that.recordedSleepLogs,_that.nightsLoggedThisWeek,_that.earliestBedtime,_that.latestBedtime,_that.bedtimeSpreadSummary,_that.offerRestTogether);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( bool isLoading,  int selectedToggleIndex,  String childName,  double averageSleepHours,  int consistencyScore,  String patternInsight,  String patternDetail,  List<double> dailySleepHours,  bool hasData,  List<SleepLogModel> recordedSleepLogs,  int nightsLoggedThisWeek,  String earliestBedtime,  String latestBedtime,  String bedtimeSpreadSummary,  bool offerRestTogether)  $default,) {final _that = this;
switch (_that) {
case _SleepPatternState():
return $default(_that.isLoading,_that.selectedToggleIndex,_that.childName,_that.averageSleepHours,_that.consistencyScore,_that.patternInsight,_that.patternDetail,_that.dailySleepHours,_that.hasData,_that.recordedSleepLogs,_that.nightsLoggedThisWeek,_that.earliestBedtime,_that.latestBedtime,_that.bedtimeSpreadSummary,_that.offerRestTogether);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( bool isLoading,  int selectedToggleIndex,  String childName,  double averageSleepHours,  int consistencyScore,  String patternInsight,  String patternDetail,  List<double> dailySleepHours,  bool hasData,  List<SleepLogModel> recordedSleepLogs,  int nightsLoggedThisWeek,  String earliestBedtime,  String latestBedtime,  String bedtimeSpreadSummary,  bool offerRestTogether)?  $default,) {final _that = this;
switch (_that) {
case _SleepPatternState() when $default != null:
return $default(_that.isLoading,_that.selectedToggleIndex,_that.childName,_that.averageSleepHours,_that.consistencyScore,_that.patternInsight,_that.patternDetail,_that.dailySleepHours,_that.hasData,_that.recordedSleepLogs,_that.nightsLoggedThisWeek,_that.earliestBedtime,_that.latestBedtime,_that.bedtimeSpreadSummary,_that.offerRestTogether);case _:
  return null;

}
}

}

/// @nodoc


class _SleepPatternState implements SleepPatternState {
  const _SleepPatternState({this.isLoading = false, this.selectedToggleIndex = 1, this.childName = 'your child', this.averageSleepHours = 10.5, this.consistencyScore = 85, this.patternInsight = "Naps have been shorter this week.", this.patternDetail = "Four of the last five ended early, which tends to show up as harder evenings.",  List<double> dailySleepHours = const [10.0, 11.0, 9.5, 10.5, 11.2, 10.0, 10.5], this.hasData = false,  List<SleepLogModel> recordedSleepLogs = const [], this.nightsLoggedThisWeek = 0, this.earliestBedtime = '', this.latestBedtime = '', this.bedtimeSpreadSummary = '', this.offerRestTogether = false}): _dailySleepHours = dailySleepHours,_recordedSleepLogs = recordedSleepLogs;
  

@override@JsonKey() final  bool isLoading;
@override@JsonKey() final  int selectedToggleIndex;
@override@JsonKey() final  String childName;
@override@JsonKey() final  double averageSleepHours;
@override@JsonKey() final  int consistencyScore;
@override@JsonKey() final  String patternInsight;
@override@JsonKey() final  String patternDetail;
 final  List<double> _dailySleepHours;
@override@JsonKey() List<double> get dailySleepHours {
  if (_dailySleepHours is EqualUnmodifiableListView) return _dailySleepHours;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_dailySleepHours);
}

@override@JsonKey() final  bool hasData;
 final  List<SleepLogModel> _recordedSleepLogs;
@override@JsonKey() List<SleepLogModel> get recordedSleepLogs {
  if (_recordedSleepLogs is EqualUnmodifiableListView) return _recordedSleepLogs;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_recordedSleepLogs);
}

@override@JsonKey() final  int nightsLoggedThisWeek;
@override@JsonKey() final  String earliestBedtime;
@override@JsonKey() final  String latestBedtime;
@override@JsonKey() final  String bedtimeSpreadSummary;
@override@JsonKey() final  bool offerRestTogether;

/// Create a copy of SleepPatternState
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$SleepPatternStateCopyWith<_SleepPatternState> get copyWith => __$SleepPatternStateCopyWithImpl<_SleepPatternState>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _SleepPatternState&&(identical(other.isLoading, isLoading) || other.isLoading == isLoading)&&(identical(other.selectedToggleIndex, selectedToggleIndex) || other.selectedToggleIndex == selectedToggleIndex)&&(identical(other.childName, childName) || other.childName == childName)&&(identical(other.averageSleepHours, averageSleepHours) || other.averageSleepHours == averageSleepHours)&&(identical(other.consistencyScore, consistencyScore) || other.consistencyScore == consistencyScore)&&(identical(other.patternInsight, patternInsight) || other.patternInsight == patternInsight)&&(identical(other.patternDetail, patternDetail) || other.patternDetail == patternDetail)&&const DeepCollectionEquality().equals(other.dailySleepHours, _dailySleepHours)&&(identical(other.hasData, hasData) || other.hasData == hasData)&&const DeepCollectionEquality().equals(other.recordedSleepLogs, _recordedSleepLogs)&&(identical(other.nightsLoggedThisWeek, nightsLoggedThisWeek) || other.nightsLoggedThisWeek == nightsLoggedThisWeek)&&(identical(other.earliestBedtime, earliestBedtime) || other.earliestBedtime == earliestBedtime)&&(identical(other.latestBedtime, latestBedtime) || other.latestBedtime == latestBedtime)&&(identical(other.bedtimeSpreadSummary, bedtimeSpreadSummary) || other.bedtimeSpreadSummary == bedtimeSpreadSummary)&&(identical(other.offerRestTogether, offerRestTogether) || other.offerRestTogether == offerRestTogether));
}


@override
int get hashCode {
    return Object.hash(runtimeType,isLoading,selectedToggleIndex,childName,averageSleepHours,consistencyScore,patternInsight,patternDetail,const DeepCollectionEquality().hash(_dailySleepHours),hasData,const DeepCollectionEquality().hash(_recordedSleepLogs),nightsLoggedThisWeek,earliestBedtime,latestBedtime,bedtimeSpreadSummary,offerRestTogether);
}

@override
String toString() {
    return 'SleepPatternState(isLoading: $isLoading, selectedToggleIndex: $selectedToggleIndex, childName: $childName, averageSleepHours: $averageSleepHours, consistencyScore: $consistencyScore, patternInsight: $patternInsight, patternDetail: $patternDetail, dailySleepHours: $dailySleepHours, hasData: $hasData, recordedSleepLogs: $recordedSleepLogs, nightsLoggedThisWeek: $nightsLoggedThisWeek, earliestBedtime: $earliestBedtime, latestBedtime: $latestBedtime, bedtimeSpreadSummary: $bedtimeSpreadSummary, offerRestTogether: $offerRestTogether)';
}


}

/// @nodoc
abstract mixin class _$SleepPatternStateCopyWith<$Res> implements $SleepPatternStateCopyWith<$Res> {
  factory _$SleepPatternStateCopyWith(_SleepPatternState value, $Res Function(_SleepPatternState) _then) = __$SleepPatternStateCopyWithImpl;
@override @useResult
$Res call({
 bool isLoading, int selectedToggleIndex, String childName, double averageSleepHours, int consistencyScore, String patternInsight, String patternDetail, List<double> dailySleepHours, bool hasData, List<SleepLogModel> recordedSleepLogs, int nightsLoggedThisWeek, String earliestBedtime, String latestBedtime, String bedtimeSpreadSummary, bool offerRestTogether
});




}
/// @nodoc
class __$SleepPatternStateCopyWithImpl<$Res>
    implements _$SleepPatternStateCopyWith<$Res> {
  __$SleepPatternStateCopyWithImpl(this._self, this._then);

  final _SleepPatternState _self;
  final $Res Function(_SleepPatternState) _then;

/// Create a copy of SleepPatternState
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? isLoading = null,Object? selectedToggleIndex = null,Object? childName = null,Object? averageSleepHours = null,Object? consistencyScore = null,Object? patternInsight = null,Object? patternDetail = null,Object? dailySleepHours = null,Object? hasData = null,Object? recordedSleepLogs = null,Object? nightsLoggedThisWeek = null,Object? earliestBedtime = null,Object? latestBedtime = null,Object? bedtimeSpreadSummary = null,Object? offerRestTogether = null,}) {
  return _then(_SleepPatternState(
isLoading: null == isLoading ? _self.isLoading : isLoading // ignore: cast_nullable_to_non_nullable
as bool,selectedToggleIndex: null == selectedToggleIndex ? _self.selectedToggleIndex : selectedToggleIndex // ignore: cast_nullable_to_non_nullable
as int,childName: null == childName ? _self.childName : childName // ignore: cast_nullable_to_non_nullable
as String,averageSleepHours: null == averageSleepHours ? _self.averageSleepHours : averageSleepHours // ignore: cast_nullable_to_non_nullable
as double,consistencyScore: null == consistencyScore ? _self.consistencyScore : consistencyScore // ignore: cast_nullable_to_non_nullable
as int,patternInsight: null == patternInsight ? _self.patternInsight : patternInsight // ignore: cast_nullable_to_non_nullable
as String,patternDetail: null == patternDetail ? _self.patternDetail : patternDetail // ignore: cast_nullable_to_non_nullable
as String,dailySleepHours: null == dailySleepHours ? _self._dailySleepHours : dailySleepHours // ignore: cast_nullable_to_non_nullable
as List<double>,hasData: null == hasData ? _self.hasData : hasData // ignore: cast_nullable_to_non_nullable
as bool,recordedSleepLogs: null == recordedSleepLogs ? _self._recordedSleepLogs : recordedSleepLogs // ignore: cast_nullable_to_non_nullable
as List<SleepLogModel>,nightsLoggedThisWeek: null == nightsLoggedThisWeek ? _self.nightsLoggedThisWeek : nightsLoggedThisWeek // ignore: cast_nullable_to_non_nullable
as int,earliestBedtime: null == earliestBedtime ? _self.earliestBedtime : earliestBedtime // ignore: cast_nullable_to_non_nullable
as String,latestBedtime: null == latestBedtime ? _self.latestBedtime : latestBedtime // ignore: cast_nullable_to_non_nullable
as String,bedtimeSpreadSummary: null == bedtimeSpreadSummary ? _self.bedtimeSpreadSummary : bedtimeSpreadSummary // ignore: cast_nullable_to_non_nullable
as String,offerRestTogether: null == offerRestTogether ? _self.offerRestTogether : offerRestTogether // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}


}

// dart format on
