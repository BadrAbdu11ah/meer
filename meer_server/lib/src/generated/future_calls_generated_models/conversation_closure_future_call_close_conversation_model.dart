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
import 'package:serverpod/serverpod.dart' as _is;

abstract class ConversationClosureFutureCallCloseConversationModel
    implements _is.SerializableModel, _is.ProtocolSerialization {
  ConversationClosureFutureCallCloseConversationModel._({
    required this.conversationId,
  });

  factory ConversationClosureFutureCallCloseConversationModel({
    required int conversationId,
  }) = _ConversationClosureFutureCallCloseConversationModelImpl;

  factory ConversationClosureFutureCallCloseConversationModel.fromJson(
    Map<String, dynamic> jsonSerialization,
  ) {
    return ConversationClosureFutureCallCloseConversationModel(
      conversationId: jsonSerialization['conversationId'] as int,
    );
  }

  int conversationId;

  /// Returns a shallow copy of this [ConversationClosureFutureCallCloseConversationModel]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  ConversationClosureFutureCallCloseConversationModel copyWith({
    int? conversationId,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'ConversationClosureFutureCallCloseConversationModel',
      'conversationId': conversationId,
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {};
  }

  @override
  String toString() {
    return _is.SerializationManager.encode(this);
  }
}

class _ConversationClosureFutureCallCloseConversationModelImpl
    extends ConversationClosureFutureCallCloseConversationModel {
  _ConversationClosureFutureCallCloseConversationModelImpl({
    required int conversationId,
  }) : super._(conversationId: conversationId);

  /// Returns a shallow copy of this [ConversationClosureFutureCallCloseConversationModel]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  @override
  ConversationClosureFutureCallCloseConversationModel copyWith({
    int? conversationId,
  }) {
    return ConversationClosureFutureCallCloseConversationModel(
      conversationId: conversationId ?? this.conversationId,
    );
  }
}
