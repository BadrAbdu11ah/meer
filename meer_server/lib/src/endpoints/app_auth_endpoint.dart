import 'package:meer_server/src/auth/auth_errors.dart';
import 'package:meer_server/src/auth/google_identity_lock.dart';
import 'package:meer_server/src/auth/phone_auth_account_lock.dart';
import 'package:meer_server/src/auth/phone_otp_idp.dart';
import 'package:meer_server/src/generated/protocol.dart';
import 'package:meer_server/src/services/otp_rate_limit_service.dart';
import 'package:meer_server/src/services/sms_service.dart';
import 'package:serverpod/serverpod.dart';
import 'package:serverpod_auth_idp_server/core.dart';
import 'package:serverpod_auth_idp_server/providers/google.dart';

/// يتحقق من Google ID token على الخادم ويعيد بيانات الحساب الموثّقة.
///
/// القيمة الافتراضية تستخدم [GoogleIdpAdmin.fetchAccountDetails] الذي
/// يتحقق من توقيع الرمز وجمهوره وصلاحيته. تُستخدم نقطة الحقن هذه في
/// الاختبارات فقط، ولا يوجد مسار عام يقبل بيانات Google غير موثّقة.
typedef GoogleIdTokenVerifier =
    Future<GoogleAccountDetails> Function(
      Session session, {
      required String idToken,
    });

/// التحقق الافتراضي عبر واجهة Google IDP الإدارية في Serverpod.
Future<GoogleAccountDetails> _verifyGoogleIdTokenWithServerpod(
  Session session, {
  required String idToken,
}) {
  return AuthServices.instance.googleIdp.admin.fetchAccountDetails(
    session,
    idToken: idToken,
    accessToken: null,
  );
}

/// اسم القيد الفريد الذي يحمي ملكية هوية Google (`userIdentifier`).
const googleIdentityUniqueConstraint =
    'serverpod_auth_google_account_user_identifier';

/// يتحقق من أن انتهاك القيد الفريد يخص هوية Google تحديدًا.
///
/// جدول `serverpod_auth_idp_google_account` لا يملك قيدًا فريدًا على
/// `email`، والكتابة الوحيدة داخل معاملة الربط هي إدراج صف
/// `GoogleAccount`. مع ذلك لا نترجم أي انتهاك فريد إلى تعارض حسابات
/// Google إلا إذا كان القيد هو `userIdentifier`؛ انتهاكات أخرى (مثل
/// تصادم `id`) أخطاء غير متوقعة يجب أن تبقى ظاهرة.
bool isGoogleIdentityUniqueViolation(
  DatabaseUniqueViolationException error,
) => error.constraintName == googleIdentityUniqueConstraint;

class AppAuthEndpoint extends Endpoint {
  AppAuthEndpoint({
    SmsService? smsService,
    OtpRateLimitService? rateLimitService,
    GoogleIdTokenVerifier? googleIdTokenVerifier,
  }) : _smsService = smsService ?? SmsService(),
       _rateLimitService = rateLimitService ?? OtpRateLimitService(),
       _googleIdTokenVerifier =
           googleIdTokenVerifier ?? _verifyGoogleIdTokenWithServerpod;

  final SmsService _smsService;
  final OtpRateLimitService _rateLimitService;
  final GoogleIdTokenVerifier _googleIdTokenVerifier;

  PhoneOtpIdp get _phoneOtpIdp =>
      AuthServices.getIdentityProvider<PhoneOtpIdp>();

  Future<bool> hasAccount(Session session) async {
    final authUserId = session.authenticated?.authUserId;

    if (authUserId == null) return false;

    return await PhoneAuthAccount.db.findFirstRow(
          session,
          where: (t) => t.authUserId.equals(authUserId),
        ) !=
        null;
  }

  bool _isValidSaudiPhone(String phone) {
    return RegExp(r'^9665\d{8}$').hasMatch(phone);
  }

  @unauthenticatedClientCall
  Future<bool> sendOtp(Session session, String phone) async {
    final formattedPhone = _smsService.formatPhone(phone);

    // خطأ واضح بدل false، حتى تبقى false خاصة بفشل مزود الرسائل.
    if (!_isValidSaudiPhone(formattedPhone)) {
      throw AuthErrors.invalidPhoneFormat();
    }

    // فحص حدود إرسال OTP
    final allowed = await _rateLimitService.allowAttempt(
      session,
      phone: formattedPhone,
      purpose: OtpRateLimitService.sendPurpose,
    );

    // رفض الطلب إذا تجاوز الحدود المسموحة. نرمي خطأً واضحًا بدل false
    // حتى لا يظن المستخدم أن رقمه خاطئ.
    if (!allowed) {
      throw AuthErrors.rateLimited();
    }

    // إرسال OTP بعد اجتياز فحص الحماية. القيمة false تعني أن مزود الرسائل
    // لم يؤكد الإرسال (والتفاصيل في سجلات الخادم فقط).
    return _smsService.sendOtp(session, formattedPhone);
  }

  /// ربط رقم هاتف موثّق بحساب المستخدم الحالي.
  Future<MeerUserProfile> linkVerifiedPhone(
    Session session,
    String phone,
    String code,
  ) async {
    final authUserId = session.authenticated?.authUserId;

    if (authUserId == null) {
      throw AuthErrors.loginRequired();
    }

    final formattedPhone = _smsService.formatPhone(phone);

    if (!_isValidSaudiPhone(formattedPhone)) {
      throw AuthErrors.invalidPhoneFormat();
    }

    if (code.trim().isEmpty) {
      throw AuthErrors.invalidOtp();
    }

    // فحص حدود محاولات التحقق.
    final allowed = await _rateLimitService.allowAttempt(
      session,
      phone: formattedPhone,
      purpose: OtpRateLimitService.verifyPurpose,
    );

    if (!allowed) {
      throw AuthErrors.rateLimited();
    }

    // التحقق من الرمز عبر Authentica.
    final isValid = await _smsService.verifyOtp(
      session,
      formattedPhone,
      code.trim(),
    );

    if (!isValid) {
      throw AuthErrors.invalidOtp();
    }

    return session.db.transaction(
      (transaction) async {
        // قفل رقم الهاتف وحساب المستخدم.
        // نستخدم الترتيب نفسه في جميع العمليات لتجنب Deadlocks.
        await PhoneAuthAccountLock.acquirePhone(
          session: session,
          transaction: transaction,
          phone: formattedPhone,
        );

        await PhoneAuthAccountLock.acquireUser(
          session: session,
          transaction: transaction,
          authUserId: authUserId.toString(),
        );

        final profile = await MeerUserProfile.db.findFirstRow(
          session,
          where: (user) => user.authUserId.equals(authUserId),
          transaction: transaction,
        );

        if (profile == null || profile.id == null) {
          throw AuthErrors.profileNotFound();
        }

        // حساب يملك رقمًا مختلفًا لا يمكنه ربط رقم جديد.
        if (profile.phone.trim().isNotEmpty &&
            profile.phone.trim() != formattedPhone) {
          throw AuthErrors.accountAlreadyHasPhone();
        }

        // رفض الرقم إذا كان مسجلًا في ملف مستخدم آخر، حتى لو لم
        // يوجد سجل PhoneAuthAccount (قد تكون البيانات قديمة).
        final conflictingProfile = await MeerUserProfile.db.findFirstRow(
          session,
          where: (user) =>
              user.phone.equals(formattedPhone) &
              user.authUserId.notEquals(authUserId),
          transaction: transaction,
        );

        if (conflictingProfile != null) {
          throw AuthErrors.phoneAlreadyInUse();
        }

        // التأكد من أن الرقم غير مرتبط بحساب مصادقة آخر.
        final existingAccount = await PhoneAuthAccount.db.findFirstRow(
          session,
          where: (account) => account.phone.equals(formattedPhone),
          transaction: transaction,
        );

        if (existingAccount != null &&
            existingAccount.authUserId != authUserId) {
          throw AuthErrors.phoneAlreadyInUse();
        }

        // رقم الحساب نفسه: إرجاع الملف كما هو، مع إصلاح سجل
        // الربط المفقود إن وُجد.
        if (profile.phone.trim().isNotEmpty) {
          if (existingAccount == null) {
            await PhoneAuthAccount.db.insertRow(
              session,
              PhoneAuthAccount(
                authUserId: authUserId,
                phone: formattedPhone,
                createdAt: DateTime.now().toUtc(),
              ),
              transaction: transaction,
            );
          }

          return profile;
        }

        // إنشاء سجل الربط إذا لم يكن موجودًا.
        if (existingAccount == null) {
          await PhoneAuthAccount.db.insertRow(
            session,
            PhoneAuthAccount(
              authUserId: authUserId,
              phone: formattedPhone,
              createdAt: DateTime.now().toUtc(),
            ),
            transaction: transaction,
          );
        }

        profile.phone = formattedPhone;

        return MeerUserProfile.db.updateRow(
          session,
          profile,
          transaction: transaction,
        );
      },
      settings: TransactionSettings(
        isolationLevel: IsolationLevel.readCommitted,
      ),
    );
  }

  /// يربط حساب Google الموثّق بالحساب الحالي.
  ///
  /// هذه عملية ربط فقط: لا تنشئ AuthUser جديدًا ولا تصدر جلسة
  /// مصادقة ولا تدمج حسابين. الهوية الحالية تؤخذ حصرًا من
  /// `session.authenticated.authUserId`، وبيانات Google من تحقق
  /// الخادم من الـ ID token — لا يُوثق بأي مدخل من العميل.
  ///
  /// يتطلب الحساب ملف مِيْر برقم هاتف سعودي موثّق، ويُعيد رفضًا
  /// idempotentًا عند تكرار نفس الهوية المرتبطة.
  Future<LinkedAuthMethods> linkGoogleAccount(
    Session session,
    String idToken,
  ) async {
    final authUserId = session.authenticated?.authUserId;

    if (authUserId == null) {
      throw AuthErrors.loginRequired();
    }

    final token = idToken.trim();

    if (token.isEmpty) {
      throw AuthErrors.invalidGoogleToken();
    }

    // التحقق من الرمز خارج المعاملة: استدعاء الشبكة لا يجوز أن
    // يطيل قفل قاعدة البيانات.
    final GoogleAccountDetails accountDetails;
    try {
      accountDetails = await _googleIdTokenVerifier(
        session,
        idToken: token,
      );
    } on GoogleIdTokenVerificationException {
      throw AuthErrors.invalidGoogleToken();
    }

    try {
      return await session.db.transaction(
        (transaction) async {
          // ترتيب القفل ثابت في كل العمليات: حساب المستخدم أولًا،
          // ثم هوية Google، لمنع Deadlocks بين المحاولات المتزامنة.
          await PhoneAuthAccountLock.acquireUser(
            session: session,
            transaction: transaction,
            authUserId: authUserId.toString(),
          );

          await GoogleIdentityLock.acquire(
            session: session,
            transaction: transaction,
            userIdentifier: accountDetails.userIdentifier,
          );

          final profile = await MeerUserProfile.db.findFirstRow(
            session,
            where: (user) => user.authUserId.equals(authUserId),
            transaction: transaction,
          );

          if (profile == null || profile.id == null) {
            throw AuthErrors.profileNotFound();
          }

          // الربط متاح فقط للحسابات التي توثّق رقم هاتفها أولًا.
          if (!_isValidSaudiPhone(profile.phone.trim())) {
            throw AuthErrors.phoneNotVerified();
          }

          final userAccounts = await GoogleAccount.db.find(
            session,
            where: (t) => t.authUserId.equals(authUserId),
            transaction: transaction,
          );

          // إعادة نفس الطلب آمنة: الهوية المطلوبة مرتبطة أصلًا.
          final alreadyLinked = userAccounts.any(
            (account) =>
                account.userIdentifier == accountDetails.userIdentifier,
          );

          if (alreadyLinked) {
            return LinkedAuthMethods(
              phoneLinked: true,
              googleLinked: true,
            );
          }

          // حساب لديه هوية Google أخرى لا يمكنه استبدالها.
          if (userAccounts.isNotEmpty) {
            throw AuthErrors.accountAlreadyHasGoogle();
          }

          // الهوية مملوكة لمستخدم آخر.
          final ownerId = await GoogleIdpAdmin.findUserByGoogleUserId(
            session,
            userIdentifier: accountDetails.userIdentifier,
            transaction: transaction,
          );

          if (ownerId != null) {
            throw AuthErrors.googleAccountAlreadyInUse();
          }

          await AuthServices.instance.googleIdp.admin.linkGoogleAuthentication(
            session,
            authUserId: authUserId,
            accountDetails: accountDetails,
            transaction: transaction,
          );

          return LinkedAuthMethods(
            phoneLinked: true,
            googleLinked: true,
          );
        },
        settings: TransactionSettings(
          isolationLevel: IsolationLevel.readCommitted,
        ),
      );
    } on DatabaseUniqueViolationException catch (error, stackTrace) {
      // سباق مع تسجيل دخول Google عادي لا يأخذ قفلنا الاستشاري.
      // نترجم فقط انتهاك قيد ملكية الهوية؛ أي انتهاك قيد فريد آخر
      // يُرمى كما هو حتى لا يُخطئ تشخيصه كتعارض حسابات Google.
      if (isGoogleIdentityUniqueViolation(error)) {
        throw AuthErrors.googleAccountAlreadyInUse();
      }
      Error.throwWithStackTrace(error, stackTrace);
    }
  }

  /// فحص توفر رقم الهاتف للربط بالحساب الحالي قبل إرسال OTP.
  ///
  /// لا يرسل رسائل ولا يستهلك حدود محاولات الإرسال أو التحقق. الفحص
  /// النهائي للملكية يبقى داخل المعاملة في [linkVerifiedPhone].
  Future<bool> checkPhoneAvailableForLink(
    Session session,
    String phone,
  ) async {
    final authUserId = session.authenticated?.authUserId;

    if (authUserId == null) {
      throw AuthErrors.loginRequired();
    }

    final formattedPhone = _smsService.formatPhone(phone);

    if (!_isValidSaudiPhone(formattedPhone)) {
      throw AuthErrors.invalidPhoneFormat();
    }

    final profile = await MeerUserProfile.db.findFirstRow(
      session,
      where: (user) => user.authUserId.equals(authUserId),
    );

    if (profile == null || profile.id == null) {
      throw AuthErrors.profileNotFound();
    }

    // الحساب الذي يملك رقمًا آخر لا يمكنه ربط رقم جديد.
    // رقم الحساب نفسه يبقى متاحًا لأن إعادة الربط به آمنة.
    if (profile.phone.trim().isNotEmpty &&
        profile.phone.trim() != formattedPhone) {
      throw AuthErrors.accountAlreadyHasPhone();
    }

    // التأكد من أن الرقم غير مرتبط بحساب آخر.
    final existingAccount = await PhoneAuthAccount.db.findFirstRow(
      session,
      where: (account) => account.phone.equals(formattedPhone),
    );

    if (existingAccount != null && existingAccount.authUserId != authUserId) {
      throw AuthErrors.phoneAlreadyInUse();
    }

    // البيانات القديمة قد تحمل رقمًا في ملف المستخدم دون سجل
    // PhoneAuthAccount، لذا نفحص المطالبة من profiles الأخرى أيضًا.
    final conflictingProfile = await MeerUserProfile.db.findFirstRow(
      session,
      where: (user) =>
          user.phone.equals(formattedPhone) &
          user.authUserId.notEquals(authUserId),
    );

    if (conflictingProfile != null) {
      throw AuthErrors.phoneAlreadyInUse();
    }

    return true;
  }

  /// يعيد طرق تسجيل الدخول المرتبطة بالحساب الحالي كقيم منطقية فقط،
  /// دون كشف أرقام الهواتف أو البريد الإلكتروني أو معرفات المزودين.
  Future<LinkedAuthMethods> getLinkedAuthMethods(Session session) async {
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

    final phoneAccount = await PhoneAuthAccount.db.findFirstRow(
      session,
      where: (account) => account.authUserId.equals(authUserId),
    );

    // السجلات القديمة قد تحمل رقمًا في ملف المستخدم دون سجل
    // PhoneAuthAccount، لذا يُحتسب الرقم الكنسي غير الفارغ أيضًا.
    final phoneLinked =
        phoneAccount != null || _isValidSaudiPhone(profile.phone.trim());

    final googleLinked = await AuthServices.instance.googleIdp.hasAccount(
      session,
    );

    return LinkedAuthMethods(
      phoneLinked: phoneLinked,
      googleLinked: googleLinked,
    );
  }

  @unauthenticatedClientCall
  Future<AuthSuccess> verifyOtp(
    Session session,
    String phone,
    String code,
  ) async {
    if (phone.trim().isEmpty || code.trim().isEmpty) {
      throw AuthErrors.invalidOtp();
    }

    final formattedPhone = _smsService.formatPhone(phone);

    if (!_isValidSaudiPhone(formattedPhone)) {
      throw AuthErrors.invalidPhoneFormat();
    }

    // فحص حدود محاولات التحقق.
    final allowed = await _rateLimitService.allowAttempt(
      session,
      phone: formattedPhone,
      purpose: OtpRateLimitService.verifyPurpose,
    );

    if (!allowed) {
      throw AuthErrors.rateLimited();
    }

    // التحقق من الرمز عبر Authentica.
    final isValid = await _smsService.verifyOtp(
      session,
      formattedPhone,
      code.trim(),
    );

    if (!isValid) {
      throw AuthErrors.invalidOtp();
    }

    // إصدار جلسة المصادقة الحديثة بعد التحقق الناجح.
    return _phoneOtpIdp.login(
      session,
      phone: formattedPhone,
    );
  }

  // جلب حساب مِيْر بعد نجاح المصادقة الحديثة.
  Future<MeerUserProfile> syncCurrentUser(Session session) async {
    final authUserId = session.authenticated?.authUserId;

    if (authUserId == null) {
      throw AuthErrors.notLoggedIn();
    }

    final appUser = await MeerUserProfile.db.findFirstRow(
      session,
      where: (t) => t.authUserId.equals(authUserId),
    );

    if (appUser == null) {
      throw AuthErrors.profileNotFoundInMeer();
    }

    return appUser;
  }

  // 3. مزامنة أو جلب بيانات المستخدم المخصص بعد نجاح تسجيل الدخول بجوجل
  Future<MeerUserProfile> syncGoogleUser(Session session) async {
    // 1. الحصول على معرف المستخدم (UuidValue) من جلسة Serverpod النشطة
    final authUserId = session.authenticated?.authUserId;
    if (authUserId == null) {
      throw AuthErrors.notLoggedIn();
    }

    // 2. البحث عن المستخدم في جدولنا المخصص عبر authUserId
    var appUser = await MeerUserProfile.db.findFirstRow(
      session,
      where: (t) => t.authUserId.equals(authUserId),
    );

    // 3. إذا كان أول دخول له بجوجل، نقوم بإنشاء سجل له في جدول User
    if (appUser == null) {
      // جلب معلومات الحساب من Serverpod Auth Core
      final userProfile = await session.authenticated?.userProfile(session);

      appUser = MeerUserProfile(
        authUserId: authUserId,
        fullName: userProfile?.fullName ?? 'مستخدم جوجل',
        phone: '',
        email: userProfile?.email,
        role: 'customer',
        createdAt: DateTime.now(),
      );
      appUser = await MeerUserProfile.db.insertRow(session, appUser);
    }

    return appUser;
  }
}
