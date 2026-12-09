import 'package:meer_server/src/generated/protocol.dart';

class CartErrors {
  static MeerException productDataUnavailable() => MeerException(
    code: 'CART_PRODUCT_DATA_UNAVAILABLE',
    message: 'تعذر تحميل بيانات أحد المنتجات الموجودة في السلة.',
  );

  static MeerException incompleteData() => MeerException(
    code: 'CART_DATA_INCOMPLETE',
    message: 'توجد بيانات غير مكتملة في السلة.',
  );

  static MeerException invalidQuantity() => MeerException(
    code: 'CART_INVALID_QUANTITY',
    message: 'الكمية يجب أن تكون أكبر من صفر.',
  );

  static MeerException productNotFound() => MeerException(
    code: 'CART_PRODUCT_NOT_FOUND',
    message: 'المنتج غير موجود.',
  );

  static MeerException productUnavailable() => MeerException(
    code: 'CART_PRODUCT_UNAVAILABLE',
    message: 'المنتج غير متاح للبيع حاليًا.',
  );

  static MeerException ownProduct() => MeerException(
    code: 'CART_OWN_PRODUCT',
    message: 'لا يمكنك إضافة منتجات متجرك إلى السلة.',
  );

  static MeerException multipleSellers() => MeerException(
    code: 'CART_MULTIPLE_SELLERS',
    message:
        'السلة تحتوي على منتجات أسرة أخرى. أفرغ السلة أولاً لإضافة هذا المنتج.',
  );

  static MeerException productNoLongerExists() => MeerException(
    code: 'CART_PRODUCT_NOT_FOUND',
    message: 'المنتج لم يعد موجودًا.',
  );
}
