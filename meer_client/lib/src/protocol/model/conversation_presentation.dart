/* AUTOMATICALLY GENERATED CODE DO NOT MODIFY */
/*   To generate run: "serverpod generate"    */

// ignore_for_file: implementation_imports
// ignore_for_file: library_private_types_in_public_api
// ignore_for_file: non_constant_identifier_names
// ignore_for_file: public_member_api_docs
// ignore_for_file: type_literal_in_constant_pattern
// ignore_for_file: use_super_parameters
// ignore_for_file: invalid_use_of_internal_member

// ignore_for_file: no_leading_underscores_for_library_prefixes
import 'package:meer_client/src/protocol/protocol.dart' as _ihjszy8t;
import 'package:serverpod_client/serverpod_client.dart' as _isc;
import '../model/chat_message.dart' as _ilj1gaj5;
import '../model/order_conversation.dart' as _ivbrdfbr;
import '../model/order_info.dart' as _iju22qew;

abstract class ConversationPresentation
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  ConversationPresentation._({
    required this.conversation,
    required this.order,
    required this.otherParticipantName,
    this.latestMessage,
    required this.unreadCount,
  });

  factory ConversationPresentation({
    required _ivbrdfbr.OrderConversation conversation,
    required _iju22qew.OrderInfo order,
    required String otherParticipantName,
    _ilj1gaj5.ChatMessage? latestMessage,
    required int unreadCount,
  }) = _ConversationPresentationImpl;

  factory ConversationPresentation.fromJson(
    Map<String, dynamic> jsonSerialization,
  ) {
    return ConversationPresentation(
      conversation: _ihjszy8t.Protocol()
          .deserialize<_ivbrdfbr.OrderConversation>(
            jsonSerialization['conversation'],
          ),
      order: _ihjszy8t.Protocol().deserialize<_iju22qew.OrderInfo>(
        jsonSerialization['order'],
      ),
      otherParticipantName: jsonSerialization['otherParticipantName'] as String,
      latestMessage: jsonSerialization['latestMessage'] == null
          ? null
          : _ihjszy8t.Protocol().deserialize<_ilj1gaj5.ChatMessage>(
              jsonSerialization['latestMessage'],
            ),
      unreadCount: jsonSerialization['unreadCount'] as int,
    );
  }

  _ivbrdfbr.OrderConversation conversation;

  _iju22qew.OrderInfo order;

  String otherParticipantName;

  _ilj1gaj5.ChatMessage? latestMessage;

  int unreadCount;

  /// Returns a shallow copy of this [ConversationPresentation]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  ConversationPresentation copyWith({
    _ivbrdfbr.OrderConversation? conversation,
    _iju22qew.OrderInfo? order,
    String? otherParticipantName,
    _ilj1gaj5.ChatMessage? latestMessage,
    int? unreadCount,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'ConversationPresentation',
      'conversation': conversation.toJson(),
      'order': order.toJson(),
      'otherParticipantName': otherParticipantName,
      if (latestMessage != null) 'latestMessage': latestMessage?.toJson(),
      'unreadCount': unreadCount,
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'ConversationPresentation',
      'conversation': conversation.toJsonForProtocol(),
      'order': order.toJsonForProtocol(),
      'otherParticipantName': otherParticipantName,
      if (latestMessage != null)
        'latestMessage': latestMessage?.toJsonForProtocol(),
      'unreadCount': unreadCount,
    };
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _ConversationPresentationImpl extends ConversationPresentation {
  _ConversationPresentationImpl({
    required _ivbrdfbr.OrderConversation conversation,
    required _iju22qew.OrderInfo order,
    required String otherParticipantName,
    _ilj1gaj5.ChatMessage? latestMessage,
    required int unreadCount,
  }) : super._(
         conversation: conversation,
         order: order,
         otherParticipantName: otherParticipantName,
         latestMessage: latestMessage,
         unreadCount: unreadCount,
       );

  /// Returns a shallow copy of this [ConversationPresentation]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  ConversationPresentation copyWith({
    _ivbrdfbr.OrderConversation? conversation,
    _iju22qew.OrderInfo? order,
    String? otherParticipantName,
    Object? latestMessage = _Undefined,
    int? unreadCount,
  }) {
    return ConversationPresentation(
      conversation: conversation ?? this.conversation.copyWith(),
      order: order ?? this.order.copyWith(),
      otherParticipantName: otherParticipantName ?? this.otherParticipantName,
      latestMessage: latestMessage is _ilj1gaj5.ChatMessage?
          ? latestMessage
          : this.latestMessage?.copyWith(),
      unreadCount: unreadCount ?? this.unreadCount,
    );
  }
}
