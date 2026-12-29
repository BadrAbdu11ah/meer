import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:meer_server/src/auth/auth_errors.dart';
import 'package:meer_server/src/auth/google_identity_lock.dart';
import 'package:meer_server/src/auth/phone_auth_account_lock.dart';
import 'package:meer_server/src/auth/phone_otp_idp.dart';
import 'package:meer_server/src/generated/protocol.dart';
import 'package:meer_server/src/services/otp_rate_limit_service.dart';
import 'package:meer_server/src/services/phone_identity_service.dart';
import 'package:meer_server/src/services/sms_service.dart';
import 'package:serverpod/serverpod.dart';
import 'package:serverpod_auth_idp_server/core.dart';
import 'package:serverpod_auth_idp_server/providers/google.dart';

typedef AuthenticationRevoker =
    Future<void> Function(Session session, UuidValue authUserId);

Future<void> _publishAuthenticationRevocation(
  Session session,
  UuidValue authUserId,
) {
  return session.messages.authenticationRevoked(
    authUserId.toString(),
    RevokedAuthenticationUser(),
  );
}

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

const _mergeRequestLifetime = Duration(
  minutes: 5,
);

/// Returns a SHA-256 hexadecimal digest without exposing the original value.
String _sha256Hex(String value) {
  return sha256.convert(utf8.encode(value)).toString();
}

/// Generates a cryptographically secure, URL-safe one-time token.
String _createMergeRequestToken() {
  final random = Random.secure();

  final bytes = List<int>.generate(
    32,
    (_) => random.nextInt(256),
    growable: false,
  );

  return base64Url.encode(bytes).replaceAll('=', '');
}

class AppAuthEndpoint extends Endpoint {
  AppAuthEndpoint({
    SmsService? smsService,
    OtpRateLimitService? rateLimitService,
    GoogleIdTokenVerifier? googleIdTokenVerifier,
    AuthenticationRevoker? authenticationRevoker,
  }) : _smsService = smsService ?? SmsService(),
       _rateLimitService = rateLimitService ?? OtpRateLimitService(),
       _googleIdTokenVerifier =
           googleIdTokenVerifier ?? _verifyGoogleIdTokenWithServerpod,
       _authenticationRevoker =
           authenticationRevoker ?? _publishAuthenticationRevocation;

  final AuthenticationRevoker _authenticationRevoker;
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

        // حساب يملك هوية هاتف موثقة برقم مختلف لا يمكنه ربط رقم
        // جديد. رقم الملف وحده لا يثبت الملكية، فتُستبدل قيمته
        // القديمة عند نجاح التحقق أدناه.
        final userPhoneAccounts = await PhoneAuthAccount.db.find(
          session,
          where: (account) => account.authUserId.equals(authUserId),
          transaction: transaction,
        );

        final hasDifferentVerifiedPhone = userPhoneAccounts.any(
          (account) =>
              _isValidSaudiPhone(account.phone.trim()) &&
              account.phone.trim() != formattedPhone,
        );

        if (hasDifferentVerifiedPhone) {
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

  /// يثبت ملكية رقم هاتف عبر OTP لحساب Google الحالي ويصنّف نتيجة الربط.
  ///
  /// هذه العملية لا تنشئ AuthUser ولا تصدر جلسة جديدة ولا تغيّر الجلسة
  /// الحالية: هوية المستخدم تؤخذ حصرًا من `session.authenticated`، ولا
  /// يُستدعى `PhoneOtpIdp.login` أو أي Token Issuer. فحص ملكية الرقم
  /// لا يبدأ إلا بعد نجاح التحقق من OTP، حتى لا يكشفEndpoint ما إذا كان
  /// الرقم مستخدمًا قبل إثبات الملكية.
  ///
  /// النتائج:
  /// - `alreadyLinkedToCurrentAccount`: الرقم مملوك للحساب الحالي، مع
  ///   إصلاح سجلات الربط القديمة الناقصة داخل المعاملة نفسها.
  /// - `linked`: الرقم متاح ورُبط بالحساب الحالي مباشرة.
  /// - `phoneAccountMergeRequired`: الرقم مملوك لحساب هاتف فقط، وأُنشئ
  ///   طلب دمج قصير العمر يُعاد رمزه للعميل مرة واحدة فقط.
  /// - `googleAccountConflict`: مالك الرقم لديه هوية Google أخرى.
  /// - `otherConflict`: بيانات متعارضة أو قديمة لا يمكن إثباتها بأمان.
  Future<PhoneLinkVerificationResult> verifyPhoneLinkOtp(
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

    // فحص حدود محاولات التحقق، بنفس غرض مسار verifyOtp.
    final allowed = await _rateLimitService.allowAttempt(
      session,
      phone: formattedPhone,
      purpose: OtpRateLimitService.verifyPurpose,
    );

    if (!allowed) {
      throw AuthErrors.rateLimited();
    }

    // التحقق من الرمز عبر Authentica قبل أي فحص لملكية الرقم.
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
        // قراءة أولية لتحديد مجموعة الحسابات المتأثرة قبل الأقفال.
        // القرار النهائي لا يعتمد عليها؛ كل البيانات تُعاد قراءتها
        // بعد acquisition الأقفال داخل المعاملة نفسها.
        final observedPhoneAccounts = await PhoneAuthAccount.db.find(
          session,
          where: (t) => t.phone.equals(formattedPhone),
          transaction: transaction,
        );

        final observedClaimantProfiles = await MeerUserProfile.db.find(
          session,
          where: (t) => t.phone.equals(formattedPhone),
          transaction: transaction,
        );

        final userIdsToLock = <UuidValue>{
          authUserId,
          ...observedPhoneAccounts
              .map((account) => account.authUserId)
              .whereType<UuidValue>(),
          ...observedClaimantProfiles
              .map((profile) => profile.authUserId)
              .whereType<UuidValue>(),
        }.toList()..sort((a, b) => a.toString().compareTo(b.toString()));

        // ترتيب القفل ثابت في كل العمليات: الرقم أولًا،
        // ثم الحسابات المتأثرة بترتيب حتمي.
        await PhoneAuthAccountLock.acquirePhone(
          session: session,
          transaction: transaction,
          phone: formattedPhone,
        );

        for (final userId in userIdsToLock) {
          await PhoneAuthAccountLock.acquireUser(
            session: session,
            transaction: transaction,
            authUserId: userId.toString(),
          );
        }

        // إعادة قراءة كل البيانات بعد الأقفال.
        final phoneAccounts = await PhoneAuthAccount.db.find(
          session,
          where: (t) => t.phone.equals(formattedPhone),
          transaction: transaction,
        );

        final claimantProfiles = await MeerUserProfile.db.find(
          session,
          where: (t) => t.phone.equals(formattedPhone),
          transaction: transaction,
        );

        final currentProfile = await MeerUserProfile.db.findFirstRow(
          session,
          where: (t) => t.authUserId.equals(authUserId),
          transaction: transaction,
        );

        if (currentProfile == null || currentProfile.id == null) {
          throw AuthErrors.profileNotFound();
        }

        final currentPhoneAccounts = await PhoneAuthAccount.db.find(
          session,
          where: (t) => t.authUserId.equals(authUserId),
          transaction: transaction,
        );

        final currentGoogleAccounts = await GoogleAccount.db.find(
          session,
          where: (t) => t.authUserId.equals(authUserId),
          transaction: transaction,
        );

        // المسار مخصص لحسابات Google فقط.
        if (currentGoogleAccounts.isEmpty) {
          throw AuthErrors.googleAccountRequired();
        }

        if (currentGoogleAccounts.length > 1) {
          return PhoneLinkVerificationResult(
            status: PhoneLinkStatus.otherConflict,
          );
        }

        PhoneLinkVerificationResult otherConflict() {
          return PhoneLinkVerificationResult(
            status: PhoneLinkStatus.otherConflict,
          );
        }

        final claimantIds = claimantProfiles
            .map((profile) => profile.authUserId)
            .toSet();

        // أي ملف آخر يدّعي الرقم دون أن يكون هو مالك الهوية تعارض لا
        // يمكن حسمه بأمان. ملف بلا authUserId يُعد مطالبة غريبة.
        bool hasForeignClaimant(UuidValue? allowedOwnerId) {
          return claimantIds.any((id) => id != allowedOwnerId);
        }

        if (phoneAccounts.length > 1) {
          return otherConflict();
        }

        final phoneAccount = phoneAccounts.isEmpty
            ? null
            : phoneAccounts.single;

        if (phoneAccount != null) {
          final ownerId = phoneAccount.authUserId;

          if (hasForeignClaimant(ownerId)) {
            return otherConflict();
          }

          if (ownerId == authUserId) {
            // الهوية مملوكة للحساب الحالي.
            if (currentPhoneAccounts.length != 1) {
              return otherConflict();
            }

            final profilePhone = currentProfile.phone.trim();

            if (profilePhone.isNotEmpty && profilePhone != formattedPhone) {
              return otherConflict();
            }

            // إصلاح ملف قديم لا يحمل الرقم رغم امتلاك الهوية.
            if (profilePhone.isEmpty) {
              currentProfile.phone = formattedPhone;
              await MeerUserProfile.db.updateRow(
                session,
                currentProfile,
                transaction: transaction,
              );
            }

            return PhoneLinkVerificationResult(
              status: PhoneLinkStatus.alreadyLinkedToCurrentAccount,
            );
          }

          // الهوية مملوكة لحساب آخر: مرشح الدمج مع الحساب الحالي.
          if (currentPhoneAccounts.isNotEmpty ||
              currentProfile.phone.trim().isNotEmpty) {
            return otherConflict();
          }

          final secondaryUser = await AuthUser.db.findById(
            session,
            ownerId,
            transaction: transaction,
          );

          if (secondaryUser == null || secondaryUser.blocked) {
            return otherConflict();
          }

          final secondaryPhoneAccounts = await PhoneAuthAccount.db.find(
            session,
            where: (t) => t.authUserId.equals(ownerId),
            transaction: transaction,
          );

          if (secondaryPhoneAccounts.length != 1 ||
              secondaryPhoneAccounts.single.phone.trim() != formattedPhone) {
            return otherConflict();
          }

          final secondaryGoogleAccounts = await GoogleAccount.db.find(
            session,
            where: (t) => t.authUserId.equals(ownerId),
            transaction: transaction,
          );

          if (secondaryGoogleAccounts.isNotEmpty) {
            return PhoneLinkVerificationResult(
              status: PhoneLinkStatus.googleAccountConflict,
            );
          }

          final secondaryProfile = await MeerUserProfile.db.findFirstRow(
            session,
            where: (t) => t.authUserId.equals(ownerId),
            transaction: transaction,
          );

          if (secondaryProfile == null || secondaryProfile.id == null) {
            return otherConflict();
          }

          final secondaryPhone = secondaryProfile.phone.trim();

          if (secondaryPhone.isNotEmpty && secondaryPhone != formattedPhone) {
            return otherConflict();
          }

          if (currentProfile.isSeller && secondaryProfile.isSeller) {
            return otherConflict();
          }

          final now = DateTime.now().toUtc();
          final expiresAt = now.add(_mergeRequestLifetime);
          final requestToken = _createMergeRequestToken();

          // طلب جديد يلغي أي طلبات سابقة على الرقم نفسه
          // أو على الحساب الثانوي نفسه.
          await PhoneAccountMergeRequest.db.deleteWhere(
            session,
            where: (t) =>
                t.phone.equals(formattedPhone) |
                t.userToRemoveId.equals(ownerId),
            transaction: transaction,
          );

          await PhoneAccountMergeRequest.db.insertRow(
            session,
            PhoneAccountMergeRequest(
              requestTokenHash: _sha256Hex(requestToken),
              userToKeepId: authUserId,
              userToRemoveId: ownerId,
              phone: formattedPhone,
              expiresAt: expiresAt,
              createdAt: now,
            ),
            transaction: transaction,
          );

          final storeName = secondaryProfile.storeName?.trim();
          final secondaryDisplayName =
              secondaryProfile.isSeller &&
                  storeName != null &&
                  storeName.isNotEmpty
              ? storeName
              : secondaryProfile.fullName.trim();

          return PhoneLinkVerificationResult(
            status: PhoneLinkStatus.phoneAccountMergeRequired,
            mergeRequest: PhoneAccountMergeRequestInfo(
              requestToken: requestToken,
              secondaryDisplayName: secondaryDisplayName,
              secondaryIsSeller: secondaryProfile.isSeller,
              expiresAt: expiresAt,
            ),
          );
        }

        // لا توجد هوية PhoneAuthAccount للرقم.
        if (hasForeignClaimant(authUserId)) {
          // ملف حساب آخر يدّعي الرقم دون هوية هاتف: بيانات قديمة
          // لا يمكن إثبات ملكيتها، فنرفض بأمان.
          return otherConflict();
        }

        if (currentPhoneAccounts.isNotEmpty ||
            (currentProfile.phone.trim().isNotEmpty &&
                currentProfile.phone.trim() != formattedPhone)) {
          return otherConflict();
        }

        // الادعاء الوحيد المحتمل هو ملف الحساب الحالي نفسه:
        // إما رقم مطابق (ربط قديم ناقص) أو رقم فارغ (ربط جديد).
        final now = DateTime.now().toUtc();

        if (currentPhoneAccounts.isEmpty) {
          await PhoneAuthAccount.db.insertRow(
            session,
            PhoneAuthAccount(
              authUserId: authUserId,
              phone: formattedPhone,
              createdAt: now,
            ),
            transaction: transaction,
          );
        }

        if (currentProfile.phone.trim() != formattedPhone) {
          currentProfile.phone = formattedPhone;
          await MeerUserProfile.db.updateRow(
            session,
            currentProfile,
            transaction: transaction,
          );
        }

        // إذا كان الملف يدّعي الرقم مسبقًا فالحالة effectively
        // alreadyLinked؛ وإلا فهي ربط جديد.
        return PhoneLinkVerificationResult(
          status: claimantIds.contains(authUserId)
              ? PhoneLinkStatus.alreadyLinkedToCurrentAccount
              : PhoneLinkStatus.linked,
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

          // الربط متاح فقط للحسابات التي تملك هوية هاتف موثقة.
          // PhoneAuthAccount هو مصدر الحقيقة؛ رقم الملف وحده
          // لا يثبت التوثيق.
          final phoneAccount = await PhoneIdentityService()
              .findVerifiedPhoneAccount(
                session,
                authUserId: authUserId,
                transaction: transaction,
              );

          if (phoneAccount == null) {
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

  Future<GoogleAccountMergeRequestInfo> requestGoogleAccountMerge(
    Session session,
    String idToken,
  ) async {
    final secondaryUserId = session.authenticated?.authUserId;

    if (secondaryUserId == null) {
      throw AuthErrors.loginRequired();
    }

    final token = idToken.trim();

    if (token.isEmpty) {
      throw AuthErrors.invalidGoogleToken();
    }

    // Verify Google's ID token outside the database transaction.
    final GoogleAccountDetails accountDetails;

    try {
      accountDetails = await _googleIdTokenVerifier(
        session,
        idToken: token,
      );
    } on GoogleIdTokenVerificationException {
      throw AuthErrors.invalidGoogleToken();
    }

    final googleUserIdentifier = accountDetails.userIdentifier.trim();

    if (googleUserIdentifier.isEmpty) {
      throw AuthErrors.invalidGoogleToken();
    }

    return session.db.transaction(
      (transaction) async {
        final initialOwnerId = await GoogleIdpAdmin.findUserByGoogleUserId(
          session,
          userIdentifier: googleUserIdentifier,
          transaction: transaction,
        );

        if (initialOwnerId == null || initialOwnerId == secondaryUserId) {
          throw AuthErrors.googleAccountMergeUnavailable();
        }

        final observedSecondaryProfile = await MeerUserProfile.db.findFirstRow(
          session,
          where: (t) => t.authUserId.equals(secondaryUserId),
          transaction: transaction,
        );

        if (observedSecondaryProfile == null) {
          throw AuthErrors.profileNotFound();
        }

        final phone = observedSecondaryProfile.phone.trim();

        if (!_isValidSaudiPhone(phone)) {
          throw AuthErrors.phoneNotVerified();
        }

        // Lock order:
        // 1. Phone
        // 2. Both AuthUsers in deterministic order
        // 3. Google identity
        await PhoneAuthAccountLock.acquirePhone(
          session: session,
          transaction: transaction,
          phone: phone,
        );

        final userIds =
            <UuidValue>[
              secondaryUserId,
              initialOwnerId,
            ]..sort(
              (a, b) => a.toString().compareTo(b.toString()),
            );

        for (final userId in userIds) {
          await PhoneAuthAccountLock.acquireUser(
            session: session,
            transaction: transaction,
            authUserId: userId.toString(),
          );
        }

        await GoogleIdentityLock.acquire(
          session: session,
          transaction: transaction,
          userIdentifier: googleUserIdentifier,
        );

        // Revalidate ownership after obtaining the locks.
        final currentOwnerId = await GoogleIdpAdmin.findUserByGoogleUserId(
          session,
          userIdentifier: googleUserIdentifier,
          transaction: transaction,
        );

        if (currentOwnerId != initialOwnerId) {
          throw AuthErrors.googleAccountMergeUnavailable();
        }

        final secondaryProfile = await MeerUserProfile.db.findFirstRow(
          session,
          where: (t) => t.authUserId.equals(secondaryUserId),
          transaction: transaction,
        );

        final primaryProfile = await MeerUserProfile.db.findFirstRow(
          session,
          where: (t) => t.authUserId.equals(initialOwnerId),
          transaction: transaction,
        );

        if (secondaryProfile == null || primaryProfile == null) {
          throw AuthErrors.profileNotFound();
        }

        if (secondaryProfile.phone.trim() != phone ||
            !_isValidSaudiPhone(secondaryProfile.phone.trim())) {
          throw AuthErrors.phoneNotVerified();
        }

        // The secondary account must own exactly one matching phone identity.
        final secondaryPhoneAccounts = await PhoneAuthAccount.db.find(
          session,
          where: (t) => t.authUserId.equals(secondaryUserId),
          transaction: transaction,
        );

        if (secondaryPhoneAccounts.length != 1 ||
            secondaryPhoneAccounts.single.phone.trim() != phone) {
          throw AuthErrors.phoneNotVerified();
        }

        // The primary account must not already own a phone identity.
        final primaryPhoneAccounts = await PhoneAuthAccount.db.find(
          session,
          where: (t) => t.authUserId.equals(initialOwnerId),
          transaction: transaction,
        );

        if (primaryPhoneAccounts.isNotEmpty) {
          throw AuthErrors.accountAlreadyHasPhone();
        }

        // The secondary account must not already own a Google identity.
        final secondaryGoogleAccounts = await GoogleAccount.db.find(
          session,
          where: (t) => t.authUserId.equals(secondaryUserId),
          transaction: transaction,
        );

        if (secondaryGoogleAccounts.isNotEmpty) {
          throw AuthErrors.accountAlreadyHasGoogle();
        }

        // The primary account must own exactly the requested Google identity.
        final primaryGoogleAccounts = await GoogleAccount.db.find(
          session,
          where: (t) => t.authUserId.equals(initialOwnerId),
          transaction: transaction,
        );

        if (primaryGoogleAccounts.length != 1 ||
            primaryGoogleAccounts.single.userIdentifier !=
                googleUserIdentifier) {
          throw AuthErrors.googleAccountMergeUnavailable();
        }

        // Validate application-level merge conflicts before asking for consent.
        final primaryPhone = primaryProfile.phone.trim();

        if (primaryPhone.isNotEmpty &&
            phone.isNotEmpty &&
            primaryPhone != phone) {
          throw AuthErrors.accountMergePhoneConflict();
        }

        if (primaryProfile.isSeller && secondaryProfile.isSeller) {
          throw AuthErrors.accountMergeSellerConflict();
        }

        final storeName = primaryProfile.storeName?.trim();

        final primaryDisplayName =
            primaryProfile.isSeller && storeName != null && storeName.isNotEmpty
            ? storeName
            : primaryProfile.fullName.trim();

        final now = DateTime.now().toUtc();
        final expiresAt = now.add(_mergeRequestLifetime);
        final requestToken = _createMergeRequestToken();

        // A new request supersedes previous requests for this secondary account.
        await GoogleAccountMergeRequest.db.deleteWhere(
          session,
          where: (t) => t.userToRemoveId.equals(secondaryUserId),
          transaction: transaction,
        );

        await GoogleAccountMergeRequest.db.insertRow(
          session,
          GoogleAccountMergeRequest(
            requestTokenHash: _sha256Hex(requestToken),
            userToKeepId: initialOwnerId,
            userToRemoveId: secondaryUserId,
            googleUserIdentifierHash: _sha256Hex(googleUserIdentifier),
            expiresAt: expiresAt,
            createdAt: now,
          ),
          transaction: transaction,
        );

        return GoogleAccountMergeRequestInfo(
          requestToken: requestToken,
          primaryDisplayName: primaryDisplayName,
          primaryIsSeller: primaryProfile.isSeller,
          expiresAt: expiresAt,
        );
      },
      settings: TransactionSettings(
        isolationLevel: IsolationLevel.readCommitted,
      ),
    );
  }

  /// Confirms merging the currently authenticated phone account
  /// into the exact Google account recorded in the user's merge request.
  ///
  /// The request token is one-time and expires after five minutes.
  Future<void> confirmGoogleAccountMerge(
    Session session,
    String idToken,
    String requestToken,
  ) async {
    final secondaryUserId = session.authenticated?.authUserId;

    if (secondaryUserId == null) {
      throw AuthErrors.loginRequired();
    }

    final googleToken = idToken.trim();
    final rawRequestToken = requestToken.trim();

    if (googleToken.isEmpty || rawRequestToken.isEmpty) {
      throw AuthErrors.googleAccountMergeUnavailable();
    }

    // Verify Google's ID token outside the database transaction.
    final GoogleAccountDetails accountDetails;

    try {
      accountDetails = await _googleIdTokenVerifier(
        session,
        idToken: googleToken,
      );
    } on GoogleIdTokenVerificationException {
      throw AuthErrors.invalidGoogleToken();
    }

    final googleUserIdentifier = accountDetails.userIdentifier.trim();

    if (googleUserIdentifier.isEmpty) {
      throw AuthErrors.invalidGoogleToken();
    }

    final requestTokenHash = _sha256Hex(rawRequestToken);
    final googleIdentifierHash = _sha256Hex(googleUserIdentifier);

    await session.db.transaction(
      (transaction) async {
        final now = DateTime.now().toUtc();

        // Read the request to discover the primary account.
        // This is only an initial lookup, not the final authorization check.
        final observedRequest = await GoogleAccountMergeRequest.db.findFirstRow(
          session,
          where: (t) => t.requestTokenHash.equals(requestTokenHash),
          transaction: transaction,
        );

        if (observedRequest == null ||
            observedRequest.userToRemoveId != secondaryUserId ||
            observedRequest.userToKeepId == secondaryUserId ||
            !observedRequest.expiresAt.toUtc().isAfter(now)) {
          throw AuthErrors.googleAccountMergeUnavailable();
        }

        final primaryUserId = observedRequest.userToKeepId;

        // Read the secondary profile to determine which phone must be locked.
        final observedSecondaryProfile = await MeerUserProfile.db.findFirstRow(
          session,
          where: (t) => t.authUserId.equals(secondaryUserId),
          transaction: transaction,
        );

        if (observedSecondaryProfile == null ||
            observedSecondaryProfile.id == null) {
          throw AuthErrors.profileNotFound();
        }

        final phone = observedSecondaryProfile.phone.trim();

        if (!_isValidSaudiPhone(phone)) {
          throw AuthErrors.phoneNotVerified();
        }

        // Lock order must remain consistent:
        // 1. Phone
        // 2. Both AuthUsers in deterministic order
        // 3. Google identity
        // 4. Merge request row
        await PhoneAuthAccountLock.acquirePhone(
          session: session,
          transaction: transaction,
          phone: phone,
        );

        final userIds =
            <UuidValue>[
              secondaryUserId,
              primaryUserId,
            ]..sort(
              (a, b) => a.toString().compareTo(b.toString()),
            );

        for (final userId in userIds) {
          await PhoneAuthAccountLock.acquireUser(
            session: session,
            transaction: transaction,
            authUserId: userId.toString(),
          );
        }

        await GoogleIdentityLock.acquire(
          session: session,
          transaction: transaction,
          userIdentifier: googleUserIdentifier,
        );

        // Lock and re-read the actual request.
        // Concurrent attempts using the same request cannot both consume it.
        final lockedRequest = await GoogleAccountMergeRequest.db.findFirstRow(
          session,
          where: (t) => t.requestTokenHash.equals(requestTokenHash),
          transaction: transaction,
          lockMode: LockMode.forUpdate,
        );

        final lockedAt = DateTime.now().toUtc();

        if (lockedRequest == null ||
            lockedRequest.userToRemoveId != secondaryUserId ||
            lockedRequest.userToKeepId != primaryUserId ||
            !lockedRequest.expiresAt.toUtc().isAfter(lockedAt)) {
          throw AuthErrors.googleAccountMergeUnavailable();
        }

        // The request must belong to the exact Google identity
        // that was verified from the supplied ID token.
        if (lockedRequest.googleUserIdentifierHash != googleIdentifierHash) {
          throw AuthErrors.googleAccountMergeUnavailable();
        }

        // Revalidate Google ownership after obtaining all locks.
        final currentOwnerId = await GoogleIdpAdmin.findUserByGoogleUserId(
          session,
          userIdentifier: googleUserIdentifier,
          transaction: transaction,
        );

        if (currentOwnerId != primaryUserId) {
          throw AuthErrors.googleAccountMergeUnavailable();
        }

        // Re-read both profiles after obtaining the locks.
        final secondaryProfile = await MeerUserProfile.db.findFirstRow(
          session,
          where: (t) => t.authUserId.equals(secondaryUserId),
          transaction: transaction,
        );

        final primaryProfile = await MeerUserProfile.db.findFirstRow(
          session,
          where: (t) => t.authUserId.equals(primaryUserId),
          transaction: transaction,
        );

        if (secondaryProfile == null ||
            secondaryProfile.id == null ||
            primaryProfile == null ||
            primaryProfile.id == null) {
          throw AuthErrors.profileNotFound();
        }

        if (secondaryProfile.phone.trim() != phone ||
            !_isValidSaudiPhone(secondaryProfile.phone.trim())) {
          throw AuthErrors.phoneNotVerified();
        }

        // The secondary account must have exactly one matching phone identity.
        final secondaryPhoneAccounts = await PhoneAuthAccount.db.find(
          session,
          where: (t) => t.authUserId.equals(secondaryUserId),
          transaction: transaction,
        );

        if (secondaryPhoneAccounts.length != 1 ||
            secondaryPhoneAccounts.single.phone.trim() != phone) {
          throw AuthErrors.phoneNotVerified();
        }

        // The primary account must not already own another phone identity.
        final primaryPhoneAccounts = await PhoneAuthAccount.db.find(
          session,
          where: (t) => t.authUserId.equals(primaryUserId),
          transaction: transaction,
        );

        if (primaryPhoneAccounts.isNotEmpty) {
          throw AuthErrors.accountAlreadyHasPhone();
        }

        // The secondary account must not already have a Google identity.
        final secondaryGoogleAccounts = await GoogleAccount.db.find(
          session,
          where: (t) => t.authUserId.equals(secondaryUserId),
          transaction: transaction,
        );

        if (secondaryGoogleAccounts.isNotEmpty) {
          throw AuthErrors.accountAlreadyHasGoogle();
        }

        // The primary account must own exactly the confirmed Google identity.
        final primaryGoogleAccounts = await GoogleAccount.db.find(
          session,
          where: (t) => t.authUserId.equals(primaryUserId),
          transaction: transaction,
        );

        if (primaryGoogleAccounts.length != 1 ||
            primaryGoogleAccounts.single.userIdentifier !=
                googleUserIdentifier) {
          throw AuthErrors.googleAccountMergeUnavailable();
        }

        // Revalidate application-level merge conflicts.
        final primaryPhone = primaryProfile.phone.trim();

        if (primaryPhone.isNotEmpty && primaryPhone != phone) {
          throw AuthErrors.accountMergePhoneConflict();
        }

        if (primaryProfile.isSeller && secondaryProfile.isSeller) {
          throw AuthErrors.accountMergeSellerConflict();
        }

        // Consume all requests involving this secondary account,
        // and invalidate other requests targeting this primary account.
        //
        // These deletions are in the same transaction as the merge.
        // If anything fails, all deletions are rolled back.
        await GoogleAccountMergeRequest.db.deleteWhere(
          session,
          where: (t) => t.userToRemoveId.equals(secondaryUserId),
          transaction: transaction,
        );

        await GoogleAccountMergeRequest.db.deleteWhere(
          session,
          where: (t) => t.userToKeepId.equals(primaryUserId),
          transaction: transaction,
        );

        // Run the configured Meer account merge hooks.
        // This includes identity migration, application data processing,
        // and deletion of the secondary AuthUser.
        await AuthServices.instance.accountMerger.merge(
          session,
          userToKeepId: primaryUserId,
          userToRemoveId: secondaryUserId,
          transaction: transaction,
        );
      },
      settings: TransactionSettings(
        isolationLevel: IsolationLevel.readCommitted,
      ),
    );

    // The transaction has committed successfully at this point.
    // Revocation must never happen before the commit.
    try {
      await _authenticationRevoker(session, secondaryUserId);
    } catch (error) {
      session.log(
        'Failed to publish authentication revocation after account merge: $error',
        level: LogLevel.error,
      );
    }
  }

  /// يؤكد دمج حساب الهاتف الثانوي في حساب Google الحالي.
  ///
  /// على عكس [confirmGoogleAccountMerge]، الحساب الأساسي هو دائمًا
  /// المستخدم المصادق عليه حاليًا (`userToKeepId` في الطلب يجب أن
  /// يطابقه)، والحساب الثانوي هو مالك هوية الهاتف الموثّقة عبر OTP.
  ///
  /// لا تُصدر هذه العملية جلسة جديدة ولا تغيّر جلسة Google الحالية:
  /// `AccountMerger` ينقل الهوية والحساب الثانوي فقط، وإبطال الجلسات
  /// يقتصر على الحساب المحذوف بعد نجاح المعاملة.
  ///
  /// استهلاك الطلب والدمج ذريان داخل معاملة واحدة: إما ينجح الدمج
  /// كاملًا أو تتراجع كل التغييرات بما فيها حذف الطلب، لذا لا يمكن
  /// تنفيذ الطلب نفسه مرتين حتى مع تأكيدين متزامنين.
  Future<void> confirmPhoneAccountMerge(
    Session session,
    String requestToken,
  ) async {
    final authUserId = session.authenticated?.authUserId;

    if (authUserId == null) {
      throw AuthErrors.loginRequired();
    }

    final rawRequestToken = requestToken.trim();

    if (rawRequestToken.isEmpty) {
      throw AuthErrors.phoneAccountMergeUnavailable();
    }

    final requestTokenHash = _sha256Hex(rawRequestToken);
    late UuidValue mergedSecondaryUserId;

    await session.db.transaction(
      (transaction) async {
        final now = DateTime.now().toUtc();

        // قراءة أولية للطلب لمعرفة الحسابات والرقم المطلوب قفلها.
        // ليست التحقق النهائي؛ كل البيانات تُعاد قراءتها بعد الأقفال.
        final observedRequest = await PhoneAccountMergeRequest.db.findFirstRow(
          session,
          where: (t) => t.requestTokenHash.equals(requestTokenHash),
          transaction: transaction,
        );

        if (observedRequest == null ||
            observedRequest.userToKeepId != authUserId ||
            observedRequest.userToRemoveId == authUserId ||
            !observedRequest.expiresAt.toUtc().isAfter(now) ||
            !_isValidSaudiPhone(observedRequest.phone.trim())) {
          throw AuthErrors.phoneAccountMergeUnavailable();
        }

        final primaryUserId = observedRequest.userToKeepId;
        final secondaryUserId = observedRequest.userToRemoveId;
        final phone = observedRequest.phone.trim();

        // ترتيب القفل ثابت كمسارات الدمج الأخرى:
        // 1. Phone
        // 2. Both AuthUsers in deterministic order
        // 3. Google identity
        // 4. Merge request row
        await PhoneAuthAccountLock.acquirePhone(
          session: session,
          transaction: transaction,
          phone: phone,
        );

        final userIds = <UuidValue>[primaryUserId, secondaryUserId]
          ..sort(
            (a, b) => a.toString().compareTo(b.toString()),
          );

        for (final userId in userIds) {
          await PhoneAuthAccountLock.acquireUser(
            session: session,
            transaction: transaction,
            authUserId: userId.toString(),
          );
        }

        // هوية Google الأساسية تُقفل فقط إذا كانت موجودة؛ أي حالة
        // أخرى تُرفض بعد قفل صف الطلب دون تنفيذ الدمج.
        final observedPrimaryGoogleAccounts = await GoogleAccount.db.find(
          session,
          where: (t) => t.authUserId.equals(primaryUserId),
          transaction: transaction,
        );

        if (observedPrimaryGoogleAccounts.length == 1) {
          await GoogleIdentityLock.acquire(
            session: session,
            transaction: transaction,
            userIdentifier: observedPrimaryGoogleAccounts.single.userIdentifier,
          );
        }

        // قفل صف الطلب وإعادة قراءته: التأكيد المتزامن الثاني يجد
        // الطلب محذوفًا بعد اكتمال الأول فيفشل بدل تنفيذه مرتين.
        final lockedRequest = await PhoneAccountMergeRequest.db.findFirstRow(
          session,
          where: (t) => t.requestTokenHash.equals(requestTokenHash),
          transaction: transaction,
          lockMode: LockMode.forUpdate,
        );

        final lockedAt = DateTime.now().toUtc();

        if (lockedRequest == null ||
            lockedRequest.userToKeepId != primaryUserId ||
            lockedRequest.userToRemoveId != secondaryUserId ||
            lockedRequest.userToKeepId != authUserId ||
            lockedRequest.phone.trim() != phone ||
            !lockedRequest.expiresAt.toUtc().isAfter(lockedAt)) {
          throw AuthErrors.phoneAccountMergeUnavailable();
        }

        // إعادة التحقق من جميع شروط الدمج بعد الأقفال؛ لا نعتمد على
        // نتيجة verifyPhoneLinkOtp السابقة لأن البيانات قد تتغير.
        final primaryUser = await AuthUser.db.findById(
          session,
          primaryUserId,
          transaction: transaction,
        );

        final secondaryUser = await AuthUser.db.findById(
          session,
          secondaryUserId,
          transaction: transaction,
        );

        if (primaryUser == null || secondaryUser == null) {
          throw AuthErrors.phoneAccountMergeUnavailable();
        }

        if (primaryUser.blocked || secondaryUser.blocked) {
          throw AuthErrors.accountBlocked();
        }

        // الحساب الأساسي يجب أن يملك هوية Google واحدة فقط.
        final primaryGoogleAccounts = await GoogleAccount.db.find(
          session,
          where: (t) => t.authUserId.equals(primaryUserId),
          transaction: transaction,
        );

        if (primaryGoogleAccounts.length != 1) {
          throw AuthErrors.phoneAccountMergeUnavailable();
        }

        // الحساب الثانوي يجب ألا يملك أي هوية Google.
        final secondaryGoogleAccounts = await GoogleAccount.db.find(
          session,
          where: (t) => t.authUserId.equals(secondaryUserId),
          transaction: transaction,
        );

        if (secondaryGoogleAccounts.isNotEmpty) {
          throw AuthErrors.accountAlreadyHasGoogle();
        }

        // هوية الهاتف يجب أن تبقى مرتبطة بالحساب الثانوي وبالرقم
        // نفسه المسجل في الطلب.
        final phoneAccounts = await PhoneAuthAccount.db.find(
          session,
          where: (t) => t.phone.equals(phone),
          transaction: transaction,
        );

        if (phoneAccounts.length != 1 ||
            phoneAccounts.single.authUserId != secondaryUserId) {
          throw AuthErrors.phoneAccountMergeUnavailable();
        }

        final secondaryPhoneAccounts = await PhoneAuthAccount.db.find(
          session,
          where: (t) => t.authUserId.equals(secondaryUserId),
          transaction: transaction,
        );

        if (secondaryPhoneAccounts.length != 1 ||
            secondaryPhoneAccounts.single.phone.trim() != phone) {
          throw AuthErrors.phoneAccountMergeUnavailable();
        }

        // الحساب الأساسي يجب ألا يملك هوية هاتف أخرى.
        final primaryPhoneAccounts = await PhoneAuthAccount.db.find(
          session,
          where: (t) => t.authUserId.equals(primaryUserId),
          transaction: transaction,
        );

        if (primaryPhoneAccounts.isNotEmpty) {
          throw AuthErrors.accountAlreadyHasPhone();
        }

        final primaryProfile = await MeerUserProfile.db.findFirstRow(
          session,
          where: (t) => t.authUserId.equals(primaryUserId),
          transaction: transaction,
        );

        final secondaryProfile = await MeerUserProfile.db.findFirstRow(
          session,
          where: (t) => t.authUserId.equals(secondaryUserId),
          transaction: transaction,
        );

        if (primaryProfile == null ||
            primaryProfile.id == null ||
            secondaryProfile == null ||
            secondaryProfile.id == null) {
          throw AuthErrors.profileNotFound();
        }

        final primaryPhone = primaryProfile.phone.trim();
        final secondaryPhone = secondaryProfile.phone.trim();

        if (secondaryPhone.isNotEmpty && secondaryPhone != phone) {
          throw AuthErrors.phoneNotVerified();
        }

        if (primaryPhone.isNotEmpty && primaryPhone != phone) {
          throw AuthErrors.accountMergePhoneConflict();
        }

        // أي ملف آخر يدّعي الرقم خارج الحسابين تعارض يمنع الدمج.
        final claimantProfiles = await MeerUserProfile.db.find(
          session,
          where: (t) => t.phone.equals(phone),
          transaction: transaction,
        );

        final allowedClaimants = {primaryUserId, secondaryUserId};

        if (claimantProfiles.any(
          (profile) =>
              profile.authUserId == null ||
              !allowedClaimants.contains(profile.authUserId),
        )) {
          throw AuthErrors.phoneAccountMergeUnavailable();
        }

        // تعارض البائعين يُرفض بنفس قاعدة خدمة الدمج.
        if (primaryProfile.isSeller && secondaryProfile.isSeller) {
          throw AuthErrors.accountMergeSellerConflict();
        }

        mergedSecondaryUserId = secondaryUserId;

        // استهلاك الطلب داخل نفس معاملة الدمج: حذف كل الطلبات
        // المرتبطة بالحسابين يمنع بقاء طلبات متنافسة، وأي فشل لاحق
        // يعيد الحذف مع باقي التغييرات.
        await PhoneAccountMergeRequest.db.deleteWhere(
          session,
          where: (t) => t.userToRemoveId.equals(secondaryUserId),
          transaction: transaction,
        );

        await PhoneAccountMergeRequest.db.deleteWhere(
          session,
          where: (t) => t.userToKeepId.equals(primaryUserId),
          transaction: transaction,
        );

        // نفس مسار الدمج الحالي: ينقل PhoneOtpIdp هوية الهاتف،
        // وتنقل خدمة التطبيق الملف وبيانات المتجر والمفضلة،
        // ويحذف معالج التنظيف الحساب الثانوي.
        await AuthServices.instance.accountMerger.merge(
          session,
          userToKeepId: primaryUserId,
          userToRemoveId: secondaryUserId,
          transaction: transaction,
        );
      },
      settings: TransactionSettings(
        isolationLevel: IsolationLevel.readCommitted,
      ),
    );

    // المعاملة اكتملت بنجاح؛ إبطال جلسات الحساب المحذوف فقط.
    // جلسة Google الأساسية تبقى فعالة ولا تُستبدل أبدًا.
    try {
      await _authenticationRevoker(session, mergedSecondaryUserId);
    } catch (error) {
      session.log(
        'Failed to publish authentication revocation after phone account '
        'merge: $error',
        level: LogLevel.error,
      );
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

    // الحساب الذي يملك هوية هاتف موثقة برقم آخر لا يمكنه ربط
    // رقم جديد. رقم الملف وحده لا يثبت ملكية، ورقم الحساب نفسه
    // يبقى متاحًا لأن إعادة الربط به آمنة.
    final userPhoneAccounts = await PhoneAuthAccount.db.find(
      session,
      where: (account) => account.authUserId.equals(authUserId),
    );

    final hasDifferentVerifiedPhone = userPhoneAccounts.any(
      (account) =>
          _isValidSaudiPhone(account.phone.trim()) &&
          account.phone.trim() != formattedPhone,
    );

    if (hasDifferentVerifiedPhone) {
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

    // PhoneAuthAccount هو مصدر الحقيقة الوحيد لربط الهاتف.
    // رقم الملف الشخصي وحده — حتى لو طابق الصيغة — لا يثبت
    // التوثيق، والسجلات غير الصالحة أو المتعددة لا تُحتسب.
    final phoneAccount = await PhoneIdentityService().findVerifiedPhoneAccount(
      session,
      authUserId: authUserId,
    );

    final phoneLinked = phoneAccount != null;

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
