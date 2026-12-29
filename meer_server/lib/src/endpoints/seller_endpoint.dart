import 'package:meer_server/src/auth/auth_errors.dart';
import 'package:meer_server/src/errors/seller_errors.dart';
import 'package:meer_server/src/generated/protocol.dart';
import 'package:meer_server/src/services/phone_identity_service.dart';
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
      throw SellerErrors.notFound();
    }

    final storeName = profile.storeName?.trim();

    if (storeName == null || storeName.isEmpty) {
      throw SellerErrors.profileIncomplete();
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
      throw AuthErrors.loginRequired();
    }

    // جلب ملف التطبيق المرتبط بحساب المصادقة الحالي.
    final profile = await MeerUserProfile.db.findFirstRow(
      session,
      where: (user) => user.authUserId.equals(authUserId),
    );

    if (profile == null || profile.id == null) {
      throw AuthErrors.profileRegistrationIncomplete();
    }

    // لا يمكن تفعيل البيع بدون هوية هاتف موثقة عبر PhoneAuthAccount.
    // رقم الملف الشخصي وحده — حتى لو طابق الصيغة — لا يثبت
    // التوثيق، ويجب أن يتسق مع رقم الهوية عند وجوده.
    final phoneAccount = await PhoneIdentityService().findVerifiedPhoneAccount(
      session,
      authUserId: authUserId,
    );

    if (phoneAccount == null) {
      throw SellerErrors.phoneNotVerified();
    }

    final profilePhone = profile.phone.trim();

    if (profilePhone.isNotEmpty && profilePhone != phoneAccount.phone.trim()) {
      throw SellerErrors.phoneNotVerified();
    }

    // التحقق من البيانات المطلوبة.
    final normalizedStoreName = storeName.trim();
    final normalizedAddress = storeAddress.trim();

    if (normalizedStoreName.isEmpty) {
      throw SellerErrors.nameRequired();
    }

    if (normalizedAddress.isEmpty) {
      throw SellerErrors.pickupAddressRequired();
    }

    if (!latitude.isFinite || latitude < -90 || latitude > 90) {
      throw SellerErrors.invalidLocation();
    }

    if (!longitude.isFinite || longitude < -180 || longitude > 180) {
      throw SellerErrors.invalidLocation();
    }

    if (!deliveryFee.isFinite ||
        deliveryFee < 0 ||
        deliveryFee > maxDeliveryFee) {
      throw SellerErrors.deliveryFeeOutOfRange(maxDeliveryFee);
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
      throw AuthErrors.loginRequired();
    }

    final profile = await MeerUserProfile.db.findFirstRow(
      session,
      where: (user) => user.authUserId.equals(authUserId),
    );

    if (profile == null || profile.id == null) {
      throw AuthErrors.profileNotFound();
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
      throw SellerErrors.deliveryAddressRequired();
    }

    if (!latitude.isFinite || latitude < -90 || latitude > 90) {
      throw SellerErrors.invalidLocation();
    }

    if (!longitude.isFinite || longitude < -180 || longitude > 180) {
      throw SellerErrors.invalidLocation();
    }

    profile.address = normalizedAddress;
    profile.latitude = latitude;
    profile.longitude = longitude;

    return await MeerUserProfile.db.updateRow(session, profile);
  }

  /// تحديث البيانات الشخصية للحساب الحالي: الاسم وعنوان التوصيل
  /// والإحداثيات الاختيارية.
  ///
  /// تُستخدم هذه العملية من شاشة تعديل معلومات الحساب، وهي متاحة
  /// للعملاء والبائعين على حد سواء. لا تمس حقول المتجر
  /// (`store*`) ولا بيانات الدخول (`phone`/`email`/`role`/`isSeller`).
  ///
  /// قواعد التحقق:
  /// - الاسم مطلوب بعد إزالة المسافات الزائدة.
  /// - العنوان الفارغ يُعامل كقيمة null.
  /// - الإحداثيات يجب أن تأتي معًا أو تُرسلا كلتاهما null.
  /// - إرسال عنوان وإحداثيات null معًا يمسح موقع التوصيل المحفوظ.
  /// - العنوان اليدوي مسموح دون إحداثيات.
  Future<MeerUserProfile> updateMyAccountProfile(
    Session session,
    String fullName,
    String? address,
    double? latitude,
    double? longitude,
  ) async {
    final profile = await getMyProfile(session);

    final normalizedName = fullName.trim();

    if (normalizedName.isEmpty) {
      throw AuthErrors.fullNameRequired();
    }

    final normalizedAddress = address?.trim();
    final hasAddress =
        normalizedAddress != null && normalizedAddress.isNotEmpty;

    final hasLatitude = latitude != null;
    final hasLongitude = longitude != null;

    if (hasLatitude != hasLongitude) {
      throw SellerErrors.invalidLocation();
    }

    if (hasLatitude && hasLongitude) {
      if (!latitude.isFinite ||
          latitude < -90 ||
          latitude > 90 ||
          !longitude.isFinite ||
          longitude < -180 ||
          longitude > 180) {
        throw SellerErrors.invalidLocation();
      }
    }

    // نحدّث الحقول الشخصية فقط؛ بقية الحقول تبقى كما هي.
    profile.fullName = normalizedName;
    profile.address = hasAddress ? normalizedAddress : null;
    profile.latitude = hasLatitude ? latitude : null;
    profile.longitude = hasLongitude ? longitude : null;

    return await MeerUserProfile.db.updateRow(session, profile);
  }
}
