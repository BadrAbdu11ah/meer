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

abstract class ChatStreamEvent
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  ChatStreamEvent._({
    required this.type,
    required this.conversationId,
    this.message,
    this.closedAt,
  });

  factory ChatStreamEvent({
    required String type,
    required int conversationId,
    _ilj1gaj5.ChatMessage? message,
    DateTime? closedAt,
  }) = _ChatStreamEventImpl;

  factory ChatStreamEvent.fromJson(Map<String, dynamic> jsonSerialization) {
    return ChatStreamEvent(
      type: jsonSerialization['type'] as String,
      conversationId: jsonSerialization['conversationId'] as int,
      message: jsonSerialization['message'] == null
          ? null
          : _ihjszy8t.Protocol().deserialize<_ilj1gaj5.ChatMessage>(
              jsonSerialization['message'],
            ),
      closedAt: jsonSerialization['closedAt'] == null
          ? null
          : _isc.DateTimeJsonExtension.fromJson(jsonSerialization['closedAt']),
    );
  }

  String type;

  int conversationId;

  _ilj1gaj5.ChatMessage? message;

  DateTime? closedAt;

  /// Returns a shallow copy of this [ChatStreamEvent]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  ChatStreamEvent copyWith({
    String? type,
    int? conversationId,
    _ilj1gaj5.ChatMessage? message,
    DateTime? closedAt,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'ChatStreamEvent',
      'type': type,
      'conversationId': conversationId,
      if (message != null) 'message': message?.toJson(),
      if (closedAt != null) 'closedAt': closedAt?.toJson(),
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'ChatStreamEvent',
      'type': type,
      'conversationId': conversationId,
      if (message != null) 'message': message?.toJsonForProtocol(),
      if (closedAt != null) 'closedAt': closedAt?.toJson(),
    };
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _ChatStreamEventImpl extends ChatStreamEvent {
  _ChatStreamEventImpl({
    required String type,
    required int conversationId,
    _ilj1gaj5.ChatMessage? message,
    DateTime? closedAt,
  }) : super._(
         type: type,
         conversationId: conversationId,
         message: message,
         closedAt: closedAt,
       );

  /// Returns a shallow copy of this [ChatStreamEvent]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  ChatStreamEvent copyWith({
    String? type,
    int? conversationId,
    Object? message = _Undefined,
    Object? closedAt = _Undefined,
  }) {
    return ChatStreamEvent(
      type: type ?? this.type,
      conversationId: conversationId ?? this.conversationId,
      message: message is _ilj1gaj5.ChatMessage?
          ? message
          : this.message?.copyWith(),
      closedAt: closedAt is DateTime? ? closedAt : this.closedAt,
    );
  }
}
