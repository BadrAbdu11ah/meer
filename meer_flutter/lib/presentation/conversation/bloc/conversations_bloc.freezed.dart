// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'conversations_bloc.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$ConversationsEvent {





@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is ConversationsEvent);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
  return 'ConversationsEvent()';
}


}

/// @nodoc
class $ConversationsEventCopyWith<$Res>  {
$ConversationsEventCopyWith(ConversationsEvent _, $Res Function(ConversationsEvent) __);
}


/// Adds pattern-matching-related methods to [ConversationsEvent].
extension ConversationsEventPatterns on ConversationsEvent {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>({TResult Function( ConversationsLoadRequested value)?  loadRequested,TResult Function( ConversationsRefreshRequested value)?  refreshRequested,TResult Function( ConversationsLoadMoreRequested value)?  loadMoreRequested,required TResult orElse(),}){
final _that = this;
switch (_that) {
case ConversationsLoadRequested() when loadRequested != null:
return loadRequested(_that);case ConversationsRefreshRequested() when refreshRequested != null:
return refreshRequested(_that);case ConversationsLoadMoreRequested() when loadMoreRequested != null:
return loadMoreRequested(_that);case _:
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

@optionalTypeArgs TResult map<TResult extends Object?>({required TResult Function( ConversationsLoadRequested value)  loadRequested,required TResult Function( ConversationsRefreshRequested value)  refreshRequested,required TResult Function( ConversationsLoadMoreRequested value)  loadMoreRequested,}){
final _that = this;
switch (_that) {
case ConversationsLoadRequested():
return loadRequested(_that);case ConversationsRefreshRequested():
return refreshRequested(_that);case ConversationsLoadMoreRequested():
return loadMoreRequested(_that);}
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>({TResult? Function( ConversationsLoadRequested value)?  loadRequested,TResult? Function( ConversationsRefreshRequested value)?  refreshRequested,TResult? Function( ConversationsLoadMoreRequested value)?  loadMoreRequested,}){
final _that = this;
switch (_that) {
case ConversationsLoadRequested() when loadRequested != null:
return loadRequested(_that);case ConversationsRefreshRequested() when refreshRequested != null:
return refreshRequested(_that);case ConversationsLoadMoreRequested() when loadMoreRequested != null:
return loadMoreRequested(_that);case _:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>({TResult Function()?  loadRequested,TResult Function()?  refreshRequested,TResult Function()?  loadMoreRequested,required TResult orElse(),}) {final _that = this;
switch (_that) {
case ConversationsLoadRequested() when loadRequested != null:
return loadRequested();case ConversationsRefreshRequested() when refreshRequested != null:
return refreshRequested();case ConversationsLoadMoreRequested() when loadMoreRequested != null:
return loadMoreRequested();case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>({required TResult Function()  loadRequested,required TResult Function()  refreshRequested,required TResult Function()  loadMoreRequested,}) {final _that = this;
switch (_that) {
case ConversationsLoadRequested():
return loadRequested();case ConversationsRefreshRequested():
return refreshRequested();case ConversationsLoadMoreRequested():
return loadMoreRequested();}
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>({TResult? Function()?  loadRequested,TResult? Function()?  refreshRequested,TResult? Function()?  loadMoreRequested,}) {final _that = this;
switch (_that) {
case ConversationsLoadRequested() when loadRequested != null:
return loadRequested();case ConversationsRefreshRequested() when refreshRequested != null:
return refreshRequested();case ConversationsLoadMoreRequested() when loadMoreRequested != null:
return loadMoreRequested();case _:
  return null;

}
}

}

/// @nodoc


class ConversationsLoadRequested implements ConversationsEvent {
  const ConversationsLoadRequested();







@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is ConversationsLoadRequested);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
  return 'ConversationsEvent.loadRequested()';
}


}




/// @nodoc


class ConversationsRefreshRequested implements ConversationsEvent {
  const ConversationsRefreshRequested();







@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is ConversationsRefreshRequested);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
  return 'ConversationsEvent.refreshRequested()';
}


}




/// @nodoc


class ConversationsLoadMoreRequested implements ConversationsEvent {
  const ConversationsLoadMoreRequested();







@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is ConversationsLoadMoreRequested);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
  return 'ConversationsEvent.loadMoreRequested()';
}


}




/// @nodoc
mixin _$ConversationsState {





@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is ConversationsState);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
  return 'ConversationsState()';
}


}

/// @nodoc
class $ConversationsStateCopyWith<$Res>  {
$ConversationsStateCopyWith(ConversationsState _, $Res Function(ConversationsState) __);
}


/// Adds pattern-matching-related methods to [ConversationsState].
extension ConversationsStatePatterns on ConversationsState {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>({TResult Function( ConversationsInitial value)?  initial,TResult Function( ConversationsLoading value)?  loading,TResult Function( ConversationsLoaded value)?  loaded,TResult Function( ConversationsError value)?  error,required TResult orElse(),}){
final _that = this;
switch (_that) {
case ConversationsInitial() when initial != null:
return initial(_that);case ConversationsLoading() when loading != null:
return loading(_that);case ConversationsLoaded() when loaded != null:
return loaded(_that);case ConversationsError() when error != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>({required TResult Function( ConversationsInitial value)  initial,required TResult Function( ConversationsLoading value)  loading,required TResult Function( ConversationsLoaded value)  loaded,required TResult Function( ConversationsError value)  error,}){
final _that = this;
switch (_that) {
case ConversationsInitial():
return initial(_that);case ConversationsLoading():
return loading(_that);case ConversationsLoaded():
return loaded(_that);case ConversationsError():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>({TResult? Function( ConversationsInitial value)?  initial,TResult? Function( ConversationsLoading value)?  loading,TResult? Function( ConversationsLoaded value)?  loaded,TResult? Function( ConversationsError value)?  error,}){
final _that = this;
switch (_that) {
case ConversationsInitial() when initial != null:
return initial(_that);case ConversationsLoading() when loading != null:
return loading(_that);case ConversationsLoaded() when loaded != null:
return loaded(_that);case ConversationsError() when error != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>({TResult Function()?  initial,TResult Function()?  loading,TResult Function( List<ConversationPresentation> conversations,  bool hasMore,  bool isLoadingMore,  bool isRefreshing,  String? error)?  loaded,TResult Function( String message)?  error,required TResult orElse(),}) {final _that = this;
switch (_that) {
case ConversationsInitial() when initial != null:
return initial();case ConversationsLoading() when loading != null:
return loading();case ConversationsLoaded() when loaded != null:
return loaded(_that.conversations,_that.hasMore,_that.isLoadingMore,_that.isRefreshing,_that.error);case ConversationsError() when error != null:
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

@optionalTypeArgs TResult when<TResult extends Object?>({required TResult Function()  initial,required TResult Function()  loading,required TResult Function( List<ConversationPresentation> conversations,  bool hasMore,  bool isLoadingMore,  bool isRefreshing,  String? error)  loaded,required TResult Function( String message)  error,}) {final _that = this;
switch (_that) {
case ConversationsInitial():
return initial();case ConversationsLoading():
return loading();case ConversationsLoaded():
return loaded(_that.conversations,_that.hasMore,_that.isLoadingMore,_that.isRefreshing,_that.error);case ConversationsError():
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>({TResult? Function()?  initial,TResult? Function()?  loading,TResult? Function( List<ConversationPresentation> conversations,  bool hasMore,  bool isLoadingMore,  bool isRefreshing,  String? error)?  loaded,TResult? Function( String message)?  error,}) {final _that = this;
switch (_that) {
case ConversationsInitial() when initial != null:
return initial();case ConversationsLoading() when loading != null:
return loading();case ConversationsLoaded() when loaded != null:
return loaded(_that.conversations,_that.hasMore,_that.isLoadingMore,_that.isRefreshing,_that.error);case ConversationsError() when error != null:
return error(_that.message);case _:
  return null;

}
}

}

/// @nodoc


class ConversationsInitial implements ConversationsState {
  const ConversationsInitial();







@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is ConversationsInitial);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
  return 'ConversationsState.initial()';
}


}




/// @nodoc


class ConversationsLoading implements ConversationsState {
  const ConversationsLoading();







@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is ConversationsLoading);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
  return 'ConversationsState.loading()';
}


}




/// @nodoc


class ConversationsLoaded implements ConversationsState {
  const ConversationsLoaded({required final  List<ConversationPresentation> conversations, required this.hasMore, this.isLoadingMore = false, this.isRefreshing = false, this.error}): _conversations = conversations;


 final  List<ConversationPresentation> _conversations;
 List<ConversationPresentation> get conversations {
  if (_conversations is EqualUnmodifiableListView) return _conversations;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_conversations);
}

 final  bool hasMore;
@JsonKey() final  bool isLoadingMore;
@JsonKey() final  bool isRefreshing;
 final  String? error;

/// Create a copy of ConversationsState
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$ConversationsLoadedCopyWith<ConversationsLoaded> get copyWith => _$ConversationsLoadedCopyWithImpl<ConversationsLoaded>(this, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is ConversationsLoaded&&const DeepCollectionEquality().equals(other._conversations, _conversations)&&(identical(other.hasMore, hasMore) || other.hasMore == hasMore)&&(identical(other.isLoadingMore, isLoadingMore) || other.isLoadingMore == isLoadingMore)&&(identical(other.isRefreshing, isRefreshing) || other.isRefreshing == isRefreshing)&&(identical(other.error, error) || other.error == error));
}


@override
int get hashCode => Object.hash(runtimeType,const DeepCollectionEquality().hash(_conversations),hasMore,isLoadingMore,isRefreshing,error);

@override
String toString() {
  return 'ConversationsState.loaded(conversations: $conversations, hasMore: $hasMore, isLoadingMore: $isLoadingMore, isRefreshing: $isRefreshing, error: $error)';
}


}

/// @nodoc
abstract mixin class $ConversationsLoadedCopyWith<$Res> implements $ConversationsStateCopyWith<$Res> {
  factory $ConversationsLoadedCopyWith(ConversationsLoaded value, $Res Function(ConversationsLoaded) _then) = _$ConversationsLoadedCopyWithImpl;
@useResult
$Res call({
 List<ConversationPresentation> conversations, bool hasMore, bool isLoadingMore, bool isRefreshing, String? error
});




}
/// @nodoc
class _$ConversationsLoadedCopyWithImpl<$Res>
    implements $ConversationsLoadedCopyWith<$Res> {
  _$ConversationsLoadedCopyWithImpl(this._self, this._then);

  final ConversationsLoaded _self;
  final $Res Function(ConversationsLoaded) _then;

/// Create a copy of ConversationsState
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? conversations = null,Object? hasMore = null,Object? isLoadingMore = null,Object? isRefreshing = null,Object? error = freezed,}) {
  return _then(ConversationsLoaded(
conversations: null == conversations ? _self._conversations : conversations // ignore: cast_nullable_to_non_nullable
as List<ConversationPresentation>,hasMore: null == hasMore ? _self.hasMore : hasMore // ignore: cast_nullable_to_non_nullable
as bool,isLoadingMore: null == isLoadingMore ? _self.isLoadingMore : isLoadingMore // ignore: cast_nullable_to_non_nullable
as bool,isRefreshing: null == isRefreshing ? _self.isRefreshing : isRefreshing // ignore: cast_nullable_to_non_nullable
as bool,error: freezed == error ? _self.error : error // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}

/// @nodoc


class ConversationsError implements ConversationsState {
  const ConversationsError(this.message);


 final  String message;

/// Create a copy of ConversationsState
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$ConversationsErrorCopyWith<ConversationsError> get copyWith => _$ConversationsErrorCopyWithImpl<ConversationsError>(this, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is ConversationsError&&(identical(other.message, message) || other.message == message));
}


@override
int get hashCode => Object.hash(runtimeType,message);

@override
String toString() {
  return 'ConversationsState.error(message: $message)';
}


}

/// @nodoc
abstract mixin class $ConversationsErrorCopyWith<$Res> implements $ConversationsStateCopyWith<$Res> {
  factory $ConversationsErrorCopyWith(ConversationsError value, $Res Function(ConversationsError) _then) = _$ConversationsErrorCopyWithImpl;
@useResult
$Res call({
 String message
});




}
/// @nodoc
class _$ConversationsErrorCopyWithImpl<$Res>
    implements $ConversationsErrorCopyWith<$Res> {
  _$ConversationsErrorCopyWithImpl(this._self, this._then);

  final ConversationsError _self;
  final $Res Function(ConversationsError) _then;

/// Create a copy of ConversationsState
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? message = null,}) {
  return _then(ConversationsError(
null == message ? _self.message : message // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}

// dart format on
