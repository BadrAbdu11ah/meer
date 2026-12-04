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
import 'package:serverpod_client/serverpod_client.dart' as _isc;

abstract class OrderConversation
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  OrderConversation._({
    this.id,
    required this.orderId,
    String? status,
    DateTime? createdAt,
    this.closeAt,
    this.closedAt,
    this.lastMessageAt,
  }) : status = status ?? 'open',
       createdAt = createdAt ?? DateTime.now();

  factory OrderConversation({
    int? id,
    required int orderId,
    String? status,
    DateTime? createdAt,
    DateTime? closeAt,
    DateTime? closedAt,
    DateTime? lastMessageAt,
  }) = _OrderConversationImpl;

  factory OrderConversation.fromJson(Map<String, dynamic> jsonSerialization) {
    return OrderConversation(
      id: jsonSerialization['id'] as int?,
      orderId: jsonSerialization['orderId'] as int,
      status: jsonSerialization['status'] as String?,
      createdAt: jsonSerialization['createdAt'] == null
          ? null
          : _isc.DateTimeJsonExtension.fromJson(jsonSerialization['createdAt']),
      closeAt: jsonSerialization['closeAt'] == null
          ? null
          : _isc.DateTimeJsonExtension.fromJson(jsonSerialization['closeAt']),
      closedAt: jsonSerialization['closedAt'] == null
          ? null
          : _isc.DateTimeJsonExtension.fromJson(jsonSerialization['closedAt']),
      lastMessageAt: jsonSerialization['lastMessageAt'] == null
          ? null
          : _isc.DateTimeJsonExtension.fromJson(
              jsonSerialization['lastMessageAt'],
            ),
    );
  }

  /// The database id, set if the object has been inserted into the
  /// database or if it has been fetched from the database. Otherwise,
  /// the id will be null.
  int? id;

  int orderId;

  String status;

  DateTime createdAt;

  DateTime? closeAt;

  DateTime? closedAt;

  DateTime? lastMessageAt;

  /// Returns a shallow copy of this [OrderConversation]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  OrderConversation copyWith({
    int? id,
    int? orderId,
    String? status,
    DateTime? createdAt,
    DateTime? closeAt,
    DateTime? closedAt,
    DateTime? lastMessageAt,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'OrderConversation',
      if (id != null) 'id': id,
      'orderId': orderId,
      'status': status,
      'createdAt': createdAt.toJson(),
      if (closeAt != null) 'closeAt': closeAt?.toJson(),
      if (closedAt != null) 'closedAt': closedAt?.toJson(),
      if (lastMessageAt != null) 'lastMessageAt': lastMessageAt?.toJson(),
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'OrderConversation',
      if (id != null) 'id': id,
      'orderId': orderId,
      'status': status,
      'createdAt': createdAt.toJson(),
      if (closeAt != null) 'closeAt': closeAt?.toJson(),
      if (closedAt != null) 'closedAt': closedAt?.toJson(),
      if (lastMessageAt != null) 'lastMessageAt': lastMessageAt?.toJson(),
    };
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _OrderConversationImpl extends OrderConversation {
  _OrderConversationImpl({
    int? id,
    required int orderId,
    String? status,
    DateTime? createdAt,
    DateTime? closeAt,
    DateTime? closedAt,
    DateTime? lastMessageAt,
  }) : super._(
         id: id,
         orderId: orderId,
         status: status,
         createdAt: createdAt,
         closeAt: closeAt,
         closedAt: closedAt,
         lastMessageAt: lastMessageAt,
       );

  /// Returns a shallow copy of this [OrderConversation]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  OrderConversation copyWith({
    Object? id = _Undefined,
    int? orderId,
    String? status,
    DateTime? createdAt,
    Object? closeAt = _Undefined,
    Object? closedAt = _Undefined,
    Object? lastMessageAt = _Undefined,
  }) {
    return OrderConversation(
      id: id is int? ? id : this.id,
      orderId: orderId ?? this.orderId,
      status: status ?? this.status,
      createdAt: createdAt ?? this.createdAt,
      closeAt: closeAt is DateTime? ? closeAt : this.closeAt,
      closedAt: closedAt is DateTime? ? closedAt : this.closedAt,
      lastMessageAt: lastMessageAt is DateTime?
          ? lastMessageAt
          : this.lastMessageAt,
    );
  }
}
