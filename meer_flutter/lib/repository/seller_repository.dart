import 'package:fpdart/fpdart.dart';
import 'package:meer_client/meer_client.dart';
import 'package:meer_flutter/client.dart';
import 'package:meer_flutter/core/class/failure.dart';
import 'package:meer_flutter/core/error/error_mapper.dart';

class SellerRepository {
  SellerRepository({
    Future<MeerUserProfile> Function(
      String fullName,
      String? address,
      double? latitude,
      double? longitude,
    )?
    updateMyAccountProfileCall,
  }) : _updateMyAccountProfileCall =
           updateMyAccountProfileCall ?? _updateMyAccountProfileOnServer;

  final Future<MeerUserProfile> Function(
    String fullName,
    String? address,
    double? latitude,
    double? longitude,
  )
  _updateMyAccountProfileCall;

  static Future<MeerUserProfile> _updateMyAccountProfileOnServer(
    String fullName,
    String? address,
    double? latitude,
    double? longitude,
  ) {
    return client.seller.updateMyAccountProfile(
      fullName,
      address,
      latitude,
      longitude,
    );
  }

  // 1.
  /// جلب المعلومات العامة لأسرة منتجة محددة.
  Future<Either<Failure, SellerPublicInfo>> getPublicSellerInfo({
    required int sellerId,
  }) async {
    try {
      final seller = await client.seller.getPublicSellerInfo(
        sellerId,
      );

      return Right(seller);
    } catch (error, stackTrace) {
      return Left(
        mapErrorToFailure(
          error,
          fallbackMessage: 'تعذر تحميل معلومات الأسرة المنتجة. حاول مرة أخرى.',
          stackTrace: stackTrace,
        ),
      );
    }
  }

  /// التحقق من وجود بائعين في المدينة المحددة.
  Future<Either<Failure, bool>> hasSellersInCity({
    required MeerCity city,
  }) async {
    try {
      bool hasSellers;

      try {
        hasSellers = await client.seller.hasSellersInCity(city);
      } on ServerpodClientNetworkException {
        // إعادة محاولة واحدة عند فشل الاتصال بالشبكة.
        await Future<void>.delayed(
          const Duration(seconds: 1),
        );

        hasSellers = await client.seller.hasSellersInCity(city);
      }

      return Right(hasSellers);
    } catch (error, stackTrace) {
      return Left(
        mapErrorToFailure(
          error,
          fallbackMessage: 'تعذر التحقق من الأسر المنتجة. حاول مرة أخرى.',
          stackTrace: stackTrace,
        ),
      );
    }
  }

  /// تفعيل حساب البائع
  Future<Either<Failure, MeerUserProfile>> activateSeller({
    required String storeName,
    required String storeAddress,
    required MeerCity city,
    String? district,
    required double latitude,
    required double longitude,
    String? storeDescription,
    required bool offersDelivery,
    required double deliveryFee,
  }) async {
    try {
      final profile = await client.seller.activateSeller(
        storeName,
        storeDescription,
        storeAddress,
        city,
        district,
        latitude,
        longitude,
        offersDelivery,
        deliveryFee,
      );

      return Right(profile);
    } catch (error, stackTrace) {
      return Left(
        mapErrorToFailure(
          error,
          fallbackMessage: 'تعذر تفعيل البيع. حاول مرة أخرى.',
          stackTrace: stackTrace,
        ),
      );
    }
  }

  // 3.
  /// جلب ملف المستخدم الحالي.
  Future<Either<Failure, MeerUserProfile>> getMyProfile() async {
    try {
      final profile = await client.seller.getMyProfile();

      return Right(profile);
    } catch (error, stackTrace) {
      return Left(
        mapErrorToFailure(
          error,
          fallbackMessage: 'تعذر تحميل بيانات الحساب. حاول مرة أخرى.',
          stackTrace: stackTrace,
        ),
      );
    }
  }

  /// تحديث البيانات الشخصية للحساب الحالي: الاسم وعنوان التوصيل
  /// والإحداثيات الاختيارية. لا تمس حقول المتجر.
  ///
  /// إرسال `address` و`latitude`/`longitude` كقيمة null معًا يمسح
  /// موقع التوصيل المحفوظ. العنوان اليدوي مسموح دون إحداثيات.
  Future<Either<Failure, MeerUserProfile>> updateMyAccountProfile({
    required String fullName,
    String? address,
    double? latitude,
    double? longitude,
  }) async {
    try {
      final profile = await _updateMyAccountProfileCall(
        fullName,
        address,
        latitude,
        longitude,
      );

      return Right(profile);
    } catch (error, stackTrace) {
      return Left(
        mapErrorToFailure(
          error,
          fallbackMessage: 'تعذر حفظ بيانات الحساب. حاول مرة أخرى.',
          stackTrace: stackTrace,
        ),
      );
    }
  }

  // 4.
  /// حفظ موقع التوصيل في ملف المستخدم الحالي.
  Future<Either<Failure, MeerUserProfile>> updateMyDeliveryLocation({
    required String address,
    required double latitude,
    required double longitude,
  }) async {
    try {
      final profile = await client.seller.updateMyDeliveryLocation(
        address,
        latitude,
        longitude,
      );

      return Right(profile);
    } catch (error, stackTrace) {
      return Left(
        mapErrorToFailure(
          error,
          fallbackMessage: 'تعذر حفظ موقع التوصيل. حاول مرة أخرى.',
          stackTrace: stackTrace,
        ),
      );
    }
  }
}
