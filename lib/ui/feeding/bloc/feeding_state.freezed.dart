// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'feeding_state.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$FeedingState {

 bool get isLoading; String get childId; String get childName; int? get childAgeMonths; List<FeedingLogModel> get logs; DateTime? get selectedHistoryDate; int get weeklyBreastfeeds; int get weeklyBottles; int get weeklyMealsSnacks; ApiResultStatus<dynamic> get saveStatus;
/// Create a copy of FeedingState
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$FeedingStateCopyWith<FeedingState> get copyWith => _$FeedingStateCopyWithImpl<FeedingState>(this as FeedingState, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as FeedingState;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is FeedingState&&(identical(other.isLoading, _this.isLoading) || other.isLoading == _this.isLoading)&&(identical(other.childId, _this.childId) || other.childId == _this.childId)&&(identical(other.childName, _this.childName) || other.childName == _this.childName)&&(identical(other.childAgeMonths, _this.childAgeMonths) || other.childAgeMonths == _this.childAgeMonths)&&const DeepCollectionEquality().equals(other.logs, _this.logs)&&(identical(other.selectedHistoryDate, _this.selectedHistoryDate) || other.selectedHistoryDate == _this.selectedHistoryDate)&&(identical(other.weeklyBreastfeeds, _this.weeklyBreastfeeds) || other.weeklyBreastfeeds == _this.weeklyBreastfeeds)&&(identical(other.weeklyBottles, _this.weeklyBottles) || other.weeklyBottles == _this.weeklyBottles)&&(identical(other.weeklyMealsSnacks, _this.weeklyMealsSnacks) || other.weeklyMealsSnacks == _this.weeklyMealsSnacks)&&(identical(other.saveStatus, _this.saveStatus) || other.saveStatus == _this.saveStatus));
}


@override
int get hashCode {
  final _this = this as FeedingState;
  return Object.hash(runtimeType,_this.isLoading,_this.childId,_this.childName,_this.childAgeMonths,const DeepCollectionEquality().hash(_this.logs),_this.selectedHistoryDate,_this.weeklyBreastfeeds,_this.weeklyBottles,_this.weeklyMealsSnacks,_this.saveStatus);
}

@override
String toString() {
  final _this = this as FeedingState;
  return 'FeedingState(isLoading: ${_this.isLoading}, childId: ${_this.childId}, childName: ${_this.childName}, childAgeMonths: ${_this.childAgeMonths}, logs: ${_this.logs}, selectedHistoryDate: ${_this.selectedHistoryDate}, weeklyBreastfeeds: ${_this.weeklyBreastfeeds}, weeklyBottles: ${_this.weeklyBottles}, weeklyMealsSnacks: ${_this.weeklyMealsSnacks}, saveStatus: ${_this.saveStatus})';
}


}

/// @nodoc
abstract mixin class $FeedingStateCopyWith<$Res>  {
  factory $FeedingStateCopyWith(FeedingState value, $Res Function(FeedingState) _then) = _$FeedingStateCopyWithImpl;
@useResult
$Res call({
 bool isLoading, String childId, String childName, int? childAgeMonths, List<FeedingLogModel> logs, DateTime? selectedHistoryDate, int weeklyBreastfeeds, int weeklyBottles, int weeklyMealsSnacks, ApiResultStatus<dynamic> saveStatus
});


$ApiResultStatusCopyWith<dynamic, $Res> get saveStatus;

}
/// @nodoc
class _$FeedingStateCopyWithImpl<$Res>
    implements $FeedingStateCopyWith<$Res> {
  _$FeedingStateCopyWithImpl(this._self, this._then);

  final FeedingState _self;
  final $Res Function(FeedingState) _then;

/// Create a copy of FeedingState
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? isLoading = null,Object? childId = null,Object? childName = null,Object? childAgeMonths = freezed,Object? logs = null,Object? selectedHistoryDate = freezed,Object? weeklyBreastfeeds = null,Object? weeklyBottles = null,Object? weeklyMealsSnacks = null,Object? saveStatus = null,}) {
  return _then(FeedingState(
isLoading: null == isLoading ? _self.isLoading : isLoading // ignore: cast_nullable_to_non_nullable
as bool,childId: null == childId ? _self.childId : childId // ignore: cast_nullable_to_non_nullable
as String,childName: null == childName ? _self.childName : childName // ignore: cast_nullable_to_non_nullable
as String,childAgeMonths: freezed == childAgeMonths ? _self.childAgeMonths : childAgeMonths // ignore: cast_nullable_to_non_nullable
as int?,logs: null == logs ? _self.logs : logs // ignore: cast_nullable_to_non_nullable
as List<FeedingLogModel>,selectedHistoryDate: freezed == selectedHistoryDate ? _self.selectedHistoryDate : selectedHistoryDate // ignore: cast_nullable_to_non_nullable
as DateTime?,weeklyBreastfeeds: null == weeklyBreastfeeds ? _self.weeklyBreastfeeds : weeklyBreastfeeds // ignore: cast_nullable_to_non_nullable
as int,weeklyBottles: null == weeklyBottles ? _self.weeklyBottles : weeklyBottles // ignore: cast_nullable_to_non_nullable
as int,weeklyMealsSnacks: null == weeklyMealsSnacks ? _self.weeklyMealsSnacks : weeklyMealsSnacks // ignore: cast_nullable_to_non_nullable
as int,saveStatus: null == saveStatus ? _self.saveStatus : saveStatus // ignore: cast_nullable_to_non_nullable
as ApiResultStatus<dynamic>,
  ));
}
/// Create a copy of FeedingState
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$ApiResultStatusCopyWith<dynamic, $Res> get saveStatus {
  
  return $ApiResultStatusCopyWith<dynamic, $Res>(_self.saveStatus, (value) {
    return _then(_self.copyWith(saveStatus: value));
  });
}
}


/// Adds pattern-matching-related methods to [FeedingState].
extension FeedingStatePatterns on FeedingState {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _FeedingState value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _FeedingState() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _FeedingState value)  $default,){
final _that = this;
switch (_that) {
case _FeedingState():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _FeedingState value)?  $default,){
final _that = this;
switch (_that) {
case _FeedingState() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( bool isLoading,  String childId,  String childName,  int? childAgeMonths,  List<FeedingLogModel> logs,  DateTime? selectedHistoryDate,  int weeklyBreastfeeds,  int weeklyBottles,  int weeklyMealsSnacks,  ApiResultStatus<dynamic> saveStatus)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _FeedingState() when $default != null:
return $default(_that.isLoading,_that.childId,_that.childName,_that.childAgeMonths,_that.logs,_that.selectedHistoryDate,_that.weeklyBreastfeeds,_that.weeklyBottles,_that.weeklyMealsSnacks,_that.saveStatus);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( bool isLoading,  String childId,  String childName,  int? childAgeMonths,  List<FeedingLogModel> logs,  DateTime? selectedHistoryDate,  int weeklyBreastfeeds,  int weeklyBottles,  int weeklyMealsSnacks,  ApiResultStatus<dynamic> saveStatus)  $default,) {final _that = this;
switch (_that) {
case _FeedingState():
return $default(_that.isLoading,_that.childId,_that.childName,_that.childAgeMonths,_that.logs,_that.selectedHistoryDate,_that.weeklyBreastfeeds,_that.weeklyBottles,_that.weeklyMealsSnacks,_that.saveStatus);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( bool isLoading,  String childId,  String childName,  int? childAgeMonths,  List<FeedingLogModel> logs,  DateTime? selectedHistoryDate,  int weeklyBreastfeeds,  int weeklyBottles,  int weeklyMealsSnacks,  ApiResultStatus<dynamic> saveStatus)?  $default,) {final _that = this;
switch (_that) {
case _FeedingState() when $default != null:
return $default(_that.isLoading,_that.childId,_that.childName,_that.childAgeMonths,_that.logs,_that.selectedHistoryDate,_that.weeklyBreastfeeds,_that.weeklyBottles,_that.weeklyMealsSnacks,_that.saveStatus);case _:
  return null;

}
}

}

/// @nodoc


class _FeedingState implements FeedingState {
  const _FeedingState({this.isLoading = false, this.childId = '', this.childName = 'Child', this.childAgeMonths = null,  List<FeedingLogModel> logs = const [], this.selectedHistoryDate = null, this.weeklyBreastfeeds = 0, this.weeklyBottles = 0, this.weeklyMealsSnacks = 0, this.saveStatus = const ApiResultStatus.initial()}): _logs = logs;
  

@override@JsonKey() final  bool isLoading;
@override@JsonKey() final  String childId;
@override@JsonKey() final  String childName;
@override@JsonKey() final  int? childAgeMonths;
 final  List<FeedingLogModel> _logs;
@override@JsonKey() List<FeedingLogModel> get logs {
  if (_logs is EqualUnmodifiableListView) return _logs;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_logs);
}

@override@JsonKey() final  DateTime? selectedHistoryDate;
@override@JsonKey() final  int weeklyBreastfeeds;
@override@JsonKey() final  int weeklyBottles;
@override@JsonKey() final  int weeklyMealsSnacks;
@override@JsonKey() final  ApiResultStatus<dynamic> saveStatus;

/// Create a copy of FeedingState
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$FeedingStateCopyWith<_FeedingState> get copyWith => __$FeedingStateCopyWithImpl<_FeedingState>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _FeedingState&&(identical(other.isLoading, isLoading) || other.isLoading == isLoading)&&(identical(other.childId, childId) || other.childId == childId)&&(identical(other.childName, childName) || other.childName == childName)&&(identical(other.childAgeMonths, childAgeMonths) || other.childAgeMonths == childAgeMonths)&&const DeepCollectionEquality().equals(other.logs, _logs)&&(identical(other.selectedHistoryDate, selectedHistoryDate) || other.selectedHistoryDate == selectedHistoryDate)&&(identical(other.weeklyBreastfeeds, weeklyBreastfeeds) || other.weeklyBreastfeeds == weeklyBreastfeeds)&&(identical(other.weeklyBottles, weeklyBottles) || other.weeklyBottles == weeklyBottles)&&(identical(other.weeklyMealsSnacks, weeklyMealsSnacks) || other.weeklyMealsSnacks == weeklyMealsSnacks)&&(identical(other.saveStatus, saveStatus) || other.saveStatus == saveStatus));
}


@override
int get hashCode {
    return Object.hash(runtimeType,isLoading,childId,childName,childAgeMonths,const DeepCollectionEquality().hash(_logs),selectedHistoryDate,weeklyBreastfeeds,weeklyBottles,weeklyMealsSnacks,saveStatus);
}

@override
String toString() {
    return 'FeedingState(isLoading: $isLoading, childId: $childId, childName: $childName, childAgeMonths: $childAgeMonths, logs: $logs, selectedHistoryDate: $selectedHistoryDate, weeklyBreastfeeds: $weeklyBreastfeeds, weeklyBottles: $weeklyBottles, weeklyMealsSnacks: $weeklyMealsSnacks, saveStatus: $saveStatus)';
}


}

/// @nodoc
abstract mixin class _$FeedingStateCopyWith<$Res> implements $FeedingStateCopyWith<$Res> {
  factory _$FeedingStateCopyWith(_FeedingState value, $Res Function(_FeedingState) _then) = __$FeedingStateCopyWithImpl;
@override @useResult
$Res call({
 bool isLoading, String childId, String childName, int? childAgeMonths, List<FeedingLogModel> logs, DateTime? selectedHistoryDate, int weeklyBreastfeeds, int weeklyBottles, int weeklyMealsSnacks, ApiResultStatus<dynamic> saveStatus
});


@override $ApiResultStatusCopyWith<dynamic, $Res> get saveStatus;

}
/// @nodoc
class __$FeedingStateCopyWithImpl<$Res>
    implements _$FeedingStateCopyWith<$Res> {
  __$FeedingStateCopyWithImpl(this._self, this._then);

  final _FeedingState _self;
  final $Res Function(_FeedingState) _then;

/// Create a copy of FeedingState
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? isLoading = null,Object? childId = null,Object? childName = null,Object? childAgeMonths = freezed,Object? logs = null,Object? selectedHistoryDate = freezed,Object? weeklyBreastfeeds = null,Object? weeklyBottles = null,Object? weeklyMealsSnacks = null,Object? saveStatus = null,}) {
  return _then(_FeedingState(
isLoading: null == isLoading ? _self.isLoading : isLoading // ignore: cast_nullable_to_non_nullable
as bool,childId: null == childId ? _self.childId : childId // ignore: cast_nullable_to_non_nullable
as String,childName: null == childName ? _self.childName : childName // ignore: cast_nullable_to_non_nullable
as String,childAgeMonths: freezed == childAgeMonths ? _self.childAgeMonths : childAgeMonths // ignore: cast_nullable_to_non_nullable
as int?,logs: null == logs ? _self._logs : logs // ignore: cast_nullable_to_non_nullable
as List<FeedingLogModel>,selectedHistoryDate: freezed == selectedHistoryDate ? _self.selectedHistoryDate : selectedHistoryDate // ignore: cast_nullable_to_non_nullable
as DateTime?,weeklyBreastfeeds: null == weeklyBreastfeeds ? _self.weeklyBreastfeeds : weeklyBreastfeeds // ignore: cast_nullable_to_non_nullable
as int,weeklyBottles: null == weeklyBottles ? _self.weeklyBottles : weeklyBottles // ignore: cast_nullable_to_non_nullable
as int,weeklyMealsSnacks: null == weeklyMealsSnacks ? _self.weeklyMealsSnacks : weeklyMealsSnacks // ignore: cast_nullable_to_non_nullable
as int,saveStatus: null == saveStatus ? _self.saveStatus : saveStatus // ignore: cast_nullable_to_non_nullable
as ApiResultStatus<dynamic>,
  ));
}

/// Create a copy of FeedingState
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
