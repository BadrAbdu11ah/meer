import 'package:meer_server/src/generated/protocol.dart';

class ProductErrors {
  static MeerException invalidPageLimit() => MeerException(
    code: 'PRODUCT_INVALID_PAGE_LIMIT',
    message: 'حد الصفحة يجب أن يكون 1 على الأقل.',
  );

  static MeerException invalidPageOffset() => MeerException(
    code: 'PRODUCT_INVALID_PAGE_OFFSET',
    message: 'إزاحة الصفحة غير صحيحة.',
  );

  static MeerException nameRequiredForCreation() => MeerException(
    code: 'PRODUCT_NAME_REQUIRED',
    message: 'اسم المنتج لا يمكن أن يكون فارغاً.',
  );

  static MeerException nameRequiredForUpdate() => MeerException(
    code: 'PRODUCT_NAME_REQUIRED',
    message: 'اسم المنتج لا يمكن أن يكون فارغًا.',
  );

  static MeerException positivePriceRequired() => MeerException(
    code: 'PRODUCT_PRICE_INVALID',
    message: 'سعر المنتج يجب أن يكون أكبر من صفر.',
  );

  static MeerException positivePriceRequiredForUpdate() => MeerException(
    code: 'PRODUCT_PRICE_INVALID',
    message: 'يجب أن يكون السعر أكبر من صفر.',
  );

  static MeerException invalidId() => MeerException(
    code: 'PRODUCT_INVALID_ID',
    message: 'معرّف المنتج غير صالح.',
  );

  static MeerException notFound() => MeerException(
    code: 'PRODUCT_NOT_FOUND',
    message: 'المنتج غير موجود.',
  );

  static MeerException linkedToOrder() => MeerException(
    code: 'PRODUCT_HAS_ORDER_HISTORY',
    message: 'لا يمكن حذف منتج مرتبط بطلب سابق. يمكنك إيقاف عرضه بدلًا من ذلك.',
  );
}
