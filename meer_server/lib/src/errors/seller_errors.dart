import 'package:meer_server/src/generated/protocol.dart';

class SellerErrors {
  static MeerException notFound() => MeerException(
    code: 'SELLER_NOT_FOUND',
    message: 'لم يتم العثور على الأسرة المنتجة.',
  );

  static MeerException profileIncomplete() => MeerException(
    code: 'SELLER_PROFILE_INCOMPLETE',
    message: 'بيانات الأسرة المنتجة غير مكتملة.',
  );

  static MeerException permissionRequiredForOrders() => MeerException(
    code: 'SELLER_PERMISSION_REQUIRED',
    message: 'يجب تفعيل صلاحية البيع أولاً.',
  );

  static MeerException permissionRequiredForProducts() => MeerException(
    code: 'SELLER_PERMISSION_REQUIRED',
    message: 'يجب تفعيل صلاحية البيع قبل إدارة المنتجات.',
  );

  static MeerException permissionRequiredForImages() => MeerException(
    code: 'SELLER_PERMISSION_REQUIRED',
    message: 'يجب تفعيل صلاحية البيع قبل رفع الصور.',
  );

  static MeerException unavailableForOrders() => MeerException(
    code: 'SELLER_UNAVAILABLE',
    message: 'الأسرة المنتجة غير متاحة لاستقبال الطلبات.',
  );

  static MeerException pickupAddressMissing() => MeerException(
    code: 'SELLER_PICKUP_ADDRESS_MISSING',
    message: 'الأسرة لم تحدد عنوان الاستلام بعد.',
  );

  static MeerException deliveryFeeInvalid() => MeerException(
    code: 'SELLER_DELIVERY_FEE_INVALID',
    message: 'رسوم التوصيل المحددة من الأسرة غير صالحة.',
  );

  static MeerException pickupAddressMissingForAcceptance() => MeerException(
    code: 'SELLER_PICKUP_ADDRESS_MISSING',
    message: 'تعذر قبول الطلب؛ لم يتم تحديد عنوان الاستلام.',
  );

  static MeerException nameRequired() => MeerException(
    code: 'SELLER_NAME_REQUIRED',
    message: 'اسم الأسرة المنتجة مطلوب.',
  );

  static MeerException pickupAddressRequired() => MeerException(
    code: 'SELLER_PICKUP_ADDRESS_REQUIRED',
    message: 'عنوان الاستلام مطلوب.',
  );

  static MeerException deliveryAddressRequired() => MeerException(
    code: 'SELLER_DELIVERY_ADDRESS_REQUIRED',
    message: 'عنوان التوصيل مطلوب.',
  );

  static MeerException invalidLocation() => MeerException(
    code: 'SELLER_LOCATION_INVALID',
    message: 'إحداثيات الموقع غير صحيحة.',
  );

  static MeerException deliveryFeeOutOfRange(double maxFee) => MeerException(
    code: 'SELLER_DELIVERY_FEE_INVALID',
    message:
        'رسوم التوصيل يجب أن تكون بين 0 و${maxFee.toStringAsFixed(0)} ريال.',
  );

  static MeerException phoneNotVerified() => MeerException(
    code: 'SELLER_PHONE_NOT_VERIFIED',
    message: 'يجب توثيق رقم هاتفك قبل تفعيل البيع.',
  );
}
