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

abstract class PhoneAccountMergeRequestInfo
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  PhoneAccountMergeRequestInfo._({
    required this.requestToken,
    required this.secondaryDisplayName,
    required this.secondaryIsSeller,
    required this.expiresAt,
  });

  factory PhoneAccountMergeRequestInfo({
    required String requestToken,
    required String secondaryDisplayName,
    required bool secondaryIsSeller,
    required DateTime expiresAt,
  }) = _PhoneAccountMergeRequestInfoImpl;

  factory PhoneAccountMergeRequestInfo.fromJson(
    Map<String, dynamic> jsonSerialization,
  ) {
    return PhoneAccountMergeRequestInfo(
      requestToken: jsonSerialization['requestToken'] as String,
      secondaryDisplayName: jsonSerialization['secondaryDisplayName'] as String,
      secondaryIsSeller: _isc.BoolJsonExtension.fromJson(
        jsonSerialization['secondaryIsSeller'],
      ),
      expiresAt: _isc.DateTimeJsonExtension.fromJson(
        jsonSerialization['expiresAt'],
      ),
    );
  }

  String requestToken;

  String secondaryDisplayName;

  bool secondaryIsSeller;

  DateTime expiresAt;

  /// Returns a shallow copy of this [PhoneAccountMergeRequestInfo]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  PhoneAccountMergeRequestInfo copyWith({
    String? requestToken,
    String? secondaryDisplayName,
    bool? secondaryIsSeller,
    DateTime? expiresAt,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'PhoneAccountMergeRequestInfo',
      'requestToken': requestToken,
      'secondaryDisplayName': secondaryDisplayName,
      'secondaryIsSeller': secondaryIsSeller,
      'expiresAt': expiresAt.toJson(),
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'PhoneAccountMergeRequestInfo',
      'requestToken': requestToken,
      'secondaryDisplayName': secondaryDisplayName,
      'secondaryIsSeller': secondaryIsSeller,
      'expiresAt': expiresAt.toJson(),
    };
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _PhoneAccountMergeRequestInfoImpl extends PhoneAccountMergeRequestInfo {
  _PhoneAccountMergeRequestInfoImpl({
    required String requestToken,
    required String secondaryDisplayName,
    required bool secondaryIsSeller,
    required DateTime expiresAt,
  }) : super._(
         requestToken: requestToken,
         secondaryDisplayName: secondaryDisplayName,
         secondaryIsSeller: secondaryIsSeller,
         expiresAt: expiresAt,
       );

  /// Returns a shallow copy of this [PhoneAccountMergeRequestInfo]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  PhoneAccountMergeRequestInfo copyWith({
    String? requestToken,
    String? secondaryDisplayName,
    bool? secondaryIsSeller,
    DateTime? expiresAt,
  }) {
    return PhoneAccountMergeRequestInfo(
      requestToken: requestToken ?? this.requestToken,
      secondaryDisplayName: secondaryDisplayName ?? this.secondaryDisplayName,
      secondaryIsSeller: secondaryIsSeller ?? this.secondaryIsSeller,
      expiresAt: expiresAt ?? this.expiresAt,
    );
  }
}
