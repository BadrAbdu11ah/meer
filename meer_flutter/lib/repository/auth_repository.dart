import 'package:flutter/foundation.dart';
import 'package:fpdart/fpdart.dart';
import 'package:meer_client/meer_client.dart';
import 'package:meer_flutter/client.dart';
import 'package:meer_flutter/core/class/failure.dart';
import 'package:meer_flutter/core/error/error_mapper.dart';
import 'package:meer_flutter/core/function/saudi_phone.dart';
import 'package:meer_flutter/core/services/google_id_token_provider.dart';
import 'package:serverpod_auth_idp_flutter/serverpod_auth_idp_flutter.dart';

/// العملية التي حدث فيها الخطأ، لاختيار الرسالة العامة المناسبة.
enum AuthAction {
  googleSignIn,
  sendOtp,
  verifyOtp,
  linkPhone,
  linkGoogle,
  confirmPhoneMerge,
}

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
      'INVALID_GOOGLE_TOKEN' => 'تعذر التحقق من حساب Google. حاول مرة أخرى.',
      'PHONE_NOT_VERIFIED' => 'يجب توثيق رقم الهاتف قبل ربط حساب Google.',
      'GOOGLE_ACCOUNT_ALREADY_IN_USE' => 'حساب Google مرتبط بمستخدم آخر.',
      'ACCOUNT_ALREADY_HAS_GOOGLE' =>
        'هذا الحساب مرتبط بحساب Google آخر بالفعل.',
      'PHONE_ACCOUNT_MERGE_UNAVAILABLE' =>
        'انتهت صلاحية طلب الدمج. ابدأ ربط رقم الهاتف من جديد.',
      'GOOGLE_ACCOUNT_REQUIRED' => 'هذا الإجراء يتطلب حساب Google.',
      'ACCOUNT_MERGE_SELLER_CONFLICT' =>
        'لا يمكن دمج الحسابين بسبب تعارض في بيانات البائعين.',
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
    AuthAction.confirmPhoneMerge => 'تعذر إتمام دمج الحسابين. حاول مرة أخرى.',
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

/// يحتاج المستخدم إلى الموافقة على دمج الحسابين.
final class GoogleLinkMergeConfirmationRequired extends GoogleLinkResult {
  const GoogleLinkMergeConfirmationRequired(this.details);

  final GoogleMergeConfirmationDetails details;
}

/// بيانات عرض آمنة، لا تحتوي على أي رموز سرية.
final class GoogleMergeConfirmationDetails {
  const GoogleMergeConfirmationDetails({
    required this.primaryDisplayName,
    required this.primaryIsSeller,
    required this.expiresAt,
  });

  final String primaryDisplayName;
  final bool primaryIsSeller;
  final DateTime expiresAt;
}

/// اكتمل الدمج بنجاح.
final class GoogleLinkMerged extends GoogleLinkResult {
  const GoogleLinkMerged();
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

/// نتيجة تدفق ربط رقم الهاتف لحساب Google الحالي.
///
/// مثل [GoogleLinkResult]، تفرّق بين النجاح وطلب تأكيد الدمج
/// والإلغاء والفشل. لا تتضمن أي حالة تسجيل دخول بالهاتف:
/// الجلسة الحالية تبقى كما هي في كل الحالات.
sealed class PhoneLinkResult {
  const PhoneLinkResult();
}

/// رُبط رقم الهاتف بالحساب الحالي مباشرة (حالة `linked` أو
/// `alreadyLinkedToCurrentAccount` — الأخيرة تُعامل كنجاح متكرر آمن).
final class PhoneLinkLinked extends PhoneLinkResult {
  const PhoneLinkLinked(this.methods);

  /// طرق تسجيل الدخول بعد الربط كما أعادها الخادم.
  final LinkedAuthMethods methods;
}

/// بيانات عرض آمنة لطلب دمج حساب الهاتف، بلا requestToken.
final class PhoneMergeConfirmationDetails {
  const PhoneMergeConfirmationDetails({
    required this.secondaryDisplayName,
    required this.secondaryIsSeller,
    required this.expiresAt,
  });

  final String secondaryDisplayName;
  final bool secondaryIsSeller;
  final DateTime expiresAt;
}

/// يحتاج المستخدم إلى الموافقة على دمج حساب الهاتف الثانوي
/// مع الحساب الحالي. الرمز يبقى داخل المستودع فقط.
final class PhoneLinkMergeConfirmationRequired extends PhoneLinkResult {
  const PhoneLinkMergeConfirmationRequired(this.details);

  final PhoneMergeConfirmationDetails details;
}

/// اكتمل دمج حساب الهاتف في الحساب الحالي وبقيت جلسة Google فعالة.
final class PhoneLinkMergeCompleted extends PhoneLinkResult {
  const PhoneLinkMergeCompleted(this.methods);

  /// طرق تسجيل الدخول بعد الدمج كما أعادها الخادم.
  final LinkedAuthMethods methods;
}

/// أكّد الخادم نجاح الدمج لكن تعذّر جلب طرق المصادقة بعده.
///
/// الدمج نفسه تم؛ تنقصنا فقط بيانات العرض الحديثة، وستُحدَّث في
/// التحميل التالي أو عند نجاح إعادة المحاولة.
final class PhoneLinkMergeCompletedUnverified extends PhoneLinkResult {
  const PhoneLinkMergeCompletedUnverified();
}

/// تعذّر تحديد نتيجة تأكيد الدمج: فشل الطلب وتعذّر جلب
/// طرق المصادقة للتحقق مما إذا اكتمل على الخادم.
///
/// ليس فشلًا مؤكدًا ولا نجاحًا مؤكدًا؛ يبقى الطلب المحلي محفوظًا
/// حتى حسم النتيجة عبر إعادة المحاولة.
final class PhoneLinkOutcomeUnknown extends PhoneLinkResult {
  const PhoneLinkOutcomeUnknown();
}

/// فشل أي خطوة في تدفق الربط؛ الرسالة آمنة للعرض.
final class PhoneLinkFailed extends PhoneLinkResult {
  const PhoneLinkFailed(this.failure);

  final Failure failure;
}

class AuthRepository {
  AuthRepository({
    GoogleIdTokenProvider? googleIdTokenProvider,
    Future<LinkedAuthMethods> Function(String idToken)? googleAccountLinker,
    Future<GoogleAccountMergeRequestInfo> Function(String idToken)?
    googleAccountMergeRequester,
    Future<void> Function(String idToken, String requestToken)?
    googleAccountMergeConfirmer,
    Future<void> Function()? localSessionClearer,
    Future<PhoneLinkVerificationResult> Function(String phone, String code)?
    phoneLinkVerifier,
    Future<void> Function(String requestToken)? phoneMergeConfirmer,
    Future<Either<Failure, LinkedAuthMethods>> Function()?
    linkedAuthMethodsFetcher,
    Future<MeerUserProfile> Function()? currentProfileFetcher,
  }) : _googleIdTokenProvider =
           googleIdTokenProvider ?? const GoogleSignInIdTokenProvider(),
       _googleAccountLinker =
           googleAccountLinker ??
           ((idToken) => client.appAuth.linkGoogleAccount(idToken)),
       _googleAccountMergeRequester =
           googleAccountMergeRequester ??
           ((idToken) => client.appAuth.requestGoogleAccountMerge(idToken)),
       _googleAccountMergeConfirmer =
           googleAccountMergeConfirmer ??
           ((idToken, requestToken) => client.appAuth.confirmGoogleAccountMerge(
             idToken,
             requestToken,
           )),
       _localSessionClearer =
           localSessionClearer ?? (() => client.auth.updateSignedInUser(null)),
       _phoneLinkVerifier =
           phoneLinkVerifier ??
           ((phone, code) => client.appAuth.verifyPhoneLinkOtp(phone, code)),
       _phoneMergeConfirmer =
           phoneMergeConfirmer ??
           ((requestToken) =>
               client.appAuth.confirmPhoneAccountMerge(requestToken)) {
    _linkedAuthMethodsFetcher =
        linkedAuthMethodsFetcher ?? getLinkedAuthMethods;
    _currentProfileFetcher =
        currentProfileFetcher ?? (() => client.appAuth.syncCurrentUser());
  }

  final GoogleIdTokenProvider _googleIdTokenProvider;
  final Future<LinkedAuthMethods> Function(String idToken) _googleAccountLinker;
  final Future<GoogleAccountMergeRequestInfo> Function(String idToken)
  _googleAccountMergeRequester;

  final Future<void> Function(String idToken, String requestToken)
  _googleAccountMergeConfirmer;

  final Future<void> Function() _localSessionClearer;

  final Future<PhoneLinkVerificationResult> Function(
    String phone,
    String code,
  )
  _phoneLinkVerifier;

  final Future<void> Function(String requestToken) _phoneMergeConfirmer;

  late final Future<Either<Failure, LinkedAuthMethods>> Function()
  _linkedAuthMethodsFetcher;

  late final Future<MeerUserProfile> Function() _currentProfileFetcher;

  String? _pendingGoogleIdToken;
  String? _pendingGoogleMergeRequestToken;
  String? _pendingPhoneMergeRequestToken;

  /// رقم الهاتف المستهدف لطلب الدمج الجاري أو الذي اكتمل على الخادم
  /// وما زال تحديث طرق المصادقة بانتظاره. يبقى بعد نجاح التأكيد حتى
  /// يُثبت جلبٌ متحقق أن الرقم نفسه هو المرتبط بالحساب.
  String? _pendingPhoneMergePhone;
  var _googleLinkInProgress = false;
  var _phoneLinkInProgress = false;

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
    _clearPendingGoogleMerge();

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
        final failure = mapAuthError(
          error,
          AuthAction.linkGoogle,
          stackTrace: stackTrace,
        );

        // لا ننشئ طلب دمج إلا عند تعارض ملكية Google تحديدًا.
        if (failure.code != 'GOOGLE_ACCOUNT_ALREADY_IN_USE') {
          return GoogleLinkFailed(failure);
        }

        try {
          final request = await _googleAccountMergeRequester(idToken);

          // الرموز تبقى داخل المستودع فقط.
          _pendingGoogleIdToken = idToken;
          _pendingGoogleMergeRequestToken = request.requestToken;

          // نعيد بيانات العرض الآمنة دون requestToken.
          return GoogleLinkMergeConfirmationRequired(
            GoogleMergeConfirmationDetails(
              primaryDisplayName: request.primaryDisplayName,
              primaryIsSeller: request.primaryIsSeller,
              expiresAt: request.expiresAt,
            ),
          );
        } catch (requestError, requestStackTrace) {
          _clearPendingGoogleMerge();

          return GoogleLinkFailed(
            mapAuthError(
              requestError,
              AuthAction.linkGoogle,
              stackTrace: requestStackTrace,
            ),
          );
        }
      }
    } finally {
      _googleLinkInProgress = false;
    }
  }

  Future<GoogleLinkResult> confirmGoogleAccountMerge() async {
    if (_googleLinkInProgress) {
      return const GoogleLinkFailed(
        AuthFailure('عملية أخرى جارية بالفعل.'),
      );
    }

    final idToken = _pendingGoogleIdToken;
    final requestToken = _pendingGoogleMergeRequestToken;

    if (idToken == null || requestToken == null) {
      return const GoogleLinkFailed(
        AuthFailure(
          'انتهت صلاحية طلب الدمج. ابدأ ربط Google من جديد.',
          code: 'GOOGLE_ACCOUNT_MERGE_UNAVAILABLE',
        ),
      );
    }

    _googleLinkInProgress = true;

    try {
      await _googleAccountMergeConfirmer(idToken, requestToken);

      // نجاح الدمج على الخادم.
      _clearPendingGoogleMerge();

      // إنهاء جلسة الحساب الثانوي محليًا.
      try {
        await _localSessionClearer();
      } catch (error, stackTrace) {
        logErrorForDebug(error, stackTrace);
      }

      return const GoogleLinkMerged();
    } catch (error, stackTrace) {
      final failure = mapAuthError(
        error,
        AuthAction.linkGoogle,
        stackTrace: stackTrace,
      );

      if (failure.code == 'GOOGLE_ACCOUNT_MERGE_UNAVAILABLE' ||
          failure.code == 'INVALID_GOOGLE_TOKEN') {
        _clearPendingGoogleMerge();
      }

      return GoogleLinkFailed(failure);
    } finally {
      _googleLinkInProgress = false;
    }
  }

  /// يثبت ملكية رقم الهاتف عبر OTP لحساب Google الحالي ويصنّف النتيجة.
  ///
  /// هذه العملية لا تستدعي [verifyOtp] ولا `PhoneOtpIdp.login` ولا
  /// `updateSignedInUser`: لا تصدر AuthSuccess ولا تغيّر جلسة Google
  /// الحالية. الرمز يُرسل إلى `verifyPhoneLinkOtp` الذي يتحقق منه
  /// الخادم ويقرر الربط المباشر أو إنشاء طلب دمج.
  ///
  /// عند `phoneAccountMergeRequired` يُحفظ `requestToken` داخل
  /// المستودع فقط ولا يظهر في الحالة أو الواجهة.
  Future<PhoneLinkResult> verifyPhoneLinkOtp({
    required String phone,
    required String code,
  }) async {
    if (_phoneLinkInProgress) {
      return const PhoneLinkFailed(
        AuthFailure('عملية ربط جارية بالفعل. انتظر اكتمالها.'),
      );
    }

    _phoneLinkInProgress = true;
    // تحقق OTP جديد يُبطل أي طلب دمج سابق لم يُؤكَّد.
    _clearPendingPhoneMerge();

    try {
      final result = await _phoneLinkVerifier(phone, code);

      switch (result.status) {
        case PhoneLinkStatus.linked:
        case PhoneLinkStatus.alreadyLinkedToCurrentAccount:
          final methodsResult = await _linkedAuthMethodsFetcher();

          return methodsResult.fold<PhoneLinkResult>(
            PhoneLinkFailed.new,
            PhoneLinkLinked.new,
          );

        case PhoneLinkStatus.phoneAccountMergeRequired:
          final request = result.mergeRequest;

          if (request == null || request.requestToken.isEmpty) {
            return const PhoneLinkFailed(
              AuthFailure(
                'تعذر إنشاء طلب دمج الحسابين. حاول مرة أخرى.',
                code: 'PHONE_ACCOUNT_MERGE_UNAVAILABLE',
              ),
            );
          }

          _pendingPhoneMergeRequestToken = request.requestToken;
          // الرقم الذي أدخله المستخدم هو «الرقم المستهدف» الذي يجب
          // إثبات ارتباطه بالحساب قبل اعتبار أي استرداد نجاحًا.
          _pendingPhoneMergePhone = phone;

          return PhoneLinkMergeConfirmationRequired(
            PhoneMergeConfirmationDetails(
              secondaryDisplayName: request.secondaryDisplayName,
              secondaryIsSeller: request.secondaryIsSeller,
              expiresAt: request.expiresAt,
            ),
          );

        case PhoneLinkStatus.googleAccountConflict:
          return const PhoneLinkFailed(
            AuthFailure(
              'رقم الهاتف مرتبط بحساب Google آخر، ولا يمكن دمجه مع حسابك.',
              code: 'PHONE_LINK_GOOGLE_CONFLICT',
            ),
          );

        case PhoneLinkStatus.otherConflict:
          return const PhoneLinkFailed(
            AuthFailure(
              'تعذر ربط رقم الهاتف بسبب تعارض في بيانات الحساب.',
              code: 'PHONE_LINK_CONFLICT',
            ),
          );
      }
    } catch (error, stackTrace) {
      return PhoneLinkFailed(
        mapAuthError(error, AuthAction.linkPhone, stackTrace: stackTrace),
      );
    } finally {
      _phoneLinkInProgress = false;
    }
  }

  /// يؤكد دمج حساب الهاتف الثانوي في حساب Google الحالي بعد موافقة
  /// المستخدم. الرمز يُؤخذ من الطلب الذي أنشأه [verifyPhoneLinkOtp]
  /// فقط، وتبقى جلسة Google الحالية فعالة دون أي استدعاء لتسجيل الدخول.
  ///
  /// نجاح تأكيد الدمج على الخادم يُفصل عن نجاح جلب طرق المصادقة بعده:
  /// فشل الجلب بعد تأكيد ناجح لا يعني فشل الدمج. وعند فشل طلب التأكيد
  /// (انقطاع اتصال، timeout، أو رد مفقود) تُستعلم طرق المصادقة لمعرفة
  /// ما إذا اكتمل الدمج فعلًا قبل الحكم على النتيجة.
  Future<PhoneLinkResult> confirmPhoneAccountMerge() async {
    if (_phoneLinkInProgress) {
      return const PhoneLinkFailed(
        AuthFailure('عملية أخرى جارية بالفعل.'),
      );
    }

    final requestToken = _pendingPhoneMergeRequestToken;

    if (requestToken == null) {
      return const PhoneLinkFailed(
        AuthFailure(
          'انتهت صلاحية طلب الدمج. ابدأ ربط رقم الهاتف من جديد.',
          code: 'PHONE_ACCOUNT_MERGE_UNAVAILABLE',
        ),
      );
    }

    _phoneLinkInProgress = true;

    try {
      try {
        await _phoneMergeConfirmer(requestToken);
      } catch (error, stackTrace) {
        final failure = mapAuthError(
          error,
          AuthAction.confirmPhoneMerge,
          stackTrace: stackTrace,
        );

        return await _recoverPhoneMergeOutcome(failure);
      }

      // الخادم أكّد الدمج؛ نستهلك الرمز المحليًا لكن نبقي الرقم
      // المستهدف حتى يُثبت جلب متحقق أن هو نفسه المرتبط بالحساب.
      _pendingPhoneMergeRequestToken = null;

      final methods = await _fetchVerifiedPhoneMergeMethods();

      if (methods != null) {
        _pendingPhoneMergePhone = null;
        return PhoneLinkMergeCompleted(methods);
      }

      return const PhoneLinkMergeCompletedUnverified();
    } finally {
      _phoneLinkInProgress = false;
    }
  }

  /// هل يوجد رقم هاتف مستهدف ما زال تحديث طرق المصادقة الخاصة به
  /// بانتظار التأكيد بعد دمج مؤكد أو نتيجة غير محسومة.
  bool get phoneMergeAuthMethodsRefreshPending =>
      _pendingPhoneMergePhone != null;

  /// يعيد طرق المصادقة بعد الدمج متحققًا من أن الهاتف المرتبط هو
  /// الرقم المستهدف، دون إعادة تنفيذ الدمج. يعيد null عند غياب
  /// تحديث معلق أو تعذّر الجلب أو عدم تطابق الرقم — لا تخمين.
  Future<LinkedAuthMethods?> refreshPhoneMergeAuthMethods() async {
    if (_phoneLinkInProgress || _pendingPhoneMergePhone == null) {
      return null;
    }

    _phoneLinkInProgress = true;

    try {
      final methods = await _fetchVerifiedPhoneMergeMethods();

      if (methods != null) {
        _pendingPhoneMergePhone = null;
      }

      return methods;
    } finally {
      _phoneLinkInProgress = false;
    }
  }

  /// يجلب طرق المصادقة وملف الحساب ويتحقق من أن `phoneLinked` و
  /// `googleLinked` وأن رقم الملف يطابق رقم الدمج المستهدف.
  /// يعيد null عند أي تعذّر — لا نجاحًا تخمينيًا.
  Future<LinkedAuthMethods?> _fetchVerifiedPhoneMergeMethods() async {
    final phone = _pendingPhoneMergePhone;

    if (phone == null) return null;

    final Either<Failure, LinkedAuthMethods> methodsResult;

    try {
      methodsResult = await _linkedAuthMethodsFetcher();
    } catch (_) {
      return null;
    }

    final methods = methodsResult.fold<LinkedAuthMethods?>(
      (_) => null,
      (value) => value,
    );

    if (methods == null || !methods.phoneLinked || !methods.googleLinked) {
      return null;
    }

    final isTarget = await _isTargetPhoneLinked(phone);

    return isTarget == true ? methods : null;
  }

  /// هل رقم [phone] — رقم الدمج المستهدف — هو فعلًا المرتبط بالحساب
  /// الحالي وفق ملفه الشخصي؟ يعيد null عند تعذّر جلب الملف أو غياب
  /// رقم صالح فيه، فلا يمكن الجزم بالتطابق أو الاختلاف.
  Future<bool?> _isTargetPhoneLinked(String phone) async {
    final target = canonicalSaudiPhone(phone);

    // رقم مستهدف غير قابل للتطبيع لا يمكن أن يطابق رقمًا صالحًا.
    if (target == null) return false;

    try {
      final profile = await _currentProfileFetcher();
      final linked = canonicalSaudiPhone(profile.phone);

      // ملف بلا رقم صالح لا يثبت التطابق ولا نفيه.
      if (linked == null) return null;

      return linked == target;
    } catch (_) {
      return null;
    }
  }

  /// يسترد نتيجة تأكيد فاشل ظاهريًا بالاستعلام عن طرق المصادقة
  /// وملف الحساب: لا يُعتبر الدمج ناجحًا بمجرد `phoneLinked` و
  /// `googleLinked`؛ يجب أن يطابق رقم الملف رقم الدمج المستهدف.
  /// تطابق الرقم المثبت يمسح الطلب المحلي، و`PHONE_ACCOUNT_MERGE_UNAVAILABLE`
  /// مع رقم غير مرتبط يمسحه أيضًا لأن الطلب لم يعد صالحًا. الأخطاء
  /// الأخرى تُبقي الطلب لإعادة محاولة آمنة، وتعذّر التحقق يعني
  /// نتيجة غير معروفة — لا تخمين.
  Future<PhoneLinkResult> _recoverPhoneMergeOutcome(Failure failure) async {
    final Either<Failure, LinkedAuthMethods> methodsResult;

    try {
      methodsResult = await _linkedAuthMethodsFetcher();
    } catch (_) {
      return const PhoneLinkOutcomeUnknown();
    }

    final methods = methodsResult.fold<LinkedAuthMethods?>(
      (_) => null,
      (value) => value,
    );

    if (methods == null) {
      return const PhoneLinkOutcomeUnknown();
    }

    if (methods.phoneLinked && methods.googleLinked) {
      final phone = _pendingPhoneMergePhone;

      if (phone == null) {
        // لا رقم مستهدف معروف؛ لا يمكن إثبات أن الدمج هو المقصود.
        return const PhoneLinkOutcomeUnknown();
      }

      final isTarget = await _isTargetPhoneLinked(phone);

      if (isTarget == true) {
        _clearPendingPhoneMerge();
        return PhoneLinkMergeCompleted(methods);
      }

      if (isTarget == null) {
        // الربط ظاهر لكن رقم الحساب غير قابل للتحقق؛ لا نجاح تخميني.
        return const PhoneLinkOutcomeUnknown();
      }

      // رقم مختلف هو المرتبط؛ هذا ليس نجاح دمج الرقم المستهدف.
    }

    if (failure.code == 'PHONE_ACCOUNT_MERGE_UNAVAILABLE') {
      _clearPendingPhoneMerge();
    }

    return PhoneLinkFailed(failure);
  }

  /// يلغي طلب دمج حساب الهاتف محليًا دون التأثير على الحسابين.
  void cancelPhoneAccountMerge() {
    _clearPendingPhoneMerge();
  }

  void _clearPendingPhoneMerge() {
    _pendingPhoneMergeRequestToken = null;
    _pendingPhoneMergePhone = null;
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

  void _clearPendingGoogleMerge() {
    _pendingGoogleIdToken = null;
    _pendingGoogleMergeRequestToken = null;
  }

  /// يلغي طلب الدمج محليًا دون التأثير على الحسابين.
  void cancelGoogleAccountMerge() {
    _clearPendingGoogleMerge();
  }
}
