import 'package:flutter/foundation.dart';
import 'package:fpdart/fpdart.dart';
import 'package:meer_client/meer_client.dart';
import 'package:meer_flutter/client.dart';
import 'package:meer_flutter/core/class/failure.dart';
import 'package:meer_flutter/core/error/error_mapper.dart';
import 'package:meer_flutter/core/services/google_id_token_provider.dart';
import 'package:serverpod_auth_idp_flutter/serverpod_auth_idp_flutter.dart';

/// العملية التي حدث فيها الخطأ، لاختيار الرسالة العامة المناسبة.
enum AuthAction { googleSignIn, sendOtp, verifyOtp, linkPhone, linkGoogle }

/// يحوّل أي خطأ في عمليات المصادقة إلى رسالة عربية آمنة للمستخدم.
///
/// - أخطاء المصادقة المعروفة تُحافظ على رسائلها الآمنة ورموزها.
/// - أخطاء الشبكة تظهر كمشكلة اتصال.
/// - أي شيء آخر (بما فيه رمز غير معروف) يظهر كرسالة عامة، ولا يُعرض نص
///   الاستثناء أو رسالة الخادم للمستخدم أبدًا.
@visibleForTesting
Failure mapAuthError(
  Object error,
  AuthAction action, {
  StackTrace? stackTrace,
}) {
  if (error is Failure) return error;

  if (error is MeerException) {
    final knownMessage = switch (error.code) {
      'OTP_RATE_LIMITED' =>
        'محاولات كثيرة. يرجى الانتظار قليلًا ثم المحاولة مرة أخرى.',
      'INVALID_PHONE_OTP' => 'رمز التحقق غير صحيح أو انتهت صلاحيته.',
      'INVALID_PHONE_FORMAT' => 'صيغة رقم الهاتف غير صحيحة.',
      'PHONE_ALREADY_IN_USE' => 'رقم الهاتف مرتبط بحساب آخر.',
      'ACCOUNT_ALREADY_HAS_PHONE' =>
        'هذا الحساب مرتبط برقم هاتف آخر، ولا يمكن تغييره من هنا.',
      'INVALID_GOOGLE_TOKEN' =>
        'تعذر التحقق من حساب Google. حاول مرة أخرى.',
      'PHONE_NOT_VERIFIED' =>
        'يجب توثيق رقم الهاتف قبل ربط حساب Google.',
      'GOOGLE_ACCOUNT_ALREADY_IN_USE' => 'حساب Google مرتبط بمستخدم آخر.',
      'ACCOUNT_ALREADY_HAS_GOOGLE' =>
        'هذا الحساب مرتبط بحساب Google آخر بالفعل.',
      _ => null,
    };

    if (knownMessage != null) {
      return AuthFailure(knownMessage, code: error.code);
    }

    if (const {
      'AUTHENTICATION_REQUIRED',
      'AUTH_USER_PROFILE_NOT_FOUND',
      'AUTH_ACCOUNT_BLOCKED',
      'PHONE_ACCOUNT_LINK_REQUIRED',
    }.contains(error.code)) {
      final message = error.message.trim();
      return AuthFailure(
        message.isEmpty ? _fallbackMessage(action) : message,
        code: error.code,
      );
    }

    logErrorForDebug(error, stackTrace);
    return ServerFailure(
      _fallbackMessage(action),
      code: error.code,
    );
  }

  final mapped = mapErrorToFailure(
    error,
    fallbackMessage: _fallbackMessage(action),
    stackTrace: stackTrace,
  );
  if (mapped is OfflineFailure) {
    return mapped;
  }

  return ServerFailure(
    _fallbackMessage(action),
    code: mapped.code,
  );
}

String _fallbackMessage(AuthAction action) {
  return switch (action) {
    AuthAction.googleSignIn => 'تعذر تسجيل الدخول. حاول مرة أخرى.',
    AuthAction.sendOtp => smsSendFailedMessage,
    AuthAction.verifyOtp => 'تعذر إتمام تسجيل الدخول. حاول مرة أخرى.',
    AuthAction.linkPhone => 'تعذر توثيق رقم الهاتف. حاول مرة أخرى.',
    AuthAction.linkGoogle => 'تعذر ربط حساب Google. حاول مرة أخرى.',
  };
}

/// الخادم قبِل الطلب لكن مزود الرسائل لم يؤكد الإرسال. الرقم نفسه سليم،
/// فلا نطلب من المستخدم التأكد من رقمه.
@visibleForTesting
const smsSendFailedMessage =
    'تعذر إرسال رمز التحقق حاليًا. يرجى المحاولة بعد قليل.';

/// نتيجة عملية ربط حساب Google بالحساب الحالي.
///
/// تفرّق بين النجاح والإلغاء والفشل حتى لا تُعامل إلغاء اختيار
/// الحساب كخطأ ولا يُعرض للمستخدم نص استثناء خام.
sealed class GoogleLinkResult {
  const GoogleLinkResult();
}

/// تم ربط هوية Google بالحساب الحالي بنجاح.
final class GoogleLinkSucceeded extends GoogleLinkResult {
  const GoogleLinkSucceeded(this.methods);

  /// طرق تسجيل الدخول بعد الربط كما أعادها الخادم.
  final LinkedAuthMethods methods;
}

/// ألغى المستخدم اختيار حساب Google؛ لم يُستدعَ الخادم.
final class GoogleLinkCancelled extends GoogleLinkResult {
  const GoogleLinkCancelled();
}

/// فشل الربط لسبب معروف أو غير متوقع؛ الرسالة آمنة للعرض.
final class GoogleLinkFailed extends GoogleLinkResult {
  const GoogleLinkFailed(this.failure);

  final Failure failure;
}

class AuthRepository {
  AuthRepository({
    GoogleIdTokenProvider? googleIdTokenProvider,
    Future<LinkedAuthMethods> Function(String idToken)? googleAccountLinker,
  }) : _googleIdTokenProvider =
           googleIdTokenProvider ?? const GoogleSignInIdTokenProvider(),
       _googleAccountLinker =
           googleAccountLinker ??
           ((idToken) => client.appAuth.linkGoogleAccount(idToken));

  final GoogleIdTokenProvider _googleIdTokenProvider;
  final Future<LinkedAuthMethods> Function(String idToken) _googleAccountLinker;
  var _googleLinkInProgress = false;

  /// تسجيل الدخول بحساب جوجل وإرجاع ملف تعريف المستخدم (UserProfileModel)
  Future<Either<Failure, MeerUserProfile>> signInWithGoogle() async {
    GoogleAuthController? googleController;

    try {
      final controller = googleController = GoogleAuthController(
        client: client,
      );

      await controller.signIn();

      if (controller.isAuthenticated || client.auth.isAuthenticated) {
        final appUser = await client.appAuth.syncGoogleUser();

        return Right(appUser);
      }

      // لا نعرض controller.errorMessage لأنه نص الاستثناء الخام.
      return const Left(
        AuthFailure('فشل تسجيل الدخول أو تم إلغاؤه'),
      );
    } catch (error, stackTrace) {
      return Left(
        mapAuthError(error, AuthAction.googleSignIn, stackTrace: stackTrace),
      );
    } finally {
      googleController?.dispose();
    }
  }

  // // 1. إرسال رمز الـ OTP عبر الـ Endpoint المخصص في السيرفر
  Future<Either<Failure, bool>> sendOtp({required String phone}) async {
    try {
      // // استدعاء نقطة الاتصال الخاصة بإرسال الكود
      final isSent = await client.appAuth.sendOtp(phone);

      if (isSent) {
        return const Right(true);
      }

      // الرقم غير الصالح وتجاوز الحدود يصلان كـ MeerException، فالقيمة false
      // تعني فشل مزود الرسائل فقط.
      return const Left(ServerFailure(smsSendFailedMessage));
    } catch (error, stackTrace) {
      return Left(
        mapAuthError(error, AuthAction.sendOtp, stackTrace: stackTrace),
      );
    }
  }

  /// فحص توفر رقم الهاتف للربط بالحساب الحالي قبل إرسال OTP.
  /// لا يرسل رسائل ولا يستهلك حدود المحاولات.
  Future<Either<Failure, bool>> checkPhoneAvailableForLink({
    required String phone,
  }) async {
    try {
      final available = await client.appAuth.checkPhoneAvailableForLink(
        phone,
      );

      return Right(available);
    } catch (error, stackTrace) {
      return Left(
        mapAuthError(error, AuthAction.linkPhone, stackTrace: stackTrace),
      );
    }
  }

  /// جلب طرق تسجيل الدخول المرتبطة بالحساب الحالي.
  /// يعيد قيمًا منطقية فقط دون أي بيانات حساسة.
  Future<Either<Failure, LinkedAuthMethods>> getLinkedAuthMethods() async {
    try {
      final methods = await client.appAuth.getLinkedAuthMethods();

      return Right(methods);
    } catch (error, stackTrace) {
      return Left(
        mapAuthError(error, AuthAction.linkPhone, stackTrace: stackTrace),
      );
    }
  }

  Future<Either<Failure, MeerUserProfile>> linkVerifiedPhone({
    required String phone,
    required String code,
  }) async {
    try {
      final profile = await client.appAuth.linkVerifiedPhone(
        phone,
        code,
      );

      return Right(profile);
    } catch (error, stackTrace) {
      return Left(
        mapAuthError(error, AuthAction.linkPhone, stackTrace: stackTrace),
      );
    }
  }

  /// يربط حساب Google بالحساب الحالي المصادَق عليه.
  ///
  /// هذه عملية ربط فقط: لا تستدعي أي مسار تسجيل دخول
  /// (`signIn`/`login`/`updateSignedInUser`/`syncGoogleUser`) ولا تغيّر
  /// جلسة Serverpod أو هوية المستخدم. يُرسل رمز ID الذي ثبّته الخادم
  /// للتحقق، ولا يُخزَّن أو يُسجَّل في أي مكان.
  ///
  /// تُعاد [GoogleLinkCancelled] عند إلغاء المستخدم، ولا يصل الطلب
  /// إلى الخادم في هذه الحالة أو عند غياب الرمز.
  Future<GoogleLinkResult> linkGoogleAccount() async {
    if (_googleLinkInProgress) {
      return const GoogleLinkFailed(
        AuthFailure('عملية ربط Google جارية بالفعل. انتظر اكتمالها.'),
      );
    }

    _googleLinkInProgress = true;

    try {
      final String idToken;
      try {
        idToken = await _googleIdTokenProvider.obtainIdToken();
      } on GoogleAccountSelectionCancelled {
        return const GoogleLinkCancelled();
      } catch (error, stackTrace) {
        return GoogleLinkFailed(
          mapAuthError(error, AuthAction.linkGoogle, stackTrace: stackTrace),
        );
      }

      try {
        final methods = await _googleAccountLinker(idToken);
        return GoogleLinkSucceeded(methods);
      } catch (error, stackTrace) {
        return GoogleLinkFailed(
          mapAuthError(error, AuthAction.linkGoogle, stackTrace: stackTrace),
        );
      }
    } finally {
      _googleLinkInProgress = false;
    }
  }

  Future<Either<Failure, MeerUserProfile>> verifyOtp({
    required String phone,
    required String code,
  }) async {
    try {
      // 1. إرسال الرمز إلى Serverpod والتحقق منه عبر Authentica.
      // الخادم يعيد AuthSuccess بعد نجاح التحقق.
      final authSuccess = await client.appAuth.verifyOtp(
        phone,
        code,
      );

      // 2. حفظ جلسة Serverpod الحديثة .
      await client.auth.updateSignedInUser(authSuccess);

      // 3. التأكد من أن العميل أصبح مسجل الدخول فعلًا.
      if (!client.auth.isAuthenticated) {
        return Left(
          AuthFailure('تعذر تفعيل جلسة تسجيل الدخول'),
        );
      }

      // 4. جلب سجل المستخدم التجاري الموجود في جدول User.
      final appUser = await client.appAuth.syncCurrentUser();

      return Right(appUser);
    } catch (error, stackTrace) {
      return Left(
        mapAuthError(error, AuthAction.verifyOtp, stackTrace: stackTrace),
      );
    }
  }
}
