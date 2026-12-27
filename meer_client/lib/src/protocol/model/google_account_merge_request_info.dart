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

abstract class GoogleAccountMergeRequestInfo
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  GoogleAccountMergeRequestInfo._({
    required this.requestToken,
    required this.primaryDisplayName,
    required this.primaryIsSeller,
    required this.expiresAt,
  });

  factory GoogleAccountMergeRequestInfo({
    required String requestToken,
    required String primaryDisplayName,
    required bool primaryIsSeller,
    required DateTime expiresAt,
  }) = _GoogleAccountMergeRequestInfoImpl;

  factory GoogleAccountMergeRequestInfo.fromJson(
    Map<String, dynamic> jsonSerialization,
  ) {
    return GoogleAccountMergeRequestInfo(
      requestToken: jsonSerialization['requestToken'] as String,
      primaryDisplayName: jsonSerialization['primaryDisplayName'] as String,
      primaryIsSeller: _isc.BoolJsonExtension.fromJson(
        jsonSerialization['primaryIsSeller'],
      ),
      expiresAt: _isc.DateTimeJsonExtension.fromJson(
        jsonSerialization['expiresAt'],
      ),
    );
  }

  String requestToken;

  String primaryDisplayName;

  bool primaryIsSeller;

  DateTime expiresAt;

  /// Returns a shallow copy of this [GoogleAccountMergeRequestInfo]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  GoogleAccountMergeRequestInfo copyWith({
    String? requestToken,
    String? primaryDisplayName,
    bool? primaryIsSeller,
    DateTime? expiresAt,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'GoogleAccountMergeRequestInfo',
      'requestToken': requestToken,
      'primaryDisplayName': primaryDisplayName,
      'primaryIsSeller': primaryIsSeller,
      'expiresAt': expiresAt.toJson(),
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'GoogleAccountMergeRequestInfo',
      'requestToken': requestToken,
      'primaryDisplayName': primaryDisplayName,
      'primaryIsSeller': primaryIsSeller,
      'expiresAt': expiresAt.toJson(),
    };
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _GoogleAccountMergeRequestInfoImpl extends GoogleAccountMergeRequestInfo {
  _GoogleAccountMergeRequestInfoImpl({
    required String requestToken,
    required String primaryDisplayName,
    required bool primaryIsSeller,
    required DateTime expiresAt,
  }) : super._(
         requestToken: requestToken,
         primaryDisplayName: primaryDisplayName,
         primaryIsSeller: primaryIsSeller,
         expiresAt: expiresAt,
       );

  /// Returns a shallow copy of this [GoogleAccountMergeRequestInfo]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  GoogleAccountMergeRequestInfo copyWith({
    String? requestToken,
    String? primaryDisplayName,
    bool? primaryIsSeller,
    DateTime? expiresAt,
  }) {
    return GoogleAccountMergeRequestInfo(
      requestToken: requestToken ?? this.requestToken,
      primaryDisplayName: primaryDisplayName ?? this.primaryDisplayName,
      primaryIsSeller: primaryIsSeller ?? this.primaryIsSeller,
      expiresAt: expiresAt ?? this.expiresAt,
    );
  }
}
