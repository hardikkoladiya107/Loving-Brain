// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'ask_expert_state.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$AskExpertState {

 int get selectedTabIndex; ExpertTopic get selectedTopic; String get searchQuery; List<ExpertAnswerItem> get allAnswers; List<ExpertQuestionItem> get myQuestions; Set<String> get savedAnswerIds; Set<String> get helpfulAnswerIds; int get remainingMonthlyQuestions; MembershipConfig get config; ApiResultStatus<dynamic> get loadStatus; ApiResultStatus<dynamic> get submitStatus;
/// Create a copy of AskExpertState
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$AskExpertStateCopyWith<AskExpertState> get copyWith => _$AskExpertStateCopyWithImpl<AskExpertState>(this as AskExpertState, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as AskExpertState;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is AskExpertState&&(identical(other.selectedTabIndex, _this.selectedTabIndex) || other.selectedTabIndex == _this.selectedTabIndex)&&(identical(other.selectedTopic, _this.selectedTopic) || other.selectedTopic == _this.selectedTopic)&&(identical(other.searchQuery, _this.searchQuery) || other.searchQuery == _this.searchQuery)&&const DeepCollectionEquality().equals(other.allAnswers, _this.allAnswers)&&const DeepCollectionEquality().equals(other.myQuestions, _this.myQuestions)&&const DeepCollectionEquality().equals(other.savedAnswerIds, _this.savedAnswerIds)&&const DeepCollectionEquality().equals(other.helpfulAnswerIds, _this.helpfulAnswerIds)&&(identical(other.remainingMonthlyQuestions, _this.remainingMonthlyQuestions) || other.remainingMonthlyQuestions == _this.remainingMonthlyQuestions)&&(identical(other.config, _this.config) || other.config == _this.config)&&(identical(other.loadStatus, _this.loadStatus) || other.loadStatus == _this.loadStatus)&&(identical(other.submitStatus, _this.submitStatus) || other.submitStatus == _this.submitStatus));
}


@override
int get hashCode {
  final _this = this as AskExpertState;
  return Object.hash(runtimeType,_this.selectedTabIndex,_this.selectedTopic,_this.searchQuery,const DeepCollectionEquality().hash(_this.allAnswers),const DeepCollectionEquality().hash(_this.myQuestions),const DeepCollectionEquality().hash(_this.savedAnswerIds),const DeepCollectionEquality().hash(_this.helpfulAnswerIds),_this.remainingMonthlyQuestions,_this.config,_this.loadStatus,_this.submitStatus);
}

@override
String toString() {
  final _this = this as AskExpertState;
  return 'AskExpertState(selectedTabIndex: ${_this.selectedTabIndex}, selectedTopic: ${_this.selectedTopic}, searchQuery: ${_this.searchQuery}, allAnswers: ${_this.allAnswers}, myQuestions: ${_this.myQuestions}, savedAnswerIds: ${_this.savedAnswerIds}, helpfulAnswerIds: ${_this.helpfulAnswerIds}, remainingMonthlyQuestions: ${_this.remainingMonthlyQuestions}, config: ${_this.config}, loadStatus: ${_this.loadStatus}, submitStatus: ${_this.submitStatus})';
}


}

/// @nodoc
abstract mixin class $AskExpertStateCopyWith<$Res>  {
  factory $AskExpertStateCopyWith(AskExpertState value, $Res Function(AskExpertState) _then) = _$AskExpertStateCopyWithImpl;
@useResult
$Res call({
 int selectedTabIndex, ExpertTopic selectedTopic, String searchQuery, List<ExpertAnswerItem> allAnswers, List<ExpertQuestionItem> myQuestions, Set<String> savedAnswerIds, Set<String> helpfulAnswerIds, int remainingMonthlyQuestions, MembershipConfig config, ApiResultStatus<dynamic> loadStatus, ApiResultStatus<dynamic> submitStatus
});


$ApiResultStatusCopyWith<dynamic, $Res> get loadStatus;$ApiResultStatusCopyWith<dynamic, $Res> get submitStatus;

}
/// @nodoc
class _$AskExpertStateCopyWithImpl<$Res>
    implements $AskExpertStateCopyWith<$Res> {
  _$AskExpertStateCopyWithImpl(this._self, this._then);

  final AskExpertState _self;
  final $Res Function(AskExpertState) _then;

/// Create a copy of AskExpertState
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? selectedTabIndex = null,Object? selectedTopic = null,Object? searchQuery = null,Object? allAnswers = null,Object? myQuestions = null,Object? savedAnswerIds = null,Object? helpfulAnswerIds = null,Object? remainingMonthlyQuestions = null,Object? config = null,Object? loadStatus = null,Object? submitStatus = null,}) {
  return _then(AskExpertState(
selectedTabIndex: null == selectedTabIndex ? _self.selectedTabIndex : selectedTabIndex // ignore: cast_nullable_to_non_nullable
as int,selectedTopic: null == selectedTopic ? _self.selectedTopic : selectedTopic // ignore: cast_nullable_to_non_nullable
as ExpertTopic,searchQuery: null == searchQuery ? _self.searchQuery : searchQuery // ignore: cast_nullable_to_non_nullable
as String,allAnswers: null == allAnswers ? _self.allAnswers : allAnswers // ignore: cast_nullable_to_non_nullable
as List<ExpertAnswerItem>,myQuestions: null == myQuestions ? _self.myQuestions : myQuestions // ignore: cast_nullable_to_non_nullable
as List<ExpertQuestionItem>,savedAnswerIds: null == savedAnswerIds ? _self.savedAnswerIds : savedAnswerIds // ignore: cast_nullable_to_non_nullable
as Set<String>,helpfulAnswerIds: null == helpfulAnswerIds ? _self.helpfulAnswerIds : helpfulAnswerIds // ignore: cast_nullable_to_non_nullable
as Set<String>,remainingMonthlyQuestions: null == remainingMonthlyQuestions ? _self.remainingMonthlyQuestions : remainingMonthlyQuestions // ignore: cast_nullable_to_non_nullable
as int,config: null == config ? _self.config : config // ignore: cast_nullable_to_non_nullable
as MembershipConfig,loadStatus: null == loadStatus ? _self.loadStatus : loadStatus // ignore: cast_nullable_to_non_nullable
as ApiResultStatus<dynamic>,submitStatus: null == submitStatus ? _self.submitStatus : submitStatus // ignore: cast_nullable_to_non_nullable
as ApiResultStatus<dynamic>,
  ));
}
/// Create a copy of AskExpertState
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$ApiResultStatusCopyWith<dynamic, $Res> get loadStatus {
  
  return $ApiResultStatusCopyWith<dynamic, $Res>(_self.loadStatus, (value) {
    return _then(_self.copyWith(loadStatus: value));
  });
}/// Create a copy of AskExpertState
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$ApiResultStatusCopyWith<dynamic, $Res> get submitStatus {
  
  return $ApiResultStatusCopyWith<dynamic, $Res>(_self.submitStatus, (value) {
    return _then(_self.copyWith(submitStatus: value));
  });
}
}


/// Adds pattern-matching-related methods to [AskExpertState].
extension AskExpertStatePatterns on AskExpertState {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _AskExpertState value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _AskExpertState() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _AskExpertState value)  $default,){
final _that = this;
switch (_that) {
case _AskExpertState():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _AskExpertState value)?  $default,){
final _that = this;
switch (_that) {
case _AskExpertState() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( int selectedTabIndex,  ExpertTopic selectedTopic,  String searchQuery,  List<ExpertAnswerItem> allAnswers,  List<ExpertQuestionItem> myQuestions,  Set<String> savedAnswerIds,  Set<String> helpfulAnswerIds,  int remainingMonthlyQuestions,  MembershipConfig config,  ApiResultStatus<dynamic> loadStatus,  ApiResultStatus<dynamic> submitStatus)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _AskExpertState() when $default != null:
return $default(_that.selectedTabIndex,_that.selectedTopic,_that.searchQuery,_that.allAnswers,_that.myQuestions,_that.savedAnswerIds,_that.helpfulAnswerIds,_that.remainingMonthlyQuestions,_that.config,_that.loadStatus,_that.submitStatus);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( int selectedTabIndex,  ExpertTopic selectedTopic,  String searchQuery,  List<ExpertAnswerItem> allAnswers,  List<ExpertQuestionItem> myQuestions,  Set<String> savedAnswerIds,  Set<String> helpfulAnswerIds,  int remainingMonthlyQuestions,  MembershipConfig config,  ApiResultStatus<dynamic> loadStatus,  ApiResultStatus<dynamic> submitStatus)  $default,) {final _that = this;
switch (_that) {
case _AskExpertState():
return $default(_that.selectedTabIndex,_that.selectedTopic,_that.searchQuery,_that.allAnswers,_that.myQuestions,_that.savedAnswerIds,_that.helpfulAnswerIds,_that.remainingMonthlyQuestions,_that.config,_that.loadStatus,_that.submitStatus);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( int selectedTabIndex,  ExpertTopic selectedTopic,  String searchQuery,  List<ExpertAnswerItem> allAnswers,  List<ExpertQuestionItem> myQuestions,  Set<String> savedAnswerIds,  Set<String> helpfulAnswerIds,  int remainingMonthlyQuestions,  MembershipConfig config,  ApiResultStatus<dynamic> loadStatus,  ApiResultStatus<dynamic> submitStatus)?  $default,) {final _that = this;
switch (_that) {
case _AskExpertState() when $default != null:
return $default(_that.selectedTabIndex,_that.selectedTopic,_that.searchQuery,_that.allAnswers,_that.myQuestions,_that.savedAnswerIds,_that.helpfulAnswerIds,_that.remainingMonthlyQuestions,_that.config,_that.loadStatus,_that.submitStatus);case _:
  return null;

}
}

}

/// @nodoc


class _AskExpertState implements AskExpertState {
  const _AskExpertState({this.selectedTabIndex = 0, this.selectedTopic = ExpertTopic.all, this.searchQuery = '',  List<ExpertAnswerItem> allAnswers = const <ExpertAnswerItem>[],  List<ExpertQuestionItem> myQuestions = const <ExpertQuestionItem>[],  Set<String> savedAnswerIds = const <String>{},  Set<String> helpfulAnswerIds = const <String>{}, this.remainingMonthlyQuestions = 2, this.config = ProgramsAndExpertContent.defaultConfig, this.loadStatus = const ApiResultStatus.initial(), this.submitStatus = const ApiResultStatus.initial()}): _allAnswers = allAnswers,_myQuestions = myQuestions,_savedAnswerIds = savedAnswerIds,_helpfulAnswerIds = helpfulAnswerIds;
  

@override@JsonKey() final  int selectedTabIndex;
@override@JsonKey() final  ExpertTopic selectedTopic;
@override@JsonKey() final  String searchQuery;
 final  List<ExpertAnswerItem> _allAnswers;
@override@JsonKey() List<ExpertAnswerItem> get allAnswers {
  if (_allAnswers is EqualUnmodifiableListView) return _allAnswers;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_allAnswers);
}

 final  List<ExpertQuestionItem> _myQuestions;
@override@JsonKey() List<ExpertQuestionItem> get myQuestions {
  if (_myQuestions is EqualUnmodifiableListView) return _myQuestions;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_myQuestions);
}

 final  Set<String> _savedAnswerIds;
@override@JsonKey() Set<String> get savedAnswerIds {
  if (_savedAnswerIds is EqualUnmodifiableSetView) return _savedAnswerIds;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableSetView(_savedAnswerIds);
}

 final  Set<String> _helpfulAnswerIds;
@override@JsonKey() Set<String> get helpfulAnswerIds {
  if (_helpfulAnswerIds is EqualUnmodifiableSetView) return _helpfulAnswerIds;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableSetView(_helpfulAnswerIds);
}

@override@JsonKey() final  int remainingMonthlyQuestions;
@override@JsonKey() final  MembershipConfig config;
@override@JsonKey() final  ApiResultStatus<dynamic> loadStatus;
@override@JsonKey() final  ApiResultStatus<dynamic> submitStatus;

/// Create a copy of AskExpertState
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$AskExpertStateCopyWith<_AskExpertState> get copyWith => __$AskExpertStateCopyWithImpl<_AskExpertState>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _AskExpertState&&(identical(other.selectedTabIndex, selectedTabIndex) || other.selectedTabIndex == selectedTabIndex)&&(identical(other.selectedTopic, selectedTopic) || other.selectedTopic == selectedTopic)&&(identical(other.searchQuery, searchQuery) || other.searchQuery == searchQuery)&&const DeepCollectionEquality().equals(other.allAnswers, _allAnswers)&&const DeepCollectionEquality().equals(other.myQuestions, _myQuestions)&&const DeepCollectionEquality().equals(other.savedAnswerIds, _savedAnswerIds)&&const DeepCollectionEquality().equals(other.helpfulAnswerIds, _helpfulAnswerIds)&&(identical(other.remainingMonthlyQuestions, remainingMonthlyQuestions) || other.remainingMonthlyQuestions == remainingMonthlyQuestions)&&(identical(other.config, config) || other.config == config)&&(identical(other.loadStatus, loadStatus) || other.loadStatus == loadStatus)&&(identical(other.submitStatus, submitStatus) || other.submitStatus == submitStatus));
}


@override
int get hashCode {
    return Object.hash(runtimeType,selectedTabIndex,selectedTopic,searchQuery,const DeepCollectionEquality().hash(_allAnswers),const DeepCollectionEquality().hash(_myQuestions),const DeepCollectionEquality().hash(_savedAnswerIds),const DeepCollectionEquality().hash(_helpfulAnswerIds),remainingMonthlyQuestions,config,loadStatus,submitStatus);
}

@override
String toString() {
    return 'AskExpertState(selectedTabIndex: $selectedTabIndex, selectedTopic: $selectedTopic, searchQuery: $searchQuery, allAnswers: $allAnswers, myQuestions: $myQuestions, savedAnswerIds: $savedAnswerIds, helpfulAnswerIds: $helpfulAnswerIds, remainingMonthlyQuestions: $remainingMonthlyQuestions, config: $config, loadStatus: $loadStatus, submitStatus: $submitStatus)';
}


}

/// @nodoc
abstract mixin class _$AskExpertStateCopyWith<$Res> implements $AskExpertStateCopyWith<$Res> {
  factory _$AskExpertStateCopyWith(_AskExpertState value, $Res Function(_AskExpertState) _then) = __$AskExpertStateCopyWithImpl;
@override @useResult
$Res call({
 int selectedTabIndex, ExpertTopic selectedTopic, String searchQuery, List<ExpertAnswerItem> allAnswers, List<ExpertQuestionItem> myQuestions, Set<String> savedAnswerIds, Set<String> helpfulAnswerIds, int remainingMonthlyQuestions, MembershipConfig config, ApiResultStatus<dynamic> loadStatus, ApiResultStatus<dynamic> submitStatus
});


@override $ApiResultStatusCopyWith<dynamic, $Res> get loadStatus;@override $ApiResultStatusCopyWith<dynamic, $Res> get submitStatus;

}
/// @nodoc
class __$AskExpertStateCopyWithImpl<$Res>
    implements _$AskExpertStateCopyWith<$Res> {
  __$AskExpertStateCopyWithImpl(this._self, this._then);

  final _AskExpertState _self;
  final $Res Function(_AskExpertState) _then;

/// Create a copy of AskExpertState
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? selectedTabIndex = null,Object? selectedTopic = null,Object? searchQuery = null,Object? allAnswers = null,Object? myQuestions = null,Object? savedAnswerIds = null,Object? helpfulAnswerIds = null,Object? remainingMonthlyQuestions = null,Object? config = null,Object? loadStatus = null,Object? submitStatus = null,}) {
  return _then(_AskExpertState(
selectedTabIndex: null == selectedTabIndex ? _self.selectedTabIndex : selectedTabIndex // ignore: cast_nullable_to_non_nullable
as int,selectedTopic: null == selectedTopic ? _self.selectedTopic : selectedTopic // ignore: cast_nullable_to_non_nullable
as ExpertTopic,searchQuery: null == searchQuery ? _self.searchQuery : searchQuery // ignore: cast_nullable_to_non_nullable
as String,allAnswers: null == allAnswers ? _self._allAnswers : allAnswers // ignore: cast_nullable_to_non_nullable
as List<ExpertAnswerItem>,myQuestions: null == myQuestions ? _self._myQuestions : myQuestions // ignore: cast_nullable_to_non_nullable
as List<ExpertQuestionItem>,savedAnswerIds: null == savedAnswerIds ? _self._savedAnswerIds : savedAnswerIds // ignore: cast_nullable_to_non_nullable
as Set<String>,helpfulAnswerIds: null == helpfulAnswerIds ? _self._helpfulAnswerIds : helpfulAnswerIds // ignore: cast_nullable_to_non_nullable
as Set<String>,remainingMonthlyQuestions: null == remainingMonthlyQuestions ? _self.remainingMonthlyQuestions : remainingMonthlyQuestions // ignore: cast_nullable_to_non_nullable
as int,config: null == config ? _self.config : config // ignore: cast_nullable_to_non_nullable
as MembershipConfig,loadStatus: null == loadStatus ? _self.loadStatus : loadStatus // ignore: cast_nullable_to_non_nullable
as ApiResultStatus<dynamic>,submitStatus: null == submitStatus ? _self.submitStatus : submitStatus // ignore: cast_nullable_to_non_nullable
as ApiResultStatus<dynamic>,
  ));
}

/// Create a copy of AskExpertState
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$ApiResultStatusCopyWith<dynamic, $Res> get loadStatus {
  
  return $ApiResultStatusCopyWith<dynamic, $Res>(_self.loadStatus, (value) {
    return _then(_self.copyWith(loadStatus: value));
  });
}/// Create a copy of AskExpertState
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$ApiResultStatusCopyWith<dynamic, $Res> get submitStatus {
  
  return $ApiResultStatusCopyWith<dynamic, $Res>(_self.submitStatus, (value) {
    return _then(_self.copyWith(submitStatus: value));
  });
}
}

// dart format on
