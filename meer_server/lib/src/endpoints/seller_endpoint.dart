import 'package:meer_server/src/generated/protocol.dart';
import 'package:serverpod/serverpod.dart';
import 'package:serverpod_auth_idp_server/core.dart';

/// أعلى رسوم توصيل تسمح بها المنصة (بالريال).
const double maxDeliveryFee = 500;

class SellerEndpoint extends Endpoint {
  @override
  bool get requireLogin => true;

  /// جلب المعلومات العامة لأسرة منتجة.
  Future<SellerPublicInfo> getPublicSellerInfo(
    Session session,
    int sellerId,
  ) async {
    final profile = await MeerUserProfile.db.findById(
      session,
      sellerId,
    );

    if (profile == null || profile.id == null || !profile.isSeller) {
      throw Exception('لم يتم العثور على الأسرة المنتجة.');
    }

    final storeName = profile.storeName?.trim();

    if (storeName == null || storeName.isEmpty) {
      throw Exception('بيانات الأسرة المنتجة غير مكتملة.');
    }

    final description = profile.storeDescription?.trim();

    return SellerPublicInfo(
      sellerId: profile.id!,
      storeName: storeName,
      storeDescription: description == null || description.isEmpty
          ? null
          : description,
      offersDelivery: profile.offersDelivery,
      deliveryFee: profile.offersDelivery ? profile.deliveryFee : 0,
    );
  }

  /// التحقق من وجود بائع واحد على الأقل في المدينة.
  Future<bool> hasSellersInCity(
    Session session,
    MeerCity city,
  ) async {
    final seller = await MeerUserProfile.db.findFirstRow(
      session,
      where: (user) => user.isSeller.equals(true) & user.storeCity.equals(city),
    );

    return seller != null;
  }

  /// تفعيل البيع وحفظ بيانات المتجر للمستخدم الحالي.
  Future<MeerUserProfile> activateSeller(
    Session session,
    String storeName,
    String? storeDescription,
    String storeAddress,
    MeerCity storeCity,
    String? storeDistrict,
    double latitude,
    double longitude,
    bool offersDelivery,
    double deliveryFee,
  ) async {
    // استخراج هوية المستخدم من جلسة المصادقة.
    final authUserId = session.authenticated?.authUserId;

    if (authUserId == null) {
      throw Exception('يجب تسجيل الدخول أولاً.');
    }

    // جلب ملف التطبيق المرتبط بحساب المصادقة الحالي.
    final profile = await MeerUserProfile.db.findFirstRow(
      session,
      where: (user) => user.authUserId.equals(authUserId),
    );

    if (profile == null || profile.id == null) {
      throw Exception(
        'لم يتم العثور على ملف المستخدم. أكمل تسجيل حسابك أولاً.',
      );
    }

    // التحقق من البيانات المطلوبة.
    final normalizedStoreName = storeName.trim();
    final normalizedAddress = storeAddress.trim();

    if (normalizedStoreName.isEmpty) {
      throw FormatException('اسم الأسرة المنتجة مطلوب.');
    }

    if (normalizedAddress.isEmpty) {
      throw FormatException('عنوان الاستلام مطلوب.');
    }

    if (!latitude.isFinite || latitude < -90 || latitude > 90) {
      throw FormatException('إحداثيات الموقع غير صحيحة.');
    }

    if (!longitude.isFinite || longitude < -180 || longitude > 180) {
      throw FormatException('إحداثيات الموقع غير صحيحة.');
    }

    if (!deliveryFee.isFinite ||
        deliveryFee < 0 ||
        deliveryFee > maxDeliveryFee) {
      throw FormatException(
        'رسوم التوصيل يجب أن تكون بين 0 و${maxDeliveryFee.toStringAsFixed(0)} ريال.',
      );
    }

    // حفظ بيانات المتجر في ملف المستخدم الحالي.
    profile.storeName = normalizedStoreName;
    profile.storeDescription = storeDescription?.trim();
    profile.storeAddress = normalizedAddress;
    profile.storeCity = storeCity;

    final normalizedDistrict = storeDistrict?.trim();

    profile.storeDistrict =
        normalizedDistrict == null || normalizedDistrict.isEmpty
        ? null
        : normalizedDistrict;

    profile.storeLatitude = latitude;
    profile.storeLongitude = longitude;

    // حفظ إعدادات التوصيل.
    profile.offersDelivery = offersDelivery;
    profile.deliveryFee = offersDelivery ? deliveryFee : 0;

    // تفعيل البيع دون تغيير هوية المستخدم أو تعطيل الشراء.
    profile.isSeller = true;

    return await MeerUserProfile.db.updateRow(
      session,
      profile,
    );
  }

  /// جلب ملف المستخدم الحالي.
  Future<MeerUserProfile> getMyProfile(
    Session session,
  ) async {
    final authUserId = session.authenticated?.authUserId;

    if (authUserId == null) {
      throw Exception('يجب تسجيل الدخول أولاً.');
    }

    final profile = await MeerUserProfile.db.findFirstRow(
      session,
      where: (user) => user.authUserId.equals(authUserId),
    );

    if (profile == null || profile.id == null) {
      throw Exception(
        'لم يتم العثور على ملف المستخدم.',
      );
    }

    return profile;
  }

  /// حفظ موقع التوصيل في ملف المستخدم الحالي لاستخدامه في الطلبات القادمة.
  Future<MeerUserProfile> updateMyDeliveryLocation(
    Session session,
    String address,
    double latitude,
    double longitude,
  ) async {
    final profile = await getMyProfile(session);

    final normalizedAddress = address.trim();

    if (normalizedAddress.isEmpty) {
      throw FormatException('عنوان التوصيل مطلوب.');
    }

    if (!latitude.isFinite || latitude < -90 || latitude > 90) {
      throw FormatException('إحداثيات الموقع غير صحيحة.');
    }

    if (!longitude.isFinite || longitude < -180 || longitude > 180) {
      throw FormatException('إحداثيات الموقع غير صحيحة.');
    }

    profile.address = normalizedAddress;
    profile.latitude = latitude;
    profile.longitude = longitude;

    return await MeerUserProfile.db.updateRow(session, profile);
  }
}
