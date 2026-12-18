// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'little_milestones_state.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$LittleMilestonesState {

 bool get isLoading; String get childId; String get childName; int? get ageMonths; String get ageSubtitle; String get selectedDomain; List<MilestoneDefinition> get prompts; Map<String, MilestoneObservationModel> get observations; List<MilestoneModel> get savedMemories; ApiResultStatus<dynamic> get saveStatus;
/// Create a copy of LittleMilestonesState
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$LittleMilestonesStateCopyWith<LittleMilestonesState> get copyWith => _$LittleMilestonesStateCopyWithImpl<LittleMilestonesState>(this as LittleMilestonesState, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as LittleMilestonesState;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is LittleMilestonesState&&(identical(other.isLoading, _this.isLoading) || other.isLoading == _this.isLoading)&&(identical(other.childId, _this.childId) || other.childId == _this.childId)&&(identical(other.childName, _this.childName) || other.childName == _this.childName)&&(identical(other.ageMonths, _this.ageMonths) || other.ageMonths == _this.ageMonths)&&(identical(other.ageSubtitle, _this.ageSubtitle) || other.ageSubtitle == _this.ageSubtitle)&&(identical(other.selectedDomain, _this.selectedDomain) || other.selectedDomain == _this.selectedDomain)&&const DeepCollectionEquality().equals(other.prompts, _this.prompts)&&const DeepCollectionEquality().equals(other.observations, _this.observations)&&const DeepCollectionEquality().equals(other.savedMemories, _this.savedMemories)&&(identical(other.saveStatus, _this.saveStatus) || other.saveStatus == _this.saveStatus));
}


@override
int get hashCode {
  final _this = this as LittleMilestonesState;
  return Object.hash(runtimeType,_this.isLoading,_this.childId,_this.childName,_this.ageMonths,_this.ageSubtitle,_this.selectedDomain,const DeepCollectionEquality().hash(_this.prompts),const DeepCollectionEquality().hash(_this.observations),const DeepCollectionEquality().hash(_this.savedMemories),_this.saveStatus);
}

@override
String toString() {
  final _this = this as LittleMilestonesState;
  return 'LittleMilestonesState(isLoading: ${_this.isLoading}, childId: ${_this.childId}, childName: ${_this.childName}, ageMonths: ${_this.ageMonths}, ageSubtitle: ${_this.ageSubtitle}, selectedDomain: ${_this.selectedDomain}, prompts: ${_this.prompts}, observations: ${_this.observations}, savedMemories: ${_this.savedMemories}, saveStatus: ${_this.saveStatus})';
}


}

/// @nodoc
abstract mixin class $LittleMilestonesStateCopyWith<$Res>  {
  factory $LittleMilestonesStateCopyWith(LittleMilestonesState value, $Res Function(LittleMilestonesState) _then) = _$LittleMilestonesStateCopyWithImpl;
@useResult
$Res call({
 bool isLoading, String childId, String childName, int? ageMonths, String ageSubtitle, String selectedDomain, List<MilestoneDefinition> prompts, Map<String, MilestoneObservationModel> observations, List<MilestoneModel> savedMemories, ApiResultStatus<dynamic> saveStatus
});


$ApiResultStatusCopyWith<dynamic, $Res> get saveStatus;

}
/// @nodoc
class _$LittleMilestonesStateCopyWithImpl<$Res>
    implements $LittleMilestonesStateCopyWith<$Res> {
  _$LittleMilestonesStateCopyWithImpl(this._self, this._then);

  final LittleMilestonesState _self;
  final $Res Function(LittleMilestonesState) _then;

/// Create a copy of LittleMilestonesState
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? isLoading = null,Object? childId = null,Object? childName = null,Object? ageMonths = freezed,Object? ageSubtitle = null,Object? selectedDomain = null,Object? prompts = null,Object? observations = null,Object? savedMemories = null,Object? saveStatus = null,}) {
  return _then(LittleMilestonesState(
isLoading: null == isLoading ? _self.isLoading : isLoading // ignore: cast_nullable_to_non_nullable
as bool,childId: null == childId ? _self.childId : childId // ignore: cast_nullable_to_non_nullable
as String,childName: null == childName ? _self.childName : childName // ignore: cast_nullable_to_non_nullable
as String,ageMonths: freezed == ageMonths ? _self.ageMonths : ageMonths // ignore: cast_nullable_to_non_nullable
as int?,ageSubtitle: null == ageSubtitle ? _self.ageSubtitle : ageSubtitle // ignore: cast_nullable_to_non_nullable
as String,selectedDomain: null == selectedDomain ? _self.selectedDomain : selectedDomain // ignore: cast_nullable_to_non_nullable
as String,prompts: null == prompts ? _self.prompts : prompts // ignore: cast_nullable_to_non_nullable
as List<MilestoneDefinition>,observations: null == observations ? _self.observations : observations // ignore: cast_nullable_to_non_nullable
as Map<String, MilestoneObservationModel>,savedMemories: null == savedMemories ? _self.savedMemories : savedMemories // ignore: cast_nullable_to_non_nullable
as List<MilestoneModel>,saveStatus: null == saveStatus ? _self.saveStatus : saveStatus // ignore: cast_nullable_to_non_nullable
as ApiResultStatus<dynamic>,
  ));
}
/// Create a copy of LittleMilestonesState
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$ApiResultStatusCopyWith<dynamic, $Res> get saveStatus {
  
  return $ApiResultStatusCopyWith<dynamic, $Res>(_self.saveStatus, (value) {
    return _then(_self.copyWith(saveStatus: value));
  });
}
}


/// Adds pattern-matching-related methods to [LittleMilestonesState].
extension LittleMilestonesStatePatterns on LittleMilestonesState {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _LittleMilestonesState value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _LittleMilestonesState() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _LittleMilestonesState value)  $default,){
final _that = this;
switch (_that) {
case _LittleMilestonesState():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _LittleMilestonesState value)?  $default,){
final _that = this;
switch (_that) {
case _LittleMilestonesState() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( bool isLoading,  String childId,  String childName,  int? ageMonths,  String ageSubtitle,  String selectedDomain,  List<MilestoneDefinition> prompts,  Map<String, MilestoneObservationModel> observations,  List<MilestoneModel> savedMemories,  ApiResultStatus<dynamic> saveStatus)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _LittleMilestonesState() when $default != null:
return $default(_that.isLoading,_that.childId,_that.childName,_that.ageMonths,_that.ageSubtitle,_that.selectedDomain,_that.prompts,_that.observations,_that.savedMemories,_that.saveStatus);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( bool isLoading,  String childId,  String childName,  int? ageMonths,  String ageSubtitle,  String selectedDomain,  List<MilestoneDefinition> prompts,  Map<String, MilestoneObservationModel> observations,  List<MilestoneModel> savedMemories,  ApiResultStatus<dynamic> saveStatus)  $default,) {final _that = this;
switch (_that) {
case _LittleMilestonesState():
return $default(_that.isLoading,_that.childId,_that.childName,_that.ageMonths,_that.ageSubtitle,_that.selectedDomain,_that.prompts,_that.observations,_that.savedMemories,_that.saveStatus);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( bool isLoading,  String childId,  String childName,  int? ageMonths,  String ageSubtitle,  String selectedDomain,  List<MilestoneDefinition> prompts,  Map<String, MilestoneObservationModel> observations,  List<MilestoneModel> savedMemories,  ApiResultStatus<dynamic> saveStatus)?  $default,) {final _that = this;
switch (_that) {
case _LittleMilestonesState() when $default != null:
return $default(_that.isLoading,_that.childId,_that.childName,_that.ageMonths,_that.ageSubtitle,_that.selectedDomain,_that.prompts,_that.observations,_that.savedMemories,_that.saveStatus);case _:
  return null;

}
}

}

/// @nodoc


class _LittleMilestonesState implements LittleMilestonesState {
  const _LittleMilestonesState({this.isLoading = false, this.childId = '', this.childName = 'your child', this.ageMonths = null, this.ageSubtitle = '', this.selectedDomain = 'All',  List<MilestoneDefinition> prompts = const [],  Map<String, MilestoneObservationModel> observations = const {},  List<MilestoneModel> savedMemories = const [], this.saveStatus = const ApiResultStatus.initial()}): _prompts = prompts,_observations = observations,_savedMemories = savedMemories;
  

@override@JsonKey() final  bool isLoading;
@override@JsonKey() final  String childId;
@override@JsonKey() final  String childName;
@override@JsonKey() final  int? ageMonths;
@override@JsonKey() final  String ageSubtitle;
@override@JsonKey() final  String selectedDomain;
 final  List<MilestoneDefinition> _prompts;
@override@JsonKey() List<MilestoneDefinition> get prompts {
  if (_prompts is EqualUnmodifiableListView) return _prompts;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_prompts);
}

 final  Map<String, MilestoneObservationModel> _observations;
@override@JsonKey() Map<String, MilestoneObservationModel> get observations {
  if (_observations is EqualUnmodifiableMapView) return _observations;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableMapView(_observations);
}

 final  List<MilestoneModel> _savedMemories;
@override@JsonKey() List<MilestoneModel> get savedMemories {
  if (_savedMemories is EqualUnmodifiableListView) return _savedMemories;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_savedMemories);
}

@override@JsonKey() final  ApiResultStatus<dynamic> saveStatus;

/// Create a copy of LittleMilestonesState
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$LittleMilestonesStateCopyWith<_LittleMilestonesState> get copyWith => __$LittleMilestonesStateCopyWithImpl<_LittleMilestonesState>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _LittleMilestonesState&&(identical(other.isLoading, isLoading) || other.isLoading == isLoading)&&(identical(other.childId, childId) || other.childId == childId)&&(identical(other.childName, childName) || other.childName == childName)&&(identical(other.ageMonths, ageMonths) || other.ageMonths == ageMonths)&&(identical(other.ageSubtitle, ageSubtitle) || other.ageSubtitle == ageSubtitle)&&(identical(other.selectedDomain, selectedDomain) || other.selectedDomain == selectedDomain)&&const DeepCollectionEquality().equals(other.prompts, _prompts)&&const DeepCollectionEquality().equals(other.observations, _observations)&&const DeepCollectionEquality().equals(other.savedMemories, _savedMemories)&&(identical(other.saveStatus, saveStatus) || other.saveStatus == saveStatus));
}


@override
int get hashCode {
    return Object.hash(runtimeType,isLoading,childId,childName,ageMonths,ageSubtitle,selectedDomain,const DeepCollectionEquality().hash(_prompts),const DeepCollectionEquality().hash(_observations),const DeepCollectionEquality().hash(_savedMemories),saveStatus);
}

@override
String toString() {
    return 'LittleMilestonesState(isLoading: $isLoading, childId: $childId, childName: $childName, ageMonths: $ageMonths, ageSubtitle: $ageSubtitle, selectedDomain: $selectedDomain, prompts: $prompts, observations: $observations, savedMemories: $savedMemories, saveStatus: $saveStatus)';
}


}

/// @nodoc
abstract mixin class _$LittleMilestonesStateCopyWith<$Res> implements $LittleMilestonesStateCopyWith<$Res> {
  factory _$LittleMilestonesStateCopyWith(_LittleMilestonesState value, $Res Function(_LittleMilestonesState) _then) = __$LittleMilestonesStateCopyWithImpl;
@override @useResult
$Res call({
 bool isLoading, String childId, String childName, int? ageMonths, String ageSubtitle, String selectedDomain, List<MilestoneDefinition> prompts, Map<String, MilestoneObservationModel> observations, List<MilestoneModel> savedMemories, ApiResultStatus<dynamic> saveStatus
});


@override $ApiResultStatusCopyWith<dynamic, $Res> get saveStatus;

}
/// @nodoc
class __$LittleMilestonesStateCopyWithImpl<$Res>
    implements _$LittleMilestonesStateCopyWith<$Res> {
  __$LittleMilestonesStateCopyWithImpl(this._self, this._then);

  final _LittleMilestonesState _self;
  final $Res Function(_LittleMilestonesState) _then;

/// Create a copy of LittleMilestonesState
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? isLoading = null,Object? childId = null,Object? childName = null,Object? ageMonths = freezed,Object? ageSubtitle = null,Object? selectedDomain = null,Object? prompts = null,Object? observations = null,Object? savedMemories = null,Object? saveStatus = null,}) {
  return _then(_LittleMilestonesState(
isLoading: null == isLoading ? _self.isLoading : isLoading // ignore: cast_nullable_to_non_nullable
as bool,childId: null == childId ? _self.childId : childId // ignore: cast_nullable_to_non_nullable
as String,childName: null == childName ? _self.childName : childName // ignore: cast_nullable_to_non_nullable
as String,ageMonths: freezed == ageMonths ? _self.ageMonths : ageMonths // ignore: cast_nullable_to_non_nullable
as int?,ageSubtitle: null == ageSubtitle ? _self.ageSubtitle : ageSubtitle // ignore: cast_nullable_to_non_nullable
as String,selectedDomain: null == selectedDomain ? _self.selectedDomain : selectedDomain // ignore: cast_nullable_to_non_nullable
as String,prompts: null == prompts ? _self._prompts : prompts // ignore: cast_nullable_to_non_nullable
as List<MilestoneDefinition>,observations: null == observations ? _self._observations : observations // ignore: cast_nullable_to_non_nullable
as Map<String, MilestoneObservationModel>,savedMemories: null == savedMemories ? _self._savedMemories : savedMemories // ignore: cast_nullable_to_non_nullable
as List<MilestoneModel>,saveStatus: null == saveStatus ? _self.saveStatus : saveStatus // ignore: cast_nullable_to_non_nullable
as ApiResultStatus<dynamic>,
  ));
}

/// Create a copy of LittleMilestonesState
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
