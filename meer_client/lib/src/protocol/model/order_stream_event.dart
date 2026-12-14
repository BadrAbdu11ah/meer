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

abstract class OrderStreamEvent
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  OrderStreamEvent._({
    required this.type,
    required this.orderId,
    required this.status,
    required this.updatedAt,
  });

  factory OrderStreamEvent({
    required String type,
    required int orderId,
    required String status,
    required DateTime updatedAt,
  }) = _OrderStreamEventImpl;

  factory OrderStreamEvent.fromJson(Map<String, dynamic> jsonSerialization) {
    return OrderStreamEvent(
      type: jsonSerialization['type'] as String,
      orderId: jsonSerialization['orderId'] as int,
      status: jsonSerialization['status'] as String,
      updatedAt: _isc.DateTimeJsonExtension.fromJson(
        jsonSerialization['updatedAt'],
      ),
    );
  }

  String type;

  int orderId;

  String status;

  DateTime updatedAt;

  /// Returns a shallow copy of this [OrderStreamEvent]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  OrderStreamEvent copyWith({
    String? type,
    int? orderId,
    String? status,
    DateTime? updatedAt,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'OrderStreamEvent',
      'type': type,
      'orderId': orderId,
      'status': status,
      'updatedAt': updatedAt.toJson(),
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'OrderStreamEvent',
      'type': type,
      'orderId': orderId,
      'status': status,
      'updatedAt': updatedAt.toJson(),
    };
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _OrderStreamEventImpl extends OrderStreamEvent {
  _OrderStreamEventImpl({
    required String type,
    required int orderId,
    required String status,
    required DateTime updatedAt,
  }) : super._(
         type: type,
         orderId: orderId,
         status: status,
         updatedAt: updatedAt,
       );

  /// Returns a shallow copy of this [OrderStreamEvent]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  OrderStreamEvent copyWith({
    String? type,
    int? orderId,
    String? status,
    DateTime? updatedAt,
  }) {
    return OrderStreamEvent(
      type: type ?? this.type,
      orderId: orderId ?? this.orderId,
      status: status ?? this.status,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}
