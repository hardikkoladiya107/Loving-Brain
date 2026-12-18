// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'behaviour_state.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$BehaviourState {

 bool get isLoading; String get childId; String get childName; int get selectedRangeDays; List<TantrumLogModel> get logs; bool get hasSufficientPatterns; String get timePatternTitle; String get timePatternBody; String get whatHelpedSummary; ApiResultStatus<dynamic> get saveStatus;
/// Create a copy of BehaviourState
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$BehaviourStateCopyWith<BehaviourState> get copyWith => _$BehaviourStateCopyWithImpl<BehaviourState>(this as BehaviourState, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as BehaviourState;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is BehaviourState&&(identical(other.isLoading, _this.isLoading) || other.isLoading == _this.isLoading)&&(identical(other.childId, _this.childId) || other.childId == _this.childId)&&(identical(other.childName, _this.childName) || other.childName == _this.childName)&&(identical(other.selectedRangeDays, _this.selectedRangeDays) || other.selectedRangeDays == _this.selectedRangeDays)&&const DeepCollectionEquality().equals(other.logs, _this.logs)&&(identical(other.hasSufficientPatterns, _this.hasSufficientPatterns) || other.hasSufficientPatterns == _this.hasSufficientPatterns)&&(identical(other.timePatternTitle, _this.timePatternTitle) || other.timePatternTitle == _this.timePatternTitle)&&(identical(other.timePatternBody, _this.timePatternBody) || other.timePatternBody == _this.timePatternBody)&&(identical(other.whatHelpedSummary, _this.whatHelpedSummary) || other.whatHelpedSummary == _this.whatHelpedSummary)&&(identical(other.saveStatus, _this.saveStatus) || other.saveStatus == _this.saveStatus));
}


@override
int get hashCode {
  final _this = this as BehaviourState;
  return Object.hash(runtimeType,_this.isLoading,_this.childId,_this.childName,_this.selectedRangeDays,const DeepCollectionEquality().hash(_this.logs),_this.hasSufficientPatterns,_this.timePatternTitle,_this.timePatternBody,_this.whatHelpedSummary,_this.saveStatus);
}

@override
String toString() {
  final _this = this as BehaviourState;
  return 'BehaviourState(isLoading: ${_this.isLoading}, childId: ${_this.childId}, childName: ${_this.childName}, selectedRangeDays: ${_this.selectedRangeDays}, logs: ${_this.logs}, hasSufficientPatterns: ${_this.hasSufficientPatterns}, timePatternTitle: ${_this.timePatternTitle}, timePatternBody: ${_this.timePatternBody}, whatHelpedSummary: ${_this.whatHelpedSummary}, saveStatus: ${_this.saveStatus})';
}


}

/// @nodoc
abstract mixin class $BehaviourStateCopyWith<$Res>  {
  factory $BehaviourStateCopyWith(BehaviourState value, $Res Function(BehaviourState) _then) = _$BehaviourStateCopyWithImpl;
@useResult
$Res call({
 bool isLoading, String childId, String childName, int selectedRangeDays, List<TantrumLogModel> logs, bool hasSufficientPatterns, String timePatternTitle, String timePatternBody, String whatHelpedSummary, ApiResultStatus<dynamic> saveStatus
});


$ApiResultStatusCopyWith<dynamic, $Res> get saveStatus;

}
/// @nodoc
class _$BehaviourStateCopyWithImpl<$Res>
    implements $BehaviourStateCopyWith<$Res> {
  _$BehaviourStateCopyWithImpl(this._self, this._then);

  final BehaviourState _self;
  final $Res Function(BehaviourState) _then;

/// Create a copy of BehaviourState
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? isLoading = null,Object? childId = null,Object? childName = null,Object? selectedRangeDays = null,Object? logs = null,Object? hasSufficientPatterns = null,Object? timePatternTitle = null,Object? timePatternBody = null,Object? whatHelpedSummary = null,Object? saveStatus = null,}) {
  return _then(BehaviourState(
isLoading: null == isLoading ? _self.isLoading : isLoading // ignore: cast_nullable_to_non_nullable
as bool,childId: null == childId ? _self.childId : childId // ignore: cast_nullable_to_non_nullable
as String,childName: null == childName ? _self.childName : childName // ignore: cast_nullable_to_non_nullable
as String,selectedRangeDays: null == selectedRangeDays ? _self.selectedRangeDays : selectedRangeDays // ignore: cast_nullable_to_non_nullable
as int,logs: null == logs ? _self.logs : logs // ignore: cast_nullable_to_non_nullable
as List<TantrumLogModel>,hasSufficientPatterns: null == hasSufficientPatterns ? _self.hasSufficientPatterns : hasSufficientPatterns // ignore: cast_nullable_to_non_nullable
as bool,timePatternTitle: null == timePatternTitle ? _self.timePatternTitle : timePatternTitle // ignore: cast_nullable_to_non_nullable
as String,timePatternBody: null == timePatternBody ? _self.timePatternBody : timePatternBody // ignore: cast_nullable_to_non_nullable
as String,whatHelpedSummary: null == whatHelpedSummary ? _self.whatHelpedSummary : whatHelpedSummary // ignore: cast_nullable_to_non_nullable
as String,saveStatus: null == saveStatus ? _self.saveStatus : saveStatus // ignore: cast_nullable_to_non_nullable
as ApiResultStatus<dynamic>,
  ));
}
/// Create a copy of BehaviourState
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$ApiResultStatusCopyWith<dynamic, $Res> get saveStatus {
  
  return $ApiResultStatusCopyWith<dynamic, $Res>(_self.saveStatus, (value) {
    return _then(_self.copyWith(saveStatus: value));
  });
}
}


/// Adds pattern-matching-related methods to [BehaviourState].
extension BehaviourStatePatterns on BehaviourState {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _BehaviourState value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _BehaviourState() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _BehaviourState value)  $default,){
final _that = this;
switch (_that) {
case _BehaviourState():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _BehaviourState value)?  $default,){
final _that = this;
switch (_that) {
case _BehaviourState() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( bool isLoading,  String childId,  String childName,  int selectedRangeDays,  List<TantrumLogModel> logs,  bool hasSufficientPatterns,  String timePatternTitle,  String timePatternBody,  String whatHelpedSummary,  ApiResultStatus<dynamic> saveStatus)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _BehaviourState() when $default != null:
return $default(_that.isLoading,_that.childId,_that.childName,_that.selectedRangeDays,_that.logs,_that.hasSufficientPatterns,_that.timePatternTitle,_that.timePatternBody,_that.whatHelpedSummary,_that.saveStatus);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( bool isLoading,  String childId,  String childName,  int selectedRangeDays,  List<TantrumLogModel> logs,  bool hasSufficientPatterns,  String timePatternTitle,  String timePatternBody,  String whatHelpedSummary,  ApiResultStatus<dynamic> saveStatus)  $default,) {final _that = this;
switch (_that) {
case _BehaviourState():
return $default(_that.isLoading,_that.childId,_that.childName,_that.selectedRangeDays,_that.logs,_that.hasSufficientPatterns,_that.timePatternTitle,_that.timePatternBody,_that.whatHelpedSummary,_that.saveStatus);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( bool isLoading,  String childId,  String childName,  int selectedRangeDays,  List<TantrumLogModel> logs,  bool hasSufficientPatterns,  String timePatternTitle,  String timePatternBody,  String whatHelpedSummary,  ApiResultStatus<dynamic> saveStatus)?  $default,) {final _that = this;
switch (_that) {
case _BehaviourState() when $default != null:
return $default(_that.isLoading,_that.childId,_that.childName,_that.selectedRangeDays,_that.logs,_that.hasSufficientPatterns,_that.timePatternTitle,_that.timePatternBody,_that.whatHelpedSummary,_that.saveStatus);case _:
  return null;

}
}

}

/// @nodoc


class _BehaviourState implements BehaviourState {
  const _BehaviourState({this.isLoading = false, this.childId = '', this.childName = 'Child', this.selectedRangeDays = 7,  List<TantrumLogModel> logs = const [], this.hasSufficientPatterns = false, this.timePatternTitle = '', this.timePatternBody = '', this.whatHelpedSummary = '', this.saveStatus = const ApiResultStatus.initial()}): _logs = logs;
  

@override@JsonKey() final  bool isLoading;
@override@JsonKey() final  String childId;
@override@JsonKey() final  String childName;
@override@JsonKey() final  int selectedRangeDays;
 final  List<TantrumLogModel> _logs;
@override@JsonKey() List<TantrumLogModel> get logs {
  if (_logs is EqualUnmodifiableListView) return _logs;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_logs);
}

@override@JsonKey() final  bool hasSufficientPatterns;
@override@JsonKey() final  String timePatternTitle;
@override@JsonKey() final  String timePatternBody;
@override@JsonKey() final  String whatHelpedSummary;
@override@JsonKey() final  ApiResultStatus<dynamic> saveStatus;

/// Create a copy of BehaviourState
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$BehaviourStateCopyWith<_BehaviourState> get copyWith => __$BehaviourStateCopyWithImpl<_BehaviourState>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _BehaviourState&&(identical(other.isLoading, isLoading) || other.isLoading == isLoading)&&(identical(other.childId, childId) || other.childId == childId)&&(identical(other.childName, childName) || other.childName == childName)&&(identical(other.selectedRangeDays, selectedRangeDays) || other.selectedRangeDays == selectedRangeDays)&&const DeepCollectionEquality().equals(other.logs, _logs)&&(identical(other.hasSufficientPatterns, hasSufficientPatterns) || other.hasSufficientPatterns == hasSufficientPatterns)&&(identical(other.timePatternTitle, timePatternTitle) || other.timePatternTitle == timePatternTitle)&&(identical(other.timePatternBody, timePatternBody) || other.timePatternBody == timePatternBody)&&(identical(other.whatHelpedSummary, whatHelpedSummary) || other.whatHelpedSummary == whatHelpedSummary)&&(identical(other.saveStatus, saveStatus) || other.saveStatus == saveStatus));
}


@override
int get hashCode {
    return Object.hash(runtimeType,isLoading,childId,childName,selectedRangeDays,const DeepCollectionEquality().hash(_logs),hasSufficientPatterns,timePatternTitle,timePatternBody,whatHelpedSummary,saveStatus);
}

@override
String toString() {
    return 'BehaviourState(isLoading: $isLoading, childId: $childId, childName: $childName, selectedRangeDays: $selectedRangeDays, logs: $logs, hasSufficientPatterns: $hasSufficientPatterns, timePatternTitle: $timePatternTitle, timePatternBody: $timePatternBody, whatHelpedSummary: $whatHelpedSummary, saveStatus: $saveStatus)';
}


}

/// @nodoc
abstract mixin class _$BehaviourStateCopyWith<$Res> implements $BehaviourStateCopyWith<$Res> {
  factory _$BehaviourStateCopyWith(_BehaviourState value, $Res Function(_BehaviourState) _then) = __$BehaviourStateCopyWithImpl;
@override @useResult
$Res call({
 bool isLoading, String childId, String childName, int selectedRangeDays, List<TantrumLogModel> logs, bool hasSufficientPatterns, String timePatternTitle, String timePatternBody, String whatHelpedSummary, ApiResultStatus<dynamic> saveStatus
});


@override $ApiResultStatusCopyWith<dynamic, $Res> get saveStatus;

}
/// @nodoc
class __$BehaviourStateCopyWithImpl<$Res>
    implements _$BehaviourStateCopyWith<$Res> {
  __$BehaviourStateCopyWithImpl(this._self, this._then);

  final _BehaviourState _self;
  final $Res Function(_BehaviourState) _then;

/// Create a copy of BehaviourState
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? isLoading = null,Object? childId = null,Object? childName = null,Object? selectedRangeDays = null,Object? logs = null,Object? hasSufficientPatterns = null,Object? timePatternTitle = null,Object? timePatternBody = null,Object? whatHelpedSummary = null,Object? saveStatus = null,}) {
  return _then(_BehaviourState(
isLoading: null == isLoading ? _self.isLoading : isLoading // ignore: cast_nullable_to_non_nullable
as bool,childId: null == childId ? _self.childId : childId // ignore: cast_nullable_to_non_nullable
as String,childName: null == childName ? _self.childName : childName // ignore: cast_nullable_to_non_nullable
as String,selectedRangeDays: null == selectedRangeDays ? _self.selectedRangeDays : selectedRangeDays // ignore: cast_nullable_to_non_nullable
as int,logs: null == logs ? _self._logs : logs // ignore: cast_nullable_to_non_nullable
as List<TantrumLogModel>,hasSufficientPatterns: null == hasSufficientPatterns ? _self.hasSufficientPatterns : hasSufficientPatterns // ignore: cast_nullable_to_non_nullable
as bool,timePatternTitle: null == timePatternTitle ? _self.timePatternTitle : timePatternTitle // ignore: cast_nullable_to_non_nullable
as String,timePatternBody: null == timePatternBody ? _self.timePatternBody : timePatternBody // ignore: cast_nullable_to_non_nullable
as String,whatHelpedSummary: null == whatHelpedSummary ? _self.whatHelpedSummary : whatHelpedSummary // ignore: cast_nullable_to_non_nullable
as String,saveStatus: null == saveStatus ? _self.saveStatus : saveStatus // ignore: cast_nullable_to_non_nullable
as ApiResultStatus<dynamic>,
  ));
}

/// Create a copy of BehaviourState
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
