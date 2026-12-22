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

abstract class LinkedAuthMethods
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  LinkedAuthMethods._({
    required this.phoneLinked,
    required this.googleLinked,
  });

  factory LinkedAuthMethods({
    required bool phoneLinked,
    required bool googleLinked,
  }) = _LinkedAuthMethodsImpl;

  factory LinkedAuthMethods.fromJson(Map<String, dynamic> jsonSerialization) {
    return LinkedAuthMethods(
      phoneLinked: _isc.BoolJsonExtension.fromJson(
        jsonSerialization['phoneLinked'],
      ),
      googleLinked: _isc.BoolJsonExtension.fromJson(
        jsonSerialization['googleLinked'],
      ),
    );
  }

  bool phoneLinked;

  bool googleLinked;

  /// Returns a shallow copy of this [LinkedAuthMethods]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  LinkedAuthMethods copyWith({
    bool? phoneLinked,
    bool? googleLinked,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'LinkedAuthMethods',
      'phoneLinked': phoneLinked,
      'googleLinked': googleLinked,
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'LinkedAuthMethods',
      'phoneLinked': phoneLinked,
      'googleLinked': googleLinked,
    };
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _LinkedAuthMethodsImpl extends LinkedAuthMethods {
  _LinkedAuthMethodsImpl({
    required bool phoneLinked,
    required bool googleLinked,
  }) : super._(
         phoneLinked: phoneLinked,
         googleLinked: googleLinked,
       );

  /// Returns a shallow copy of this [LinkedAuthMethods]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  LinkedAuthMethods copyWith({
    bool? phoneLinked,
    bool? googleLinked,
  }) {
    return LinkedAuthMethods(
      phoneLinked: phoneLinked ?? this.phoneLinked,
      googleLinked: googleLinked ?? this.googleLinked,
    );
  }
}
