import 'package:meer_server/src/auth/auth_errors.dart';
import 'package:meer_server/src/auth/phone_auth_account_lock.dart';
import 'package:meer_server/src/auth/phone_otp_idp.dart';
import 'package:meer_server/src/generated/protocol.dart';
import 'package:meer_server/src/services/otp_rate_limit_service.dart';
import 'package:meer_server/src/services/sms_service.dart';
import 'package:serverpod/serverpod.dart';
import 'package:serverpod_auth_idp_server/core.dart';
import 'package:serverpod_auth_idp_server/providers/google.dart';

class AppAuthEndpoint extends Endpoint {
  AppAuthEndpoint({
    SmsService? smsService,
    OtpRateLimitService? rateLimitService,
  }) : _smsService = smsService ?? SmsService(),
       _rateLimitService = rateLimitService ?? OtpRateLimitService();

  final SmsService _smsService;
  final OtpRateLimitService _rateLimitService;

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
