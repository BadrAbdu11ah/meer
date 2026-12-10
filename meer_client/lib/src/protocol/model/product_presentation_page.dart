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
import '../model/product_presentation.dart' as _iu5581iz;

abstract class ProductPresentationPage
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  ProductPresentationPage._({
    required this.items,
    required this.hasMore,
    this.nextOffset,
  });

  factory ProductPresentationPage({
    required List<_iu5581iz.ProductPresentation> items,
    required bool hasMore,
    int? nextOffset,
  }) = _ProductPresentationPageImpl;

  factory ProductPresentationPage.fromJson(
    Map<String, dynamic> jsonSerialization,
  ) {
    return ProductPresentationPage(
      items: _ihjszy8t.Protocol()
          .deserialize<List<_iu5581iz.ProductPresentation>>(
            jsonSerialization['items'],
          ),
      hasMore: _isc.BoolJsonExtension.fromJson(jsonSerialization['hasMore']),
      nextOffset: jsonSerialization['nextOffset'] as int?,
    );
  }

  List<_iu5581iz.ProductPresentation> items;

  bool hasMore;

  int? nextOffset;

  /// Returns a shallow copy of this [ProductPresentationPage]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  ProductPresentationPage copyWith({
    List<_iu5581iz.ProductPresentation>? items,
    bool? hasMore,
    int? nextOffset,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'ProductPresentationPage',
      'items': items.toJson(valueToJson: (v) => v.toJson()),
      'hasMore': hasMore,
      if (nextOffset != null) 'nextOffset': nextOffset,
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'ProductPresentationPage',
      'items': items.toJson(valueToJson: (v) => v.toJsonForProtocol()),
      'hasMore': hasMore,
      if (nextOffset != null) 'nextOffset': nextOffset,
    };
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _ProductPresentationPageImpl extends ProductPresentationPage {
  _ProductPresentationPageImpl({
    required List<_iu5581iz.ProductPresentation> items,
    required bool hasMore,
    int? nextOffset,
  }) : super._(
         items: items,
         hasMore: hasMore,
         nextOffset: nextOffset,
       );

  /// Returns a shallow copy of this [ProductPresentationPage]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  ProductPresentationPage copyWith({
    List<_iu5581iz.ProductPresentation>? items,
    bool? hasMore,
    Object? nextOffset = _Undefined,
  }) {
    return ProductPresentationPage(
      items: items ?? this.items.map((e0) => e0.copyWith()).toList(),
      hasMore: hasMore ?? this.hasMore,
      nextOffset: nextOffset is int? ? nextOffset : this.nextOffset,
    );
  }
}
