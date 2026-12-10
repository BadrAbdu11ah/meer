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
import '../model/product.dart' as _im4wswb6;

abstract class ProductPage
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  ProductPage._({
    required this.items,
    required this.hasMore,
    this.nextOffset,
  });

  factory ProductPage({
    required List<_im4wswb6.Product> items,
    required bool hasMore,
    int? nextOffset,
  }) = _ProductPageImpl;

  factory ProductPage.fromJson(Map<String, dynamic> jsonSerialization) {
    return ProductPage(
      items: _ihjszy8t.Protocol().deserialize<List<_im4wswb6.Product>>(
        jsonSerialization['items'],
      ),
      hasMore: _isc.BoolJsonExtension.fromJson(jsonSerialization['hasMore']),
      nextOffset: jsonSerialization['nextOffset'] as int?,
    );
  }

  List<_im4wswb6.Product> items;

  bool hasMore;

  int? nextOffset;

  /// Returns a shallow copy of this [ProductPage]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  ProductPage copyWith({
    List<_im4wswb6.Product>? items,
    bool? hasMore,
    int? nextOffset,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'ProductPage',
      'items': items.toJson(valueToJson: (v) => v.toJson()),
      'hasMore': hasMore,
      if (nextOffset != null) 'nextOffset': nextOffset,
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'ProductPage',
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

class _ProductPageImpl extends ProductPage {
  _ProductPageImpl({
    required List<_im4wswb6.Product> items,
    required bool hasMore,
    int? nextOffset,
  }) : super._(
         items: items,
         hasMore: hasMore,
         nextOffset: nextOffset,
       );

  /// Returns a shallow copy of this [ProductPage]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  ProductPage copyWith({
    List<_im4wswb6.Product>? items,
    bool? hasMore,
    Object? nextOffset = _Undefined,
  }) {
    return ProductPage(
      items: items ?? this.items.map((e0) => e0.copyWith()).toList(),
      hasMore: hasMore ?? this.hasMore,
      nextOffset: nextOffset is int? ? nextOffset : this.nextOffset,
    );
  }
}
