// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'chat_bloc.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$ChatEvent {





@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is ChatEvent);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
  return 'ChatEvent()';
}


}

/// @nodoc
class $ChatEventCopyWith<$Res>  {
$ChatEventCopyWith(ChatEvent _, $Res Function(ChatEvent) __);
}


/// Adds pattern-matching-related methods to [ChatEvent].
extension ChatEventPatterns on ChatEvent {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>({TResult Function( ChatLoadRequested value)?  loadRequested,TResult Function( ChatLoadOlderRequested value)?  loadOlderRequested,TResult Function( ChatSendMessageRequested value)?  sendMessageRequested,TResult Function( ChatReconnectRequested value)?  reconnectRequested,TResult Function( ChatMarkMessagesAsReadRequested value)?  markMessagesAsReadRequested,TResult Function( ChatStreamEventReceived value)?  streamEventReceived,TResult Function( ChatStreamFailed value)?  streamFailed,required TResult orElse(),}){
final _that = this;
switch (_that) {
case ChatLoadRequested() when loadRequested != null:
return loadRequested(_that);case ChatLoadOlderRequested() when loadOlderRequested != null:
return loadOlderRequested(_that);case ChatSendMessageRequested() when sendMessageRequested != null:
return sendMessageRequested(_that);case ChatReconnectRequested() when reconnectRequested != null:
return reconnectRequested(_that);case ChatMarkMessagesAsReadRequested() when markMessagesAsReadRequested != null:
return markMessagesAsReadRequested(_that);case ChatStreamEventReceived() when streamEventReceived != null:
return streamEventReceived(_that);case ChatStreamFailed() when streamFailed != null:
return streamFailed(_that);case _:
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

@optionalTypeArgs TResult map<TResult extends Object?>({required TResult Function( ChatLoadRequested value)  loadRequested,required TResult Function( ChatLoadOlderRequested value)  loadOlderRequested,required TResult Function( ChatSendMessageRequested value)  sendMessageRequested,required TResult Function( ChatReconnectRequested value)  reconnectRequested,required TResult Function( ChatMarkMessagesAsReadRequested value)  markMessagesAsReadRequested,required TResult Function( ChatStreamEventReceived value)  streamEventReceived,required TResult Function( ChatStreamFailed value)  streamFailed,}){
final _that = this;
switch (_that) {
case ChatLoadRequested():
return loadRequested(_that);case ChatLoadOlderRequested():
return loadOlderRequested(_that);case ChatSendMessageRequested():
return sendMessageRequested(_that);case ChatReconnectRequested():
return reconnectRequested(_that);case ChatMarkMessagesAsReadRequested():
return markMessagesAsReadRequested(_that);case ChatStreamEventReceived():
return streamEventReceived(_that);case ChatStreamFailed():
return streamFailed(_that);}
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>({TResult? Function( ChatLoadRequested value)?  loadRequested,TResult? Function( ChatLoadOlderRequested value)?  loadOlderRequested,TResult? Function( ChatSendMessageRequested value)?  sendMessageRequested,TResult? Function( ChatReconnectRequested value)?  reconnectRequested,TResult? Function( ChatMarkMessagesAsReadRequested value)?  markMessagesAsReadRequested,TResult? Function( ChatStreamEventReceived value)?  streamEventReceived,TResult? Function( ChatStreamFailed value)?  streamFailed,}){
final _that = this;
switch (_that) {
case ChatLoadRequested() when loadRequested != null:
return loadRequested(_that);case ChatLoadOlderRequested() when loadOlderRequested != null:
return loadOlderRequested(_that);case ChatSendMessageRequested() when sendMessageRequested != null:
return sendMessageRequested(_that);case ChatReconnectRequested() when reconnectRequested != null:
return reconnectRequested(_that);case ChatMarkMessagesAsReadRequested() when markMessagesAsReadRequested != null:
return markMessagesAsReadRequested(_that);case ChatStreamEventReceived() when streamEventReceived != null:
return streamEventReceived(_that);case ChatStreamFailed() when streamFailed != null:
return streamFailed(_that);case _:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>({TResult Function( int orderId,  int? currentUserProfileId)?  loadRequested,TResult Function()?  loadOlderRequested,TResult Function( String message)?  sendMessageRequested,TResult Function()?  reconnectRequested,TResult Function( int orderId,  int generation)?  markMessagesAsReadRequested,TResult Function( ChatStreamEvent event,  int generation,  int streamGeneration)?  streamEventReceived,TResult Function( Object error,  StackTrace stackTrace,  int generation,  int streamGeneration)?  streamFailed,required TResult orElse(),}) {final _that = this;
switch (_that) {
case ChatLoadRequested() when loadRequested != null:
return loadRequested(_that.orderId,_that.currentUserProfileId);case ChatLoadOlderRequested() when loadOlderRequested != null:
return loadOlderRequested();case ChatSendMessageRequested() when sendMessageRequested != null:
return sendMessageRequested(_that.message);case ChatReconnectRequested() when reconnectRequested != null:
return reconnectRequested();case ChatMarkMessagesAsReadRequested() when markMessagesAsReadRequested != null:
return markMessagesAsReadRequested(_that.orderId,_that.generation);case ChatStreamEventReceived() when streamEventReceived != null:
return streamEventReceived(_that.event,_that.generation,_that.streamGeneration);case ChatStreamFailed() when streamFailed != null:
return streamFailed(_that.error,_that.stackTrace,_that.generation,_that.streamGeneration);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>({required TResult Function( int orderId,  int? currentUserProfileId)  loadRequested,required TResult Function()  loadOlderRequested,required TResult Function( String message)  sendMessageRequested,required TResult Function()  reconnectRequested,required TResult Function( int orderId,  int generation)  markMessagesAsReadRequested,required TResult Function( ChatStreamEvent event,  int generation,  int streamGeneration)  streamEventReceived,required TResult Function( Object error,  StackTrace stackTrace,  int generation,  int streamGeneration)  streamFailed,}) {final _that = this;
switch (_that) {
case ChatLoadRequested():
return loadRequested(_that.orderId,_that.currentUserProfileId);case ChatLoadOlderRequested():
return loadOlderRequested();case ChatSendMessageRequested():
return sendMessageRequested(_that.message);case ChatReconnectRequested():
return reconnectRequested();case ChatMarkMessagesAsReadRequested():
return markMessagesAsReadRequested(_that.orderId,_that.generation);case ChatStreamEventReceived():
return streamEventReceived(_that.event,_that.generation,_that.streamGeneration);case ChatStreamFailed():
return streamFailed(_that.error,_that.stackTrace,_that.generation,_that.streamGeneration);}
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>({TResult? Function( int orderId,  int? currentUserProfileId)?  loadRequested,TResult? Function()?  loadOlderRequested,TResult? Function( String message)?  sendMessageRequested,TResult? Function()?  reconnectRequested,TResult? Function( int orderId,  int generation)?  markMessagesAsReadRequested,TResult? Function( ChatStreamEvent event,  int generation,  int streamGeneration)?  streamEventReceived,TResult? Function( Object error,  StackTrace stackTrace,  int generation,  int streamGeneration)?  streamFailed,}) {final _that = this;
switch (_that) {
case ChatLoadRequested() when loadRequested != null:
return loadRequested(_that.orderId,_that.currentUserProfileId);case ChatLoadOlderRequested() when loadOlderRequested != null:
return loadOlderRequested();case ChatSendMessageRequested() when sendMessageRequested != null:
return sendMessageRequested(_that.message);case ChatReconnectRequested() when reconnectRequested != null:
return reconnectRequested();case ChatMarkMessagesAsReadRequested() when markMessagesAsReadRequested != null:
return markMessagesAsReadRequested(_that.orderId,_that.generation);case ChatStreamEventReceived() when streamEventReceived != null:
return streamEventReceived(_that.event,_that.generation,_that.streamGeneration);case ChatStreamFailed() when streamFailed != null:
return streamFailed(_that.error,_that.stackTrace,_that.generation,_that.streamGeneration);case _:
  return null;

}
}

}

/// @nodoc


class ChatLoadRequested implements ChatEvent {
  const ChatLoadRequested({required this.orderId, this.currentUserProfileId});


 final  int orderId;
 final  int? currentUserProfileId;

/// Create a copy of ChatEvent
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$ChatLoadRequestedCopyWith<ChatLoadRequested> get copyWith => _$ChatLoadRequestedCopyWithImpl<ChatLoadRequested>(this, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is ChatLoadRequested&&(identical(other.orderId, orderId) || other.orderId == orderId)&&(identical(other.currentUserProfileId, currentUserProfileId) || other.currentUserProfileId == currentUserProfileId));
}


@override
int get hashCode => Object.hash(runtimeType,orderId,currentUserProfileId);

@override
String toString() {
  return 'ChatEvent.loadRequested(orderId: $orderId, currentUserProfileId: $currentUserProfileId)';
}


}

/// @nodoc
abstract mixin class $ChatLoadRequestedCopyWith<$Res> implements $ChatEventCopyWith<$Res> {
  factory $ChatLoadRequestedCopyWith(ChatLoadRequested value, $Res Function(ChatLoadRequested) _then) = _$ChatLoadRequestedCopyWithImpl;
@useResult
$Res call({
 int orderId, int? currentUserProfileId
});




}
/// @nodoc
class _$ChatLoadRequestedCopyWithImpl<$Res>
    implements $ChatLoadRequestedCopyWith<$Res> {
  _$ChatLoadRequestedCopyWithImpl(this._self, this._then);

  final ChatLoadRequested _self;
  final $Res Function(ChatLoadRequested) _then;

/// Create a copy of ChatEvent
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? orderId = null,Object? currentUserProfileId = freezed,}) {
  return _then(ChatLoadRequested(
orderId: null == orderId ? _self.orderId : orderId // ignore: cast_nullable_to_non_nullable
as int,currentUserProfileId: freezed == currentUserProfileId ? _self.currentUserProfileId : currentUserProfileId // ignore: cast_nullable_to_non_nullable
as int?,
  ));
}


}

/// @nodoc


class ChatLoadOlderRequested implements ChatEvent {
  const ChatLoadOlderRequested();







@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is ChatLoadOlderRequested);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
  return 'ChatEvent.loadOlderRequested()';
}


}




/// @nodoc


class ChatSendMessageRequested implements ChatEvent {
  const ChatSendMessageRequested({required this.message});


 final  String message;

/// Create a copy of ChatEvent
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$ChatSendMessageRequestedCopyWith<ChatSendMessageRequested> get copyWith => _$ChatSendMessageRequestedCopyWithImpl<ChatSendMessageRequested>(this, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is ChatSendMessageRequested&&(identical(other.message, message) || other.message == message));
}


@override
int get hashCode => Object.hash(runtimeType,message);

@override
String toString() {
  return 'ChatEvent.sendMessageRequested(message: $message)';
}


}

/// @nodoc
abstract mixin class $ChatSendMessageRequestedCopyWith<$Res> implements $ChatEventCopyWith<$Res> {
  factory $ChatSendMessageRequestedCopyWith(ChatSendMessageRequested value, $Res Function(ChatSendMessageRequested) _then) = _$ChatSendMessageRequestedCopyWithImpl;
@useResult
$Res call({
 String message
});




}
/// @nodoc
class _$ChatSendMessageRequestedCopyWithImpl<$Res>
    implements $ChatSendMessageRequestedCopyWith<$Res> {
  _$ChatSendMessageRequestedCopyWithImpl(this._self, this._then);

  final ChatSendMessageRequested _self;
  final $Res Function(ChatSendMessageRequested) _then;

/// Create a copy of ChatEvent
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? message = null,}) {
  return _then(ChatSendMessageRequested(
message: null == message ? _self.message : message // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}

/// @nodoc


class ChatReconnectRequested implements ChatEvent {
  const ChatReconnectRequested();







@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is ChatReconnectRequested);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
  return 'ChatEvent.reconnectRequested()';
}


}




/// @nodoc


class ChatMarkMessagesAsReadRequested implements ChatEvent {
  const ChatMarkMessagesAsReadRequested({required this.orderId, required this.generation});


 final  int orderId;
 final  int generation;

/// Create a copy of ChatEvent
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$ChatMarkMessagesAsReadRequestedCopyWith<ChatMarkMessagesAsReadRequested> get copyWith => _$ChatMarkMessagesAsReadRequestedCopyWithImpl<ChatMarkMessagesAsReadRequested>(this, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is ChatMarkMessagesAsReadRequested&&(identical(other.orderId, orderId) || other.orderId == orderId)&&(identical(other.generation, generation) || other.generation == generation));
}


@override
int get hashCode => Object.hash(runtimeType,orderId,generation);

@override
String toString() {
  return 'ChatEvent.markMessagesAsReadRequested(orderId: $orderId, generation: $generation)';
}


}

/// @nodoc
abstract mixin class $ChatMarkMessagesAsReadRequestedCopyWith<$Res> implements $ChatEventCopyWith<$Res> {
  factory $ChatMarkMessagesAsReadRequestedCopyWith(ChatMarkMessagesAsReadRequested value, $Res Function(ChatMarkMessagesAsReadRequested) _then) = _$ChatMarkMessagesAsReadRequestedCopyWithImpl;
@useResult
$Res call({
 int orderId, int generation
});




}
/// @nodoc
class _$ChatMarkMessagesAsReadRequestedCopyWithImpl<$Res>
    implements $ChatMarkMessagesAsReadRequestedCopyWith<$Res> {
  _$ChatMarkMessagesAsReadRequestedCopyWithImpl(this._self, this._then);

  final ChatMarkMessagesAsReadRequested _self;
  final $Res Function(ChatMarkMessagesAsReadRequested) _then;

/// Create a copy of ChatEvent
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? orderId = null,Object? generation = null,}) {
  return _then(ChatMarkMessagesAsReadRequested(
orderId: null == orderId ? _self.orderId : orderId // ignore: cast_nullable_to_non_nullable
as int,generation: null == generation ? _self.generation : generation // ignore: cast_nullable_to_non_nullable
as int,
  ));
}


}

/// @nodoc


class ChatStreamEventReceived implements ChatEvent {
  const ChatStreamEventReceived({required this.event, required this.generation, required this.streamGeneration});


 final  ChatStreamEvent event;
 final  int generation;
 final  int streamGeneration;

/// Create a copy of ChatEvent
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$ChatStreamEventReceivedCopyWith<ChatStreamEventReceived> get copyWith => _$ChatStreamEventReceivedCopyWithImpl<ChatStreamEventReceived>(this, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is ChatStreamEventReceived&&(identical(other.event, event) || other.event == event)&&(identical(other.generation, generation) || other.generation == generation)&&(identical(other.streamGeneration, streamGeneration) || other.streamGeneration == streamGeneration));
}


@override
int get hashCode => Object.hash(runtimeType,event,generation,streamGeneration);

@override
String toString() {
  return 'ChatEvent.streamEventReceived(event: $event, generation: $generation, streamGeneration: $streamGeneration)';
}


}

/// @nodoc
abstract mixin class $ChatStreamEventReceivedCopyWith<$Res> implements $ChatEventCopyWith<$Res> {
  factory $ChatStreamEventReceivedCopyWith(ChatStreamEventReceived value, $Res Function(ChatStreamEventReceived) _then) = _$ChatStreamEventReceivedCopyWithImpl;
@useResult
$Res call({
 ChatStreamEvent event, int generation, int streamGeneration
});




}
/// @nodoc
class _$ChatStreamEventReceivedCopyWithImpl<$Res>
    implements $ChatStreamEventReceivedCopyWith<$Res> {
  _$ChatStreamEventReceivedCopyWithImpl(this._self, this._then);

  final ChatStreamEventReceived _self;
  final $Res Function(ChatStreamEventReceived) _then;

/// Create a copy of ChatEvent
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? event = null,Object? generation = null,Object? streamGeneration = null,}) {
  return _then(ChatStreamEventReceived(
event: null == event ? _self.event : event // ignore: cast_nullable_to_non_nullable
as ChatStreamEvent,generation: null == generation ? _self.generation : generation // ignore: cast_nullable_to_non_nullable
as int,streamGeneration: null == streamGeneration ? _self.streamGeneration : streamGeneration // ignore: cast_nullable_to_non_nullable
as int,
  ));
}


}

/// @nodoc


class ChatStreamFailed implements ChatEvent {
  const ChatStreamFailed({required this.error, required this.stackTrace, required this.generation, required this.streamGeneration});


 final  Object error;
 final  StackTrace stackTrace;
 final  int generation;
 final  int streamGeneration;

/// Create a copy of ChatEvent
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$ChatStreamFailedCopyWith<ChatStreamFailed> get copyWith => _$ChatStreamFailedCopyWithImpl<ChatStreamFailed>(this, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is ChatStreamFailed&&const DeepCollectionEquality().equals(other.error, error)&&(identical(other.stackTrace, stackTrace) || other.stackTrace == stackTrace)&&(identical(other.generation, generation) || other.generation == generation)&&(identical(other.streamGeneration, streamGeneration) || other.streamGeneration == streamGeneration));
}


@override
int get hashCode => Object.hash(runtimeType,const DeepCollectionEquality().hash(error),stackTrace,generation,streamGeneration);

@override
String toString() {
  return 'ChatEvent.streamFailed(error: $error, stackTrace: $stackTrace, generation: $generation, streamGeneration: $streamGeneration)';
}


}

/// @nodoc
abstract mixin class $ChatStreamFailedCopyWith<$Res> implements $ChatEventCopyWith<$Res> {
  factory $ChatStreamFailedCopyWith(ChatStreamFailed value, $Res Function(ChatStreamFailed) _then) = _$ChatStreamFailedCopyWithImpl;
@useResult
$Res call({
 Object error, StackTrace stackTrace, int generation, int streamGeneration
});




}
/// @nodoc
class _$ChatStreamFailedCopyWithImpl<$Res>
    implements $ChatStreamFailedCopyWith<$Res> {
  _$ChatStreamFailedCopyWithImpl(this._self, this._then);

  final ChatStreamFailed _self;
  final $Res Function(ChatStreamFailed) _then;

/// Create a copy of ChatEvent
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? error = null,Object? stackTrace = null,Object? generation = null,Object? streamGeneration = null,}) {
  return _then(ChatStreamFailed(
error: null == error ? _self.error : error ,stackTrace: null == stackTrace ? _self.stackTrace : stackTrace // ignore: cast_nullable_to_non_nullable
as StackTrace,generation: null == generation ? _self.generation : generation // ignore: cast_nullable_to_non_nullable
as int,streamGeneration: null == streamGeneration ? _self.streamGeneration : streamGeneration // ignore: cast_nullable_to_non_nullable
as int,
  ));
}


}

/// @nodoc
mixin _$ChatState {





@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is ChatState);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
  return 'ChatState()';
}


}

/// @nodoc
class $ChatStateCopyWith<$Res>  {
$ChatStateCopyWith(ChatState _, $Res Function(ChatState) __);
}


/// Adds pattern-matching-related methods to [ChatState].
extension ChatStatePatterns on ChatState {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>({TResult Function( ChatInitial value)?  initial,TResult Function( ChatLoading value)?  loading,TResult Function( ChatLoaded value)?  loaded,TResult Function( ChatError value)?  error,required TResult orElse(),}){
final _that = this;
switch (_that) {
case ChatInitial() when initial != null:
return initial(_that);case ChatLoading() when loading != null:
return loading(_that);case ChatLoaded() when loaded != null:
return loaded(_that);case ChatError() when error != null:
return error(_that);case _:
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

@optionalTypeArgs TResult map<TResult extends Object?>({required TResult Function( ChatInitial value)  initial,required TResult Function( ChatLoading value)  loading,required TResult Function( ChatLoaded value)  loaded,required TResult Function( ChatError value)  error,}){
final _that = this;
switch (_that) {
case ChatInitial():
return initial(_that);case ChatLoading():
return loading(_that);case ChatLoaded():
return loaded(_that);case ChatError():
return error(_that);}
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>({TResult? Function( ChatInitial value)?  initial,TResult? Function( ChatLoading value)?  loading,TResult? Function( ChatLoaded value)?  loaded,TResult? Function( ChatError value)?  error,}){
final _that = this;
switch (_that) {
case ChatInitial() when initial != null:
return initial(_that);case ChatLoading() when loading != null:
return loading(_that);case ChatLoaded() when loaded != null:
return loaded(_that);case ChatError() when error != null:
return error(_that);case _:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>({TResult Function()?  initial,TResult Function()?  loading,TResult Function( OrderConversation conversation,  List<ChatMessage> messages,  bool hasMoreMessages,  bool isClosed,  bool isLoadingOlder,  bool isSending,  bool isStreamDisconnected,  bool isReconnecting,  int markedReadCount,  String? error)?  loaded,TResult Function( String message)?  error,required TResult orElse(),}) {final _that = this;
switch (_that) {
case ChatInitial() when initial != null:
return initial();case ChatLoading() when loading != null:
return loading();case ChatLoaded() when loaded != null:
return loaded(_that.conversation,_that.messages,_that.hasMoreMessages,_that.isClosed,_that.isLoadingOlder,_that.isSending,_that.isStreamDisconnected,_that.isReconnecting,_that.markedReadCount,_that.error);case ChatError() when error != null:
return error(_that.message);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>({required TResult Function()  initial,required TResult Function()  loading,required TResult Function( OrderConversation conversation,  List<ChatMessage> messages,  bool hasMoreMessages,  bool isClosed,  bool isLoadingOlder,  bool isSending,  bool isStreamDisconnected,  bool isReconnecting,  int markedReadCount,  String? error)  loaded,required TResult Function( String message)  error,}) {final _that = this;
switch (_that) {
case ChatInitial():
return initial();case ChatLoading():
return loading();case ChatLoaded():
return loaded(_that.conversation,_that.messages,_that.hasMoreMessages,_that.isClosed,_that.isLoadingOlder,_that.isSending,_that.isStreamDisconnected,_that.isReconnecting,_that.markedReadCount,_that.error);case ChatError():
return error(_that.message);}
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>({TResult? Function()?  initial,TResult? Function()?  loading,TResult? Function( OrderConversation conversation,  List<ChatMessage> messages,  bool hasMoreMessages,  bool isClosed,  bool isLoadingOlder,  bool isSending,  bool isStreamDisconnected,  bool isReconnecting,  int markedReadCount,  String? error)?  loaded,TResult? Function( String message)?  error,}) {final _that = this;
switch (_that) {
case ChatInitial() when initial != null:
return initial();case ChatLoading() when loading != null:
return loading();case ChatLoaded() when loaded != null:
return loaded(_that.conversation,_that.messages,_that.hasMoreMessages,_that.isClosed,_that.isLoadingOlder,_that.isSending,_that.isStreamDisconnected,_that.isReconnecting,_that.markedReadCount,_that.error);case ChatError() when error != null:
return error(_that.message);case _:
  return null;

}
}

}

/// @nodoc


class ChatInitial implements ChatState {
  const ChatInitial();







@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is ChatInitial);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
  return 'ChatState.initial()';
}


}




/// @nodoc


class ChatLoading implements ChatState {
  const ChatLoading();







@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is ChatLoading);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
  return 'ChatState.loading()';
}


}




/// @nodoc


class ChatLoaded implements ChatState {
  const ChatLoaded({required this.conversation, required final  List<ChatMessage> messages, required this.hasMoreMessages, required this.isClosed, this.isLoadingOlder = false, this.isSending = false, this.isStreamDisconnected = false, this.isReconnecting = false, this.markedReadCount = 0, this.error}): _messages = messages;


 final  OrderConversation conversation;
 final  List<ChatMessage> _messages;
 List<ChatMessage> get messages {
  if (_messages is EqualUnmodifiableListView) return _messages;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_messages);
}

 final  bool hasMoreMessages;
 final  bool isClosed;
@JsonKey() final  bool isLoadingOlder;
@JsonKey() final  bool isSending;
@JsonKey() final  bool isStreamDisconnected;
@JsonKey() final  bool isReconnecting;
@JsonKey() final  int markedReadCount;
 final  String? error;

/// Create a copy of ChatState
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$ChatLoadedCopyWith<ChatLoaded> get copyWith => _$ChatLoadedCopyWithImpl<ChatLoaded>(this, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is ChatLoaded&&(identical(other.conversation, conversation) || other.conversation == conversation)&&const DeepCollectionEquality().equals(other._messages, _messages)&&(identical(other.hasMoreMessages, hasMoreMessages) || other.hasMoreMessages == hasMoreMessages)&&(identical(other.isClosed, isClosed) || other.isClosed == isClosed)&&(identical(other.isLoadingOlder, isLoadingOlder) || other.isLoadingOlder == isLoadingOlder)&&(identical(other.isSending, isSending) || other.isSending == isSending)&&(identical(other.isStreamDisconnected, isStreamDisconnected) || other.isStreamDisconnected == isStreamDisconnected)&&(identical(other.isReconnecting, isReconnecting) || other.isReconnecting == isReconnecting)&&(identical(other.markedReadCount, markedReadCount) || other.markedReadCount == markedReadCount)&&(identical(other.error, error) || other.error == error));
}


@override
int get hashCode => Object.hash(runtimeType,conversation,const DeepCollectionEquality().hash(_messages),hasMoreMessages,isClosed,isLoadingOlder,isSending,isStreamDisconnected,isReconnecting,markedReadCount,error);

@override
String toString() {
  return 'ChatState.loaded(conversation: $conversation, messages: $messages, hasMoreMessages: $hasMoreMessages, isClosed: $isClosed, isLoadingOlder: $isLoadingOlder, isSending: $isSending, isStreamDisconnected: $isStreamDisconnected, isReconnecting: $isReconnecting, markedReadCount: $markedReadCount, error: $error)';
}


}

/// @nodoc
abstract mixin class $ChatLoadedCopyWith<$Res> implements $ChatStateCopyWith<$Res> {
  factory $ChatLoadedCopyWith(ChatLoaded value, $Res Function(ChatLoaded) _then) = _$ChatLoadedCopyWithImpl;
@useResult
$Res call({
 OrderConversation conversation, List<ChatMessage> messages, bool hasMoreMessages, bool isClosed, bool isLoadingOlder, bool isSending, bool isStreamDisconnected, bool isReconnecting, int markedReadCount, String? error
});




}
/// @nodoc
class _$ChatLoadedCopyWithImpl<$Res>
    implements $ChatLoadedCopyWith<$Res> {
  _$ChatLoadedCopyWithImpl(this._self, this._then);

  final ChatLoaded _self;
  final $Res Function(ChatLoaded) _then;

/// Create a copy of ChatState
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? conversation = null,Object? messages = null,Object? hasMoreMessages = null,Object? isClosed = null,Object? isLoadingOlder = null,Object? isSending = null,Object? isStreamDisconnected = null,Object? isReconnecting = null,Object? markedReadCount = null,Object? error = freezed,}) {
  return _then(ChatLoaded(
conversation: null == conversation ? _self.conversation : conversation // ignore: cast_nullable_to_non_nullable
as OrderConversation,messages: null == messages ? _self._messages : messages // ignore: cast_nullable_to_non_nullable
as List<ChatMessage>,hasMoreMessages: null == hasMoreMessages ? _self.hasMoreMessages : hasMoreMessages // ignore: cast_nullable_to_non_nullable
as bool,isClosed: null == isClosed ? _self.isClosed : isClosed // ignore: cast_nullable_to_non_nullable
as bool,isLoadingOlder: null == isLoadingOlder ? _self.isLoadingOlder : isLoadingOlder // ignore: cast_nullable_to_non_nullable
as bool,isSending: null == isSending ? _self.isSending : isSending // ignore: cast_nullable_to_non_nullable
as bool,isStreamDisconnected: null == isStreamDisconnected ? _self.isStreamDisconnected : isStreamDisconnected // ignore: cast_nullable_to_non_nullable
as bool,isReconnecting: null == isReconnecting ? _self.isReconnecting : isReconnecting // ignore: cast_nullable_to_non_nullable
as bool,markedReadCount: null == markedReadCount ? _self.markedReadCount : markedReadCount // ignore: cast_nullable_to_non_nullable
as int,error: freezed == error ? _self.error : error // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}

/// @nodoc


class ChatError implements ChatState {
  const ChatError(this.message);


 final  String message;

/// Create a copy of ChatState
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$ChatErrorCopyWith<ChatError> get copyWith => _$ChatErrorCopyWithImpl<ChatError>(this, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is ChatError&&(identical(other.message, message) || other.message == message));
}


@override
int get hashCode => Object.hash(runtimeType,message);

@override
String toString() {
  return 'ChatState.error(message: $message)';
}


}

/// @nodoc
abstract mixin class $ChatErrorCopyWith<$Res> implements $ChatStateCopyWith<$Res> {
  factory $ChatErrorCopyWith(ChatError value, $Res Function(ChatError) _then) = _$ChatErrorCopyWithImpl;
@useResult
$Res call({
 String message
});




}
/// @nodoc
class _$ChatErrorCopyWithImpl<$Res>
    implements $ChatErrorCopyWith<$Res> {
  _$ChatErrorCopyWithImpl(this._self, this._then);

  final ChatError _self;
  final $Res Function(ChatError) _then;

/// Create a copy of ChatState
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? message = null,}) {
  return _then(ChatError(
null == message ? _self.message : message // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}

// dart format on
