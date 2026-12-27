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
import '../model/phone_account_merge_request_info.dart' as _ivmdkgqc;
import '../model/phone_link_status.dart' as _iur36whj;

abstract class PhoneLinkVerificationResult
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  PhoneLinkVerificationResult._({
    required this.status,
    this.mergeRequest,
  });

  factory PhoneLinkVerificationResult({
    required _iur36whj.PhoneLinkStatus status,
    _ivmdkgqc.PhoneAccountMergeRequestInfo? mergeRequest,
  }) = _PhoneLinkVerificationResultImpl;

  factory PhoneLinkVerificationResult.fromJson(
    Map<String, dynamic> jsonSerialization,
  ) {
    return PhoneLinkVerificationResult(
      status: _iur36whj.PhoneLinkStatus.fromJson(
        (jsonSerialization['status'] as String),
      ),
      mergeRequest: jsonSerialization['mergeRequest'] == null
          ? null
          : _ihjszy8t.Protocol()
                .deserialize<_ivmdkgqc.PhoneAccountMergeRequestInfo>(
                  jsonSerialization['mergeRequest'],
                ),
    );
  }

  _iur36whj.PhoneLinkStatus status;

  _ivmdkgqc.PhoneAccountMergeRequestInfo? mergeRequest;

  /// Returns a shallow copy of this [PhoneLinkVerificationResult]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  PhoneLinkVerificationResult copyWith({
    _iur36whj.PhoneLinkStatus? status,
    _ivmdkgqc.PhoneAccountMergeRequestInfo? mergeRequest,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'PhoneLinkVerificationResult',
      'status': status.toJson(),
      if (mergeRequest != null) 'mergeRequest': mergeRequest?.toJson(),
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'PhoneLinkVerificationResult',
      'status': status.toJson(),
      if (mergeRequest != null)
        'mergeRequest': mergeRequest?.toJsonForProtocol(),
    };
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _PhoneLinkVerificationResultImpl extends PhoneLinkVerificationResult {
  _PhoneLinkVerificationResultImpl({
    required _iur36whj.PhoneLinkStatus status,
    _ivmdkgqc.PhoneAccountMergeRequestInfo? mergeRequest,
  }) : super._(
         status: status,
         mergeRequest: mergeRequest,
       );

  /// Returns a shallow copy of this [PhoneLinkVerificationResult]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  PhoneLinkVerificationResult copyWith({
    _iur36whj.PhoneLinkStatus? status,
    Object? mergeRequest = _Undefined,
  }) {
    return PhoneLinkVerificationResult(
      status: status ?? this.status,
      mergeRequest: mergeRequest is _ivmdkgqc.PhoneAccountMergeRequestInfo?
          ? mergeRequest
          : this.mergeRequest?.copyWith(),
    );
  }
}
