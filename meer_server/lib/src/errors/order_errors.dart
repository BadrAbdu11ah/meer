import 'package:meer_server/src/generated/protocol.dart';

class OrderErrors {
  static MeerException phoneNotVerified() => MeerException(
    code: 'ORDER_PHONE_NOT_VERIFIED',
    message: 'يجب توثيق رقم جوالك قبل إتمام الطلب.',
  );

  static MeerException emptyOrder() => MeerException(
    code: 'ORDER_EMPTY',
    message: 'لا يمكن إنشاء طلب بدون منتجات.',
  );

  static MeerException invalidFulfillmentMethod() => MeerException(
    code: 'ORDER_INVALID_FULFILLMENT_METHOD',
    message: 'طريقة تنفيذ الطلب غير صحيحة.',
  );

  static MeerException deliveryAddressRequired() => MeerException(
    code: 'ORDER_DELIVERY_ADDRESS_REQUIRED',
    message: 'عنوان التوصيل مطلوب.',
  );

  static MeerException incompleteCoordinates() => MeerException(
    code: 'ORDER_INCOMPLETE_COORDINATES',
    message: 'يجب تحديد إحداثيات الموقع كاملة.',
  );

  static MeerException invalidLatitude() => MeerException(
    code: 'ORDER_INVALID_LATITUDE',
    message: 'خط العرض غير صحيح.',
  );

  static MeerException invalidLongitude() => MeerException(
    code: 'ORDER_INVALID_LONGITUDE',
    message: 'خط الطول غير صحيح.',
  );

  static MeerException invalidProductId() => MeerException(
    code: 'ORDER_INVALID_PRODUCT_ID',
    message: 'معرّف أحد المنتجات غير صحيح.',
  );

  static MeerException invalidQuantity() => MeerException(
    code: 'ORDER_INVALID_QUANTITY',
    message: 'يجب أن تكون كمية المنتج أكبر من صفر.',
  );

  static MeerException quantityOutOfRange() => MeerException(
    code: 'ORDER_INVALID_QUANTITY',
    message: 'كمية المنتج غير صحيحة.',
  );

  static MeerException productNotFound() => MeerException(
    code: 'ORDER_PRODUCT_NOT_FOUND',
    message: 'أحد المنتجات لم يعد موجودًا.',
  );

  static MeerException productUnavailable(String productName) => MeerException(
    code: 'ORDER_PRODUCT_UNAVAILABLE',
    message: 'المنتج "$productName" غير متاح للبيع حاليًا.',
  );

  static MeerException invalidProductPrice(String productName) => MeerException(
    code: 'ORDER_PRODUCT_PRICE_INVALID',
    message: 'سعر المنتج "$productName" غير صالح.',
  );

  static MeerException multipleSellers() => MeerException(
    code: 'ORDER_MULTIPLE_SELLERS',
    message: 'يجب أن تحتوي السلة على منتجات أسرة واحدة.',
  );

  static MeerException invalidLineTotal() => MeerException(
    code: 'ORDER_LINE_TOTAL_INVALID',
    message: 'قيمة أحد عناصر الطلب غير صالحة.',
  );

  static MeerException invalidProductsSubtotal() => MeerException(
    code: 'ORDER_SUBTOTAL_INVALID',
    message: 'إجمالي المنتجات غير صالح.',
  );

  static MeerException ownStoreOrder() => MeerException(
    code: 'ORDER_OWN_STORE',
    message: 'لا يمكنك طلب منتجات من متجرك.',
  );

  static MeerException deliveryNotAvailable() => MeerException(
    code: 'ORDER_DELIVERY_UNAVAILABLE',
    message: 'هذه الأسرة لا توفر خدمة التوصيل.',
  );

  static MeerException invalidTotal() => MeerException(
    code: 'ORDER_TOTAL_INVALID',
    message: 'إجمالي الطلب غير صالح.',
  );

  static MeerException invalidOrderId() => MeerException(
    code: 'ORDER_INVALID_ID',
    message: 'رقم الطلب غير صحيح.',
  );

  static MeerException notFound() => MeerException(
    code: 'ORDER_NOT_FOUND',
    message: 'لم يتم العثور على الطلب.',
  );

  static MeerException invalidTransition() => MeerException(
    code: 'ORDER_INVALID_TRANSITION',
    message: 'لا يمكن تغيير حالة الطلب في وضعه الحالي.',
  );
}
