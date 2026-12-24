// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'brainy_conversation_state.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$BrainyConversationState {

 List<BrainyMessage> get messages; bool get isTyping; String? get conversationId; String? get topic; String? get attachedContext; String? get selectedImagePath; List<String> get selectedImagePaths; String? get attachedAudioPath; bool get isAttachedAudioPlaying; Duration get attachedAudioPosition; Duration get attachedAudioDuration; String? get playingMessageId; bool get isAudioPlaying; bool get voiceOutputEnabled; String? get speakingMessageId; bool get isSynthesizingSpeech; bool get isSpeakingResponse; ApiResultStatus<dynamic> get speechStatus;/// When set, UI should open Safety Concern (p70) once then clear it.
 String? get pendingSafetyMode; String? get pendingSafetySourceMessage; bool get isLoadingOlder; bool get hasMoreMessages;
/// Create a copy of BrainyConversationState
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$BrainyConversationStateCopyWith<BrainyConversationState> get copyWith => _$BrainyConversationStateCopyWithImpl<BrainyConversationState>(this as BrainyConversationState, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as BrainyConversationState;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is BrainyConversationState&&const DeepCollectionEquality().equals(other.messages, _this.messages)&&(identical(other.isTyping, _this.isTyping) || other.isTyping == _this.isTyping)&&(identical(other.conversationId, _this.conversationId) || other.conversationId == _this.conversationId)&&(identical(other.topic, _this.topic) || other.topic == _this.topic)&&(identical(other.attachedContext, _this.attachedContext) || other.attachedContext == _this.attachedContext)&&(identical(other.selectedImagePath, _this.selectedImagePath) || other.selectedImagePath == _this.selectedImagePath)&&const DeepCollectionEquality().equals(other.selectedImagePaths, _this.selectedImagePaths)&&(identical(other.attachedAudioPath, _this.attachedAudioPath) || other.attachedAudioPath == _this.attachedAudioPath)&&(identical(other.isAttachedAudioPlaying, _this.isAttachedAudioPlaying) || other.isAttachedAudioPlaying == _this.isAttachedAudioPlaying)&&(identical(other.attachedAudioPosition, _this.attachedAudioPosition) || other.attachedAudioPosition == _this.attachedAudioPosition)&&(identical(other.attachedAudioDuration, _this.attachedAudioDuration) || other.attachedAudioDuration == _this.attachedAudioDuration)&&(identical(other.playingMessageId, _this.playingMessageId) || other.playingMessageId == _this.playingMessageId)&&(identical(other.isAudioPlaying, _this.isAudioPlaying) || other.isAudioPlaying == _this.isAudioPlaying)&&(identical(other.voiceOutputEnabled, _this.voiceOutputEnabled) || other.voiceOutputEnabled == _this.voiceOutputEnabled)&&(identical(other.speakingMessageId, _this.speakingMessageId) || other.speakingMessageId == _this.speakingMessageId)&&(identical(other.isSynthesizingSpeech, _this.isSynthesizingSpeech) || other.isSynthesizingSpeech == _this.isSynthesizingSpeech)&&(identical(other.isSpeakingResponse, _this.isSpeakingResponse) || other.isSpeakingResponse == _this.isSpeakingResponse)&&(identical(other.speechStatus, _this.speechStatus) || other.speechStatus == _this.speechStatus)&&(identical(other.pendingSafetyMode, _this.pendingSafetyMode) || other.pendingSafetyMode == _this.pendingSafetyMode)&&(identical(other.pendingSafetySourceMessage, _this.pendingSafetySourceMessage) || other.pendingSafetySourceMessage == _this.pendingSafetySourceMessage)&&(identical(other.isLoadingOlder, _this.isLoadingOlder) || other.isLoadingOlder == _this.isLoadingOlder)&&(identical(other.hasMoreMessages, _this.hasMoreMessages) || other.hasMoreMessages == _this.hasMoreMessages));
}


@override
int get hashCode {
  final _this = this as BrainyConversationState;
  return Object.hashAll([runtimeType,const DeepCollectionEquality().hash(_this.messages),_this.isTyping,_this.conversationId,_this.topic,_this.attachedContext,_this.selectedImagePath,const DeepCollectionEquality().hash(_this.selectedImagePaths),_this.attachedAudioPath,_this.isAttachedAudioPlaying,_this.attachedAudioPosition,_this.attachedAudioDuration,_this.playingMessageId,_this.isAudioPlaying,_this.voiceOutputEnabled,_this.speakingMessageId,_this.isSynthesizingSpeech,_this.isSpeakingResponse,_this.speechStatus,_this.pendingSafetyMode,_this.pendingSafetySourceMessage,_this.isLoadingOlder,_this.hasMoreMessages]);
}

@override
String toString() {
  final _this = this as BrainyConversationState;
  return 'BrainyConversationState(messages: ${_this.messages}, isTyping: ${_this.isTyping}, conversationId: ${_this.conversationId}, topic: ${_this.topic}, attachedContext: ${_this.attachedContext}, selectedImagePath: ${_this.selectedImagePath}, selectedImagePaths: ${_this.selectedImagePaths}, attachedAudioPath: ${_this.attachedAudioPath}, isAttachedAudioPlaying: ${_this.isAttachedAudioPlaying}, attachedAudioPosition: ${_this.attachedAudioPosition}, attachedAudioDuration: ${_this.attachedAudioDuration}, playingMessageId: ${_this.playingMessageId}, isAudioPlaying: ${_this.isAudioPlaying}, voiceOutputEnabled: ${_this.voiceOutputEnabled}, speakingMessageId: ${_this.speakingMessageId}, isSynthesizingSpeech: ${_this.isSynthesizingSpeech}, isSpeakingResponse: ${_this.isSpeakingResponse}, speechStatus: ${_this.speechStatus}, pendingSafetyMode: ${_this.pendingSafetyMode}, pendingSafetySourceMessage: ${_this.pendingSafetySourceMessage}, isLoadingOlder: ${_this.isLoadingOlder}, hasMoreMessages: ${_this.hasMoreMessages})';
}


}

/// @nodoc
abstract mixin class $BrainyConversationStateCopyWith<$Res>  {
  factory $BrainyConversationStateCopyWith(BrainyConversationState value, $Res Function(BrainyConversationState) _then) = _$BrainyConversationStateCopyWithImpl;
@useResult
$Res call({
 List<BrainyMessage> messages, bool isTyping, String? conversationId, String? topic, String? attachedContext, String? selectedImagePath, List<String> selectedImagePaths, String? attachedAudioPath, bool isAttachedAudioPlaying, Duration attachedAudioPosition, Duration attachedAudioDuration, String? playingMessageId, bool isAudioPlaying, bool voiceOutputEnabled, String? speakingMessageId, bool isSynthesizingSpeech, bool isSpeakingResponse, ApiResultStatus<dynamic> speechStatus, String? pendingSafetyMode, String? pendingSafetySourceMessage, bool isLoadingOlder, bool hasMoreMessages
});


$ApiResultStatusCopyWith<dynamic, $Res> get speechStatus;

}
/// @nodoc
class _$BrainyConversationStateCopyWithImpl<$Res>
    implements $BrainyConversationStateCopyWith<$Res> {
  _$BrainyConversationStateCopyWithImpl(this._self, this._then);

  final BrainyConversationState _self;
  final $Res Function(BrainyConversationState) _then;

/// Create a copy of BrainyConversationState
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? messages = null,Object? isTyping = null,Object? conversationId = freezed,Object? topic = freezed,Object? attachedContext = freezed,Object? selectedImagePath = freezed,Object? selectedImagePaths = null,Object? attachedAudioPath = freezed,Object? isAttachedAudioPlaying = null,Object? attachedAudioPosition = null,Object? attachedAudioDuration = null,Object? playingMessageId = freezed,Object? isAudioPlaying = null,Object? voiceOutputEnabled = null,Object? speakingMessageId = freezed,Object? isSynthesizingSpeech = null,Object? isSpeakingResponse = null,Object? speechStatus = null,Object? pendingSafetyMode = freezed,Object? pendingSafetySourceMessage = freezed,Object? isLoadingOlder = null,Object? hasMoreMessages = null,}) {
  return _then(BrainyConversationState(
messages: null == messages ? _self.messages : messages // ignore: cast_nullable_to_non_nullable
as List<BrainyMessage>,isTyping: null == isTyping ? _self.isTyping : isTyping // ignore: cast_nullable_to_non_nullable
as bool,conversationId: freezed == conversationId ? _self.conversationId : conversationId // ignore: cast_nullable_to_non_nullable
as String?,topic: freezed == topic ? _self.topic : topic // ignore: cast_nullable_to_non_nullable
as String?,attachedContext: freezed == attachedContext ? _self.attachedContext : attachedContext // ignore: cast_nullable_to_non_nullable
as String?,selectedImagePath: freezed == selectedImagePath ? _self.selectedImagePath : selectedImagePath // ignore: cast_nullable_to_non_nullable
as String?,selectedImagePaths: null == selectedImagePaths ? _self.selectedImagePaths : selectedImagePaths // ignore: cast_nullable_to_non_nullable
as List<String>,attachedAudioPath: freezed == attachedAudioPath ? _self.attachedAudioPath : attachedAudioPath // ignore: cast_nullable_to_non_nullable
as String?,isAttachedAudioPlaying: null == isAttachedAudioPlaying ? _self.isAttachedAudioPlaying : isAttachedAudioPlaying // ignore: cast_nullable_to_non_nullable
as bool,attachedAudioPosition: null == attachedAudioPosition ? _self.attachedAudioPosition : attachedAudioPosition // ignore: cast_nullable_to_non_nullable
as Duration,attachedAudioDuration: null == attachedAudioDuration ? _self.attachedAudioDuration : attachedAudioDuration // ignore: cast_nullable_to_non_nullable
as Duration,playingMessageId: freezed == playingMessageId ? _self.playingMessageId : playingMessageId // ignore: cast_nullable_to_non_nullable
as String?,isAudioPlaying: null == isAudioPlaying ? _self.isAudioPlaying : isAudioPlaying // ignore: cast_nullable_to_non_nullable
as bool,voiceOutputEnabled: null == voiceOutputEnabled ? _self.voiceOutputEnabled : voiceOutputEnabled // ignore: cast_nullable_to_non_nullable
as bool,speakingMessageId: freezed == speakingMessageId ? _self.speakingMessageId : speakingMessageId // ignore: cast_nullable_to_non_nullable
as String?,isSynthesizingSpeech: null == isSynthesizingSpeech ? _self.isSynthesizingSpeech : isSynthesizingSpeech // ignore: cast_nullable_to_non_nullable
as bool,isSpeakingResponse: null == isSpeakingResponse ? _self.isSpeakingResponse : isSpeakingResponse // ignore: cast_nullable_to_non_nullable
as bool,speechStatus: null == speechStatus ? _self.speechStatus : speechStatus // ignore: cast_nullable_to_non_nullable
as ApiResultStatus<dynamic>,pendingSafetyMode: freezed == pendingSafetyMode ? _self.pendingSafetyMode : pendingSafetyMode // ignore: cast_nullable_to_non_nullable
as String?,pendingSafetySourceMessage: freezed == pendingSafetySourceMessage ? _self.pendingSafetySourceMessage : pendingSafetySourceMessage // ignore: cast_nullable_to_non_nullable
as String?,isLoadingOlder: null == isLoadingOlder ? _self.isLoadingOlder : isLoadingOlder // ignore: cast_nullable_to_non_nullable
as bool,hasMoreMessages: null == hasMoreMessages ? _self.hasMoreMessages : hasMoreMessages // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}
/// Create a copy of BrainyConversationState
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$ApiResultStatusCopyWith<dynamic, $Res> get speechStatus {
  
  return $ApiResultStatusCopyWith<dynamic, $Res>(_self.speechStatus, (value) {
    return _then(_self.copyWith(speechStatus: value));
  });
}
}


/// Adds pattern-matching-related methods to [BrainyConversationState].
extension BrainyConversationStatePatterns on BrainyConversationState {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _BrainyConversationState value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _BrainyConversationState() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _BrainyConversationState value)  $default,){
final _that = this;
switch (_that) {
case _BrainyConversationState():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _BrainyConversationState value)?  $default,){
final _that = this;
switch (_that) {
case _BrainyConversationState() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( List<BrainyMessage> messages,  bool isTyping,  String? conversationId,  String? topic,  String? attachedContext,  String? selectedImagePath,  List<String> selectedImagePaths,  String? attachedAudioPath,  bool isAttachedAudioPlaying,  Duration attachedAudioPosition,  Duration attachedAudioDuration,  String? playingMessageId,  bool isAudioPlaying,  bool voiceOutputEnabled,  String? speakingMessageId,  bool isSynthesizingSpeech,  bool isSpeakingResponse,  ApiResultStatus<dynamic> speechStatus,  String? pendingSafetyMode,  String? pendingSafetySourceMessage,  bool isLoadingOlder,  bool hasMoreMessages)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _BrainyConversationState() when $default != null:
return $default(_that.messages,_that.isTyping,_that.conversationId,_that.topic,_that.attachedContext,_that.selectedImagePath,_that.selectedImagePaths,_that.attachedAudioPath,_that.isAttachedAudioPlaying,_that.attachedAudioPosition,_that.attachedAudioDuration,_that.playingMessageId,_that.isAudioPlaying,_that.voiceOutputEnabled,_that.speakingMessageId,_that.isSynthesizingSpeech,_that.isSpeakingResponse,_that.speechStatus,_that.pendingSafetyMode,_that.pendingSafetySourceMessage,_that.isLoadingOlder,_that.hasMoreMessages);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( List<BrainyMessage> messages,  bool isTyping,  String? conversationId,  String? topic,  String? attachedContext,  String? selectedImagePath,  List<String> selectedImagePaths,  String? attachedAudioPath,  bool isAttachedAudioPlaying,  Duration attachedAudioPosition,  Duration attachedAudioDuration,  String? playingMessageId,  bool isAudioPlaying,  bool voiceOutputEnabled,  String? speakingMessageId,  bool isSynthesizingSpeech,  bool isSpeakingResponse,  ApiResultStatus<dynamic> speechStatus,  String? pendingSafetyMode,  String? pendingSafetySourceMessage,  bool isLoadingOlder,  bool hasMoreMessages)  $default,) {final _that = this;
switch (_that) {
case _BrainyConversationState():
return $default(_that.messages,_that.isTyping,_that.conversationId,_that.topic,_that.attachedContext,_that.selectedImagePath,_that.selectedImagePaths,_that.attachedAudioPath,_that.isAttachedAudioPlaying,_that.attachedAudioPosition,_that.attachedAudioDuration,_that.playingMessageId,_that.isAudioPlaying,_that.voiceOutputEnabled,_that.speakingMessageId,_that.isSynthesizingSpeech,_that.isSpeakingResponse,_that.speechStatus,_that.pendingSafetyMode,_that.pendingSafetySourceMessage,_that.isLoadingOlder,_that.hasMoreMessages);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( List<BrainyMessage> messages,  bool isTyping,  String? conversationId,  String? topic,  String? attachedContext,  String? selectedImagePath,  List<String> selectedImagePaths,  String? attachedAudioPath,  bool isAttachedAudioPlaying,  Duration attachedAudioPosition,  Duration attachedAudioDuration,  String? playingMessageId,  bool isAudioPlaying,  bool voiceOutputEnabled,  String? speakingMessageId,  bool isSynthesizingSpeech,  bool isSpeakingResponse,  ApiResultStatus<dynamic> speechStatus,  String? pendingSafetyMode,  String? pendingSafetySourceMessage,  bool isLoadingOlder,  bool hasMoreMessages)?  $default,) {final _that = this;
switch (_that) {
case _BrainyConversationState() when $default != null:
return $default(_that.messages,_that.isTyping,_that.conversationId,_that.topic,_that.attachedContext,_that.selectedImagePath,_that.selectedImagePaths,_that.attachedAudioPath,_that.isAttachedAudioPlaying,_that.attachedAudioPosition,_that.attachedAudioDuration,_that.playingMessageId,_that.isAudioPlaying,_that.voiceOutputEnabled,_that.speakingMessageId,_that.isSynthesizingSpeech,_that.isSpeakingResponse,_that.speechStatus,_that.pendingSafetyMode,_that.pendingSafetySourceMessage,_that.isLoadingOlder,_that.hasMoreMessages);case _:
  return null;

}
}

}

/// @nodoc


class _BrainyConversationState implements BrainyConversationState {
  const _BrainyConversationState({ List<BrainyMessage> messages = const [], this.isTyping = false, this.conversationId, this.topic, this.attachedContext, this.selectedImagePath,  List<String> selectedImagePaths = const [], this.attachedAudioPath, this.isAttachedAudioPlaying = false, this.attachedAudioPosition = Duration.zero, this.attachedAudioDuration = Duration.zero, this.playingMessageId, this.isAudioPlaying = false, this.voiceOutputEnabled = false, this.speakingMessageId, this.isSynthesizingSpeech = false, this.isSpeakingResponse = false, this.speechStatus = const ApiResultStatus.initial(), this.pendingSafetyMode, this.pendingSafetySourceMessage, this.isLoadingOlder = false, this.hasMoreMessages = false}): _messages = messages,_selectedImagePaths = selectedImagePaths;
  

 final  List<BrainyMessage> _messages;
@override@JsonKey() List<BrainyMessage> get messages {
  if (_messages is EqualUnmodifiableListView) return _messages;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_messages);
}

@override@JsonKey() final  bool isTyping;
@override final  String? conversationId;
@override final  String? topic;
@override final  String? attachedContext;
@override final  String? selectedImagePath;
 final  List<String> _selectedImagePaths;
@override@JsonKey() List<String> get selectedImagePaths {
  if (_selectedImagePaths is EqualUnmodifiableListView) return _selectedImagePaths;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_selectedImagePaths);
}

@override final  String? attachedAudioPath;
@override@JsonKey() final  bool isAttachedAudioPlaying;
@override@JsonKey() final  Duration attachedAudioPosition;
@override@JsonKey() final  Duration attachedAudioDuration;
@override final  String? playingMessageId;
@override@JsonKey() final  bool isAudioPlaying;
@override@JsonKey() final  bool voiceOutputEnabled;
@override final  String? speakingMessageId;
@override@JsonKey() final  bool isSynthesizingSpeech;
@override@JsonKey() final  bool isSpeakingResponse;
@override@JsonKey() final  ApiResultStatus<dynamic> speechStatus;
/// When set, UI should open Safety Concern (p70) once then clear it.
@override final  String? pendingSafetyMode;
@override final  String? pendingSafetySourceMessage;
@override@JsonKey() final  bool isLoadingOlder;
@override@JsonKey() final  bool hasMoreMessages;

/// Create a copy of BrainyConversationState
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$BrainyConversationStateCopyWith<_BrainyConversationState> get copyWith => __$BrainyConversationStateCopyWithImpl<_BrainyConversationState>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _BrainyConversationState&&const DeepCollectionEquality().equals(other.messages, _messages)&&(identical(other.isTyping, isTyping) || other.isTyping == isTyping)&&(identical(other.conversationId, conversationId) || other.conversationId == conversationId)&&(identical(other.topic, topic) || other.topic == topic)&&(identical(other.attachedContext, attachedContext) || other.attachedContext == attachedContext)&&(identical(other.selectedImagePath, selectedImagePath) || other.selectedImagePath == selectedImagePath)&&const DeepCollectionEquality().equals(other.selectedImagePaths, _selectedImagePaths)&&(identical(other.attachedAudioPath, attachedAudioPath) || other.attachedAudioPath == attachedAudioPath)&&(identical(other.isAttachedAudioPlaying, isAttachedAudioPlaying) || other.isAttachedAudioPlaying == isAttachedAudioPlaying)&&(identical(other.attachedAudioPosition, attachedAudioPosition) || other.attachedAudioPosition == attachedAudioPosition)&&(identical(other.attachedAudioDuration, attachedAudioDuration) || other.attachedAudioDuration == attachedAudioDuration)&&(identical(other.playingMessageId, playingMessageId) || other.playingMessageId == playingMessageId)&&(identical(other.isAudioPlaying, isAudioPlaying) || other.isAudioPlaying == isAudioPlaying)&&(identical(other.voiceOutputEnabled, voiceOutputEnabled) || other.voiceOutputEnabled == voiceOutputEnabled)&&(identical(other.speakingMessageId, speakingMessageId) || other.speakingMessageId == speakingMessageId)&&(identical(other.isSynthesizingSpeech, isSynthesizingSpeech) || other.isSynthesizingSpeech == isSynthesizingSpeech)&&(identical(other.isSpeakingResponse, isSpeakingResponse) || other.isSpeakingResponse == isSpeakingResponse)&&(identical(other.speechStatus, speechStatus) || other.speechStatus == speechStatus)&&(identical(other.pendingSafetyMode, pendingSafetyMode) || other.pendingSafetyMode == pendingSafetyMode)&&(identical(other.pendingSafetySourceMessage, pendingSafetySourceMessage) || other.pendingSafetySourceMessage == pendingSafetySourceMessage)&&(identical(other.isLoadingOlder, isLoadingOlder) || other.isLoadingOlder == isLoadingOlder)&&(identical(other.hasMoreMessages, hasMoreMessages) || other.hasMoreMessages == hasMoreMessages));
}


@override
int get hashCode {
    return Object.hashAll([runtimeType,const DeepCollectionEquality().hash(_messages),isTyping,conversationId,topic,attachedContext,selectedImagePath,const DeepCollectionEquality().hash(_selectedImagePaths),attachedAudioPath,isAttachedAudioPlaying,attachedAudioPosition,attachedAudioDuration,playingMessageId,isAudioPlaying,voiceOutputEnabled,speakingMessageId,isSynthesizingSpeech,isSpeakingResponse,speechStatus,pendingSafetyMode,pendingSafetySourceMessage,isLoadingOlder,hasMoreMessages]);
}

@override
String toString() {
    return 'BrainyConversationState(messages: $messages, isTyping: $isTyping, conversationId: $conversationId, topic: $topic, attachedContext: $attachedContext, selectedImagePath: $selectedImagePath, selectedImagePaths: $selectedImagePaths, attachedAudioPath: $attachedAudioPath, isAttachedAudioPlaying: $isAttachedAudioPlaying, attachedAudioPosition: $attachedAudioPosition, attachedAudioDuration: $attachedAudioDuration, playingMessageId: $playingMessageId, isAudioPlaying: $isAudioPlaying, voiceOutputEnabled: $voiceOutputEnabled, speakingMessageId: $speakingMessageId, isSynthesizingSpeech: $isSynthesizingSpeech, isSpeakingResponse: $isSpeakingResponse, speechStatus: $speechStatus, pendingSafetyMode: $pendingSafetyMode, pendingSafetySourceMessage: $pendingSafetySourceMessage, isLoadingOlder: $isLoadingOlder, hasMoreMessages: $hasMoreMessages)';
}


}

/// @nodoc
abstract mixin class _$BrainyConversationStateCopyWith<$Res> implements $BrainyConversationStateCopyWith<$Res> {
  factory _$BrainyConversationStateCopyWith(_BrainyConversationState value, $Res Function(_BrainyConversationState) _then) = __$BrainyConversationStateCopyWithImpl;
@override @useResult
$Res call({
 List<BrainyMessage> messages, bool isTyping, String? conversationId, String? topic, String? attachedContext, String? selectedImagePath, List<String> selectedImagePaths, String? attachedAudioPath, bool isAttachedAudioPlaying, Duration attachedAudioPosition, Duration attachedAudioDuration, String? playingMessageId, bool isAudioPlaying, bool voiceOutputEnabled, String? speakingMessageId, bool isSynthesizingSpeech, bool isSpeakingResponse, ApiResultStatus<dynamic> speechStatus, String? pendingSafetyMode, String? pendingSafetySourceMessage, bool isLoadingOlder, bool hasMoreMessages
});


@override $ApiResultStatusCopyWith<dynamic, $Res> get speechStatus;

}
/// @nodoc
class __$BrainyConversationStateCopyWithImpl<$Res>
    implements _$BrainyConversationStateCopyWith<$Res> {
  __$BrainyConversationStateCopyWithImpl(this._self, this._then);

  final _BrainyConversationState _self;
  final $Res Function(_BrainyConversationState) _then;

/// Create a copy of BrainyConversationState
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? messages = null,Object? isTyping = null,Object? conversationId = freezed,Object? topic = freezed,Object? attachedContext = freezed,Object? selectedImagePath = freezed,Object? selectedImagePaths = null,Object? attachedAudioPath = freezed,Object? isAttachedAudioPlaying = null,Object? attachedAudioPosition = null,Object? attachedAudioDuration = null,Object? playingMessageId = freezed,Object? isAudioPlaying = null,Object? voiceOutputEnabled = null,Object? speakingMessageId = freezed,Object? isSynthesizingSpeech = null,Object? isSpeakingResponse = null,Object? speechStatus = null,Object? pendingSafetyMode = freezed,Object? pendingSafetySourceMessage = freezed,Object? isLoadingOlder = null,Object? hasMoreMessages = null,}) {
  return _then(_BrainyConversationState(
messages: null == messages ? _self._messages : messages // ignore: cast_nullable_to_non_nullable
as List<BrainyMessage>,isTyping: null == isTyping ? _self.isTyping : isTyping // ignore: cast_nullable_to_non_nullable
as bool,conversationId: freezed == conversationId ? _self.conversationId : conversationId // ignore: cast_nullable_to_non_nullable
as String?,topic: freezed == topic ? _self.topic : topic // ignore: cast_nullable_to_non_nullable
as String?,attachedContext: freezed == attachedContext ? _self.attachedContext : attachedContext // ignore: cast_nullable_to_non_nullable
as String?,selectedImagePath: freezed == selectedImagePath ? _self.selectedImagePath : selectedImagePath // ignore: cast_nullable_to_non_nullable
as String?,selectedImagePaths: null == selectedImagePaths ? _self._selectedImagePaths : selectedImagePaths // ignore: cast_nullable_to_non_nullable
as List<String>,attachedAudioPath: freezed == attachedAudioPath ? _self.attachedAudioPath : attachedAudioPath // ignore: cast_nullable_to_non_nullable
as String?,isAttachedAudioPlaying: null == isAttachedAudioPlaying ? _self.isAttachedAudioPlaying : isAttachedAudioPlaying // ignore: cast_nullable_to_non_nullable
as bool,attachedAudioPosition: null == attachedAudioPosition ? _self.attachedAudioPosition : attachedAudioPosition // ignore: cast_nullable_to_non_nullable
as Duration,attachedAudioDuration: null == attachedAudioDuration ? _self.attachedAudioDuration : attachedAudioDuration // ignore: cast_nullable_to_non_nullable
as Duration,playingMessageId: freezed == playingMessageId ? _self.playingMessageId : playingMessageId // ignore: cast_nullable_to_non_nullable
as String?,isAudioPlaying: null == isAudioPlaying ? _self.isAudioPlaying : isAudioPlaying // ignore: cast_nullable_to_non_nullable
as bool,voiceOutputEnabled: null == voiceOutputEnabled ? _self.voiceOutputEnabled : voiceOutputEnabled // ignore: cast_nullable_to_non_nullable
as bool,speakingMessageId: freezed == speakingMessageId ? _self.speakingMessageId : speakingMessageId // ignore: cast_nullable_to_non_nullable
as String?,isSynthesizingSpeech: null == isSynthesizingSpeech ? _self.isSynthesizingSpeech : isSynthesizingSpeech // ignore: cast_nullable_to_non_nullable
as bool,isSpeakingResponse: null == isSpeakingResponse ? _self.isSpeakingResponse : isSpeakingResponse // ignore: cast_nullable_to_non_nullable
as bool,speechStatus: null == speechStatus ? _self.speechStatus : speechStatus // ignore: cast_nullable_to_non_nullable
as ApiResultStatus<dynamic>,pendingSafetyMode: freezed == pendingSafetyMode ? _self.pendingSafetyMode : pendingSafetyMode // ignore: cast_nullable_to_non_nullable
as String?,pendingSafetySourceMessage: freezed == pendingSafetySourceMessage ? _self.pendingSafetySourceMessage : pendingSafetySourceMessage // ignore: cast_nullable_to_non_nullable
as String?,isLoadingOlder: null == isLoadingOlder ? _self.isLoadingOlder : isLoadingOlder // ignore: cast_nullable_to_non_nullable
as bool,hasMoreMessages: null == hasMoreMessages ? _self.hasMoreMessages : hasMoreMessages // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}

/// Create a copy of BrainyConversationState
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$ApiResultStatusCopyWith<dynamic, $Res> get speechStatus {
  
  return $ApiResultStatusCopyWith<dynamic, $Res>(_self.speechStatus, (value) {
    return _then(_self.copyWith(speechStatus: value));
  });
}
}

// dart format on
