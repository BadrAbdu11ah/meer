import 'dart:async';
import 'dart:convert';

import 'package:meer_server/src/auth/auth_errors.dart';
import 'package:meer_server/src/auth/meer_account_merge_config.dart';
import 'package:meer_server/src/auth/phone_otp_idp_config.dart';
import 'package:meer_server/src/endpoints/app_auth_endpoint.dart';
import 'package:meer_server/src/generated/protocol.dart';
import 'package:meer_server/src/services/otp_rate_limit_service.dart';
import 'package:meer_server/src/services/sms_service.dart';
import 'package:serverpod/serverpod.dart';
import 'package:serverpod_auth_idp_server/core.dart';
import 'package:serverpod_auth_idp_server/providers/google.dart';
import 'package:test/test.dart';

import 'test_tools/serverpod_test_tools.dart';

/// يتحقق أن الخطأ MeerException قابل للإرسال للعميل وبالرمز المتوقع.
Matcher throwsMeerException(String code) => throwsA(
  isA<MeerException>()
      .having((e) => e, 'serializable', isA<SerializableException>())
      .having((e) => e.code, 'code', code)
      .having((e) => e.message.trim(), 'message', isNotEmpty),
);

void main() {
  withServerpod(
    'Given AppAuthEndpoint',
    (sessionBuilder, _) {
      late _FakeSmsService smsService;
      late _FakeRateLimitService rateLimitService;
      late AppAuthEndpoint endpoint;

      setUp(() {
        smsService = _FakeSmsService();
        rateLimitService = _FakeRateLimitService();

        endpoint = AppAuthEndpoint(
          smsService: smsService,
          rateLimitService: rateLimitService,
        );
      });

      /// ينشئ مستخدمًا مصادقًا عليه مع ملف مِيْر، ويعيد جلسته.
      Future<Session> authenticatedSessionWithProfile({
        String phone = '',
      }) async {
        final session = sessionBuilder.build();
        final authUser = await const AuthUsers().create(session);

        await MeerUserProfile.db.insertRow(
          session,
          MeerUserProfile(
            authUserId: authUser.id,
            fullName: 'OTP Test User',
            phone: phone,
            role: 'customer',
            isSeller: false,
            storeName: null,
            storeAddress: null,
            storeCity: null,
            offersDelivery: false,
            deliveryFee: 0,
            createdAt: DateTime.now().toUtc(),
          ),
        );

        return sessionBuilder
            .copyWith(
              authentication: AuthenticationOverride.authenticationInfo(
                authUser.id.toString(),
                {},
              ),
            )
            .build();
      }

      setUpAll(() {
        AuthServices.set(
          tokenManagerBuilders: [
            JwtConfigFromPasswords(),
          ],
          identityProviderBuilders: [
            PhoneOtpIdpConfig(),
            GoogleIdpConfig(
              clientSecret: GoogleClientSecret.fromJsonString(
                '{"web":{"client_id":"test-client-id",'
                '"client_secret":"test-client-secret",'
                '"redirect_uris":[]}}',
              ),
            ),
          ],
          accountMergeConfig: createMeerAccountMergeConfig(),
        );
      });

      group('sendOtp', () {
        test(
          'when phone format is invalid then request is rejected',
          () async {
            for (final phone in ['invalid-phone', '', '   ', '0412345678']) {
              await expectLater(
                endpoint.sendOtp(sessionBuilder.build(), phone),
                throwsMeerException('INVALID_PHONE_FORMAT'),
                reason: 'phone: "$phone"',
              );
            }

            expect(rateLimitService.calls, 0);
            expect(smsService.sendCalls, 0);
          },
        );

        test(
          'when the SMS provider fails then false is returned instead of an '
          'invalid phone error',
          () async {
            smsService.sendResult = false;

            final result = await endpoint.sendOtp(
              sessionBuilder.build(),
              '0501234567',
            );

            expect(result, isFalse);
            expect(rateLimitService.calls, 1);
            expect(smsService.sendCalls, 1);
          },
        );

        test(
          'when rate limit rejects request then SMS is not sent',
          () async {
            rateLimitService.allowed = false;

            await expectLater(
              endpoint.sendOtp(
                sessionBuilder.build(),
                '0501234567',
              ),
              throwsMeerException('OTP_RATE_LIMITED'),
            );

            expect(rateLimitService.calls, 1);
            expect(
              rateLimitService.lastPurpose,
              OtpRateLimitService.sendPurpose,
            );
            expect(smsService.sendCalls, 0);
          },
        );

        test(
          'when rate limit allows request then SMS is sent',
          () async {
            final result = await endpoint.sendOtp(
              sessionBuilder.build(),
              '0501234567',
            );

            expect(result, isTrue);
            expect(rateLimitService.calls, 1);
            expect(smsService.sendCalls, 1);
            expect(smsService.lastPhone, '966501234567');
          },
        );
      });

      group('verifyOtp', () {
        test(
          'when a new phone is verified then an account and profile are created',
          () async {
            const phone = '966500000501';

            final session = sessionBuilder.build();

            final result = await endpoint.verifyOtp(
              session,
              phone,
              '123456',
            );

            // التأكد من إصدار جلسة المصادقة.
            expect(result, isA<AuthSuccess>());

            // التأكد من إنشاء حساب الهاتف.
            final account = await PhoneAuthAccount.db.findFirstRow(
              session,
              where: (t) => t.phone.equals(phone),
            );

            expect(account, isNotNull);

            // التأكد من إنشاء ملف المستخدم في مِيْر.
            final profile = await MeerUserProfile.db.findFirstRow(
              session,
              where: (t) => t.phone.equals(phone),
            );

            expect(profile, isNotNull);
            expect(profile!.authUserId, account!.authUserId);

            expect(smsService.verifyCalls, 1);
            expect(
              rateLimitService.lastPurpose,
              OtpRateLimitService.verifyPurpose,
            );
          },
        );
        test(
          'when an existing phone is verified then the existing account is reused',
          () async {
            const phone = '966500000502';

            final session = sessionBuilder.build();

            // إنشاء حساب مصادقة موجود مسبقًا.
            final authUser = await const AuthUsers().create(session);

            await PhoneAuthAccount.db.insertRow(
              session,
              PhoneAuthAccount(
                authUserId: authUser.id,
                phone: phone,
                createdAt: DateTime.now().toUtc(),
              ),
            );

            // تسجيل الدخول باستخدام رقم الهاتف نفسه.
            final result = await endpoint.verifyOtp(
              session,
              phone,
              '123456',
            );

            expect(result, isA<AuthSuccess>());

            // التأكد من عدم إنشاء ربط جديد للرقم.
            final accounts = await PhoneAuthAccount.db.count(
              session,
              where: (t) => t.phone.equals(phone),
            );

            expect(accounts, 1);

            // التأكد من ارتباط ملف مِيْر بالحساب الأصلي.
            final profile = await MeerUserProfile.db.findFirstRow(
              session,
              where: (t) => t.phone.equals(phone),
            );

            expect(profile, isNotNull);
            expect(profile!.authUserId, authUser.id);
          },
        );
        test(
          'when phone format is invalid then verification is rejected',
          () async {
            await expectLater(
              endpoint.verifyOtp(
                sessionBuilder.build(),
                'invalid-phone',
                '123456',
              ),
              throwsMeerException('INVALID_PHONE_FORMAT'),
            );

            expect(rateLimitService.calls, 0);
            expect(smsService.verifyCalls, 0);
          },
        );

        test(
          'when rate limit rejects verification then Authentica is not called',
          () async {
            rateLimitService.allowed = false;

            await expectLater(
              endpoint.verifyOtp(
                sessionBuilder.build(),
                '0501234567',
                '123456',
              ),
              throwsMeerException('OTP_RATE_LIMITED'),
            );

            expect(rateLimitService.calls, 1);
            expect(
              rateLimitService.lastPurpose,
              OtpRateLimitService.verifyPurpose,
            );
            expect(smsService.verifyCalls, 0);
          },
        );

        test(
          'when Authentica rejects OTP then verification fails',
          () async {
            smsService.verifyResult = false;

            await expectLater(
              endpoint.verifyOtp(
                sessionBuilder.build(),
                '0501234567',
                '000000',
              ),
              throwsMeerException('INVALID_PHONE_OTP'),
            );

            expect(rateLimitService.calls, 1);
            expect(smsService.verifyCalls, 1);
            expect(smsService.lastOtp, '000000');
          },
        );
        test(
          'when phone belongs to an existing Google account then automatic linking is rejected',
          () async {
            const phone = '966500000504';

            final session = sessionBuilder.build();

            // إنشاء حساب Google تجريبي.
            final googleUser = await const AuthUsers().create(session);

            // إنشاء ملف مِيْر المرتبط بحساب Google.
            await MeerUserProfile.db.insertRow(
              session,
              MeerUserProfile(
                authUserId: googleUser.id,
                fullName: 'Google Test User',
                phone: phone,
                role: 'customer',
                isSeller: false,
                storeName: null,
                storeAddress: null,
                storeCity: null,
                offersDelivery: false,
                deliveryFee: 0,
                createdAt: DateTime.now().toUtc(),
              ),
            );

            // محاولة تسجيل الدخول عبر الهاتف.
            await expectLater(
              endpoint.verifyOtp(
                session,
                phone,
                '123456',
              ),
              throwsMeerException('PHONE_ACCOUNT_LINK_REQUIRED'),
            );

            // يجب ألا يُنشأ ربط هاتف تلقائي.
            final accountCount = await PhoneAuthAccount.db.count(
              session,
              where: (t) => t.phone.equals(phone),
            );

            expect(accountCount, 0);
            expect(smsService.verifyCalls, 1);
          },
        );
      });

      group('linkVerifiedPhone', () {
        test(
          'when a verified phone is linked then the profile and phone account are updated',
          () async {
            const phone = '966500000503';

            final session = sessionBuilder.build();

            // إنشاء مستخدم مصادق عليه.
            final authUser = await const AuthUsers().create(session);

            // إنشاء ملف مِيْر بدون رقم هاتف.
            await MeerUserProfile.db.insertRow(
              session,
              MeerUserProfile(
                authUserId: authUser.id,
                fullName: 'OTP Test User',
                phone: '',
                role: 'customer',
                isSeller: false,
                storeName: null,
                storeAddress: null,
                storeCity: null,
                offersDelivery: false,
                deliveryFee: 0,
                createdAt: DateTime.now().toUtc(),
              ),
            );

            final authenticatedSession = sessionBuilder
                .copyWith(
                  authentication: AuthenticationOverride.authenticationInfo(
                    authUser.id.toString(),
                    {},
                  ),
                )
                .build();

            // تنفيذ ربط الهاتف.
            final result = await endpoint.linkVerifiedPhone(
              authenticatedSession,
              phone,
              '123456',
            );

            expect(result.phone, phone);
            expect(result.authUserId, authUser.id);

            // التأكد من إنشاء سجل الربط.
            final account = await PhoneAuthAccount.db.findFirstRow(
              session,
              where: (t) => t.phone.equals(phone),
            );

            expect(account, isNotNull);
            expect(account!.authUserId, authUser.id);

            expect(smsService.verifyCalls, 1);
          },
        );
        test(
          'when user is not authenticated then linking is rejected',
          () async {
            await expectLater(
              endpoint.linkVerifiedPhone(
                sessionBuilder.build(),
                '0501234567',
                '123456',
              ),
              throwsMeerException('AUTHENTICATION_REQUIRED'),
            );

            expect(rateLimitService.calls, 0);
            expect(smsService.verifyCalls, 0);
          },
        );

        test(
          'when rate limit rejects linking then Authentica is not called',
          () async {
            rateLimitService.allowed = false;

            final authUser = await const AuthUsers().create(
              sessionBuilder.build(),
            );

            final authenticatedSession = sessionBuilder
                .copyWith(
                  authentication: AuthenticationOverride.authenticationInfo(
                    authUser.id.toString(),
                    {},
                  ),
                )
                .build();

            await expectLater(
              endpoint.linkVerifiedPhone(
                authenticatedSession,
                '0501234567',
                '123456',
              ),
              throwsMeerException('OTP_RATE_LIMITED'),
            );

            expect(rateLimitService.calls, 1);
            expect(
              rateLimitService.lastPurpose,
              OtpRateLimitService.verifyPurpose,
            );
            expect(smsService.verifyCalls, 0);
          },
        );
        test(
          'when phone belongs to another account then linking is rejected',
          () async {
            const phone = '966500000505';

            final session = sessionBuilder.build();

            // إنشاء صاحب الحساب الحالي.
            final currentUser = await const AuthUsers().create(session);

            // إنشاء صاحب رقم الهاتف.
            final existingUser = await const AuthUsers().create(session);

            // إنشاء ملف المستخدم الحالي دون رقم هاتف.
            await MeerUserProfile.db.insertRow(
              session,
              MeerUserProfile(
                authUserId: currentUser.id,
                fullName: 'Current Test User',
                phone: '',
                role: 'customer',
                isSeller: false,
                storeName: null,
                storeAddress: null,
                storeCity: null,
                offersDelivery: false,
                deliveryFee: 0,
                createdAt: DateTime.now().toUtc(),
              ),
            );

            // ربط الرقم بحساب آخر مسبقًا.
            await PhoneAuthAccount.db.insertRow(
              session,
              PhoneAuthAccount(
                authUserId: existingUser.id,
                phone: phone,
                createdAt: DateTime.now().toUtc(),
              ),
            );

            final authenticatedSession = sessionBuilder
                .copyWith(
                  authentication: AuthenticationOverride.authenticationInfo(
                    currentUser.id.toString(),
                    {},
                  ),
                )
                .build();

            await expectLater(
              endpoint.linkVerifiedPhone(
                authenticatedSession,
                phone,
                '123456',
              ),
              throwsMeerException('PHONE_ALREADY_IN_USE'),
            );

            // التأكد من بقاء الرقم مرتبطًا بصاحبه الأصلي.
            final account = await PhoneAuthAccount.db.findFirstRow(
              session,
              where: (t) => t.phone.equals(phone),
            );

            expect(account, isNotNull);
            expect(account!.authUserId, existingUser.id);

            // التأكد من عدم تعديل ملف المستخدم الحالي.
            final profile = await MeerUserProfile.db.findFirstRow(
              session,
              where: (t) => t.authUserId.equals(currentUser.id),
            );

            expect(profile, isNotNull);
            expect(profile!.phone, '');

            expect(smsService.verifyCalls, 1);
          },
        );

        test(
          'when phone format is invalid then linking is rejected',
          () async {
            final session = await authenticatedSessionWithProfile();

            await expectLater(
              endpoint.linkVerifiedPhone(session, 'invalid-phone', '123456'),
              throwsMeerException('INVALID_PHONE_FORMAT'),
            );

            expect(rateLimitService.calls, 0);
            expect(smsService.verifyCalls, 0);
          },
        );

        test(
          'when the code is empty or rejected by Authentica then linking '
          'fails with an invalid OTP error',
          () async {
            final session = await authenticatedSessionWithProfile();

            await expectLater(
              endpoint.linkVerifiedPhone(session, '0501234567', '  '),
              throwsMeerException('INVALID_PHONE_OTP'),
            );

            expect(rateLimitService.calls, 0);

            smsService.verifyResult = false;

            await expectLater(
              endpoint.linkVerifiedPhone(session, '0501234567', '000000'),
              throwsMeerException('INVALID_PHONE_OTP'),
            );

            expect(rateLimitService.calls, 1);
            expect(smsService.verifyCalls, 1);
          },
        );

        test(
          'when the account already has a different verified phone then '
          'linking is rejected',
          () async {
            final session = await authenticatedSessionWithProfile(
              phone: '966500000601',
            );

            await PhoneAuthAccount.db.insertRow(
              sessionBuilder.build(),
              PhoneAuthAccount(
                authUserId: session.authenticated!.authUserId,
                phone: '966500000601',
                createdAt: DateTime.now().toUtc(),
              ),
            );

            await expectLater(
              endpoint.linkVerifiedPhone(session, '0500000602', '123456'),
              throwsMeerException('ACCOUNT_ALREADY_HAS_PHONE'),
            );

            final account = await PhoneAuthAccount.db.findFirstRow(
              sessionBuilder.build(),
              where: (t) => t.phone.equals('966500000602'),
            );

            expect(account, isNull);
          },
        );

        test(
          'when the phone is claimed by another profile without a phone '
          'account then linking is rejected without side effects',
          () async {
            const formattedPhone = '966501234575';

            final setupSession = sessionBuilder.build();
            final owner = await const AuthUsers().create(setupSession);

            // ملف قديم يحمل الرقم دون سجل PhoneAuthAccount.
            await MeerUserProfile.db.insertRow(
              setupSession,
              MeerUserProfile(
                authUserId: owner.id,
                fullName: 'Legacy Phone Owner',
                phone: formattedPhone,
                role: 'customer',
                isSeller: false,
                storeName: null,
                storeAddress: null,
                storeCity: null,
                offersDelivery: false,
                deliveryFee: 0,
                createdAt: DateTime.now().toUtc(),
              ),
            );

            final session = await authenticatedSessionWithProfile();
            final currentAuthUserId = session.authenticated!.authUserId;

            await expectLater(
              endpoint.linkVerifiedPhone(session, '0501234575', '123456'),
              throwsMeerException('PHONE_ALREADY_IN_USE'),
            );

            // تم التحقق من OTP قبل رفض الربط داخل المعاملة.
            expect(smsService.verifyCalls, 1);

            // لم يُنشأ سجل PhoneAuthAccount للرقم.
            final account = await PhoneAuthAccount.db.findFirstRow(
              setupSession,
              where: (t) => t.phone.equals(formattedPhone),
            );

            expect(account, isNull);

            // ملف المستخدم الحالي لم يتغير.
            final profile = await MeerUserProfile.db.findFirstRow(
              setupSession,
              where: (t) => t.authUserId.equals(currentAuthUserId),
            );

            expect(profile, isNotNull);
            expect(profile!.phone, '');
          },
        );

        test(
          'when the profile already has the phone but the link row is '
          'missing then linking repairs the PhoneAuthAccount',
          () async {
            const formattedPhone = '966501234576';

            final session = await authenticatedSessionWithProfile(
              phone: formattedPhone,
            );

            final result = await endpoint.linkVerifiedPhone(
              session,
              '0501234576',
              '123456',
            );

            expect(result.phone, formattedPhone);
            expect(result.authUserId, session.authenticated!.authUserId);

            final account = await PhoneAuthAccount.db.findFirstRow(
              sessionBuilder.build(),
              where: (t) => t.phone.equals(formattedPhone),
            );

            expect(account, isNotNull);
            expect(account!.authUserId, session.authenticated!.authUserId);
          },
        );

        test(
          'when the same phone is also claimed by another profile then '
          'linking is rejected',
          () async {
            const formattedPhone = '966501234577';

            final session = await authenticatedSessionWithProfile(
              phone: formattedPhone,
            );

            final setupSession = sessionBuilder.build();
            final otherUser = await const AuthUsers().create(setupSession);

            // ملف مستخدم آخر يطالب بالرقم نفسه.
            await MeerUserProfile.db.insertRow(
              setupSession,
              MeerUserProfile(
                authUserId: otherUser.id,
                fullName: 'Other Phone Owner',
                phone: formattedPhone,
                role: 'customer',
                isSeller: false,
                storeName: null,
                storeAddress: null,
                storeCity: null,
                offersDelivery: false,
                deliveryFee: 0,
                createdAt: DateTime.now().toUtc(),
              ),
            );

            await expectLater(
              endpoint.linkVerifiedPhone(session, '0501234577', '123456'),
              throwsMeerException('PHONE_ALREADY_IN_USE'),
            );

            // لم يُنشأ سجل ربط مفقود.
            final account = await PhoneAuthAccount.db.findFirstRow(
              setupSession,
              where: (t) => t.phone.equals(formattedPhone),
            );

            expect(account, isNull);
          },
        );
      });

      group('checkPhoneAvailableForLink', () {
        test(
          'when the caller is not authenticated then it is rejected',
          () async {
            await expectLater(
              endpoint.checkPhoneAvailableForLink(
                sessionBuilder.build(),
                '0501234567',
              ),
              throwsMeerException('AUTHENTICATION_REQUIRED'),
            );

            expect(smsService.sendCalls, 0);
            expect(smsService.verifyCalls, 0);
            expect(rateLimitService.calls, 0);
          },
        );

        test(
          'when phone format is invalid then it is rejected',
          () async {
            final session = await authenticatedSessionWithProfile();

            await expectLater(
              endpoint.checkPhoneAvailableForLink(session, 'invalid-phone'),
              throwsMeerException('INVALID_PHONE_FORMAT'),
            );

            expect(smsService.sendCalls, 0);
            expect(smsService.verifyCalls, 0);
            expect(rateLimitService.calls, 0);
          },
        );

        test(
          'when the phone is free then it returns true without SMS or '
          'rate-limit calls',
          () async {
            final session = await authenticatedSessionWithProfile();

            final result = await endpoint.checkPhoneAvailableForLink(
              session,
              '0501234568',
            );

            expect(result, isTrue);
            expect(smsService.sendCalls, 0);
            expect(smsService.verifyCalls, 0);
            expect(rateLimitService.calls, 0);
          },
        );

        test(
          'when the phone belongs to another account then it is rejected',
          () async {
            const phone = '0501234569';
            const formattedPhone = '966501234569';

            final setupSession = sessionBuilder.build();
            final owner = await const AuthUsers().create(setupSession);

            await PhoneAuthAccount.db.insertRow(
              setupSession,
              PhoneAuthAccount(
                authUserId: owner.id,
                phone: formattedPhone,
                createdAt: DateTime.now().toUtc(),
              ),
            );

            final session = await authenticatedSessionWithProfile();

            await expectLater(
              endpoint.checkPhoneAvailableForLink(session, phone),
              throwsMeerException('PHONE_ALREADY_IN_USE'),
            );

            expect(smsService.sendCalls, 0);
            expect(smsService.verifyCalls, 0);
            expect(rateLimitService.calls, 0);
          },
        );

        test(
          'when the phone is claimed by another profile without a phone '
          'account then it is rejected',
          () async {
            const formattedPhone = '966501234574';

            final setupSession = sessionBuilder.build();
            final owner = await const AuthUsers().create(setupSession);

            // ملف قديم يحمل الرقم دون سجل PhoneAuthAccount.
            await MeerUserProfile.db.insertRow(
              setupSession,
              MeerUserProfile(
                authUserId: owner.id,
                fullName: 'Legacy Phone Owner',
                phone: formattedPhone,
                role: 'customer',
                isSeller: false,
                storeName: null,
                storeAddress: null,
                storeCity: null,
                offersDelivery: false,
                deliveryFee: 0,
                createdAt: DateTime.now().toUtc(),
              ),
            );

            final session = await authenticatedSessionWithProfile();

            await expectLater(
              endpoint.checkPhoneAvailableForLink(session, '0501234574'),
              throwsMeerException('PHONE_ALREADY_IN_USE'),
            );

            expect(smsService.sendCalls, 0);
            expect(smsService.verifyCalls, 0);
            expect(rateLimitService.calls, 0);
          },
        );

        test(
          'when the current account already has a different verified phone '
          'then it is rejected',
          () async {
            final session = await authenticatedSessionWithProfile(
              phone: '966500000705',
            );

            await PhoneAuthAccount.db.insertRow(
              sessionBuilder.build(),
              PhoneAuthAccount(
                authUserId: session.authenticated!.authUserId,
                phone: '966500000705',
                createdAt: DateTime.now().toUtc(),
              ),
            );

            await expectLater(
              endpoint.checkPhoneAvailableForLink(session, '0500000706'),
              throwsMeerException('ACCOUNT_ALREADY_HAS_PHONE'),
            );

            // رقم الحساب نفسه يبقى متاحًا.
            final samePhone = await endpoint.checkPhoneAvailableForLink(
              session,
              '966500000705',
            );

            expect(samePhone, isTrue);
          },
        );

        test(
          'when the phone row belongs to the current auth user then it is '
          'not treated as another user\'s phone',
          () async {
            const formattedPhone = '966501234571';

            final session = await authenticatedSessionWithProfile();
            final authUserId = session.authenticated!.authUserId;

            await PhoneAuthAccount.db.insertRow(
              sessionBuilder.build(),
              PhoneAuthAccount(
                authUserId: authUserId,
                phone: formattedPhone,
                createdAt: DateTime.now().toUtc(),
              ),
            );

            final result = await endpoint.checkPhoneAvailableForLink(
              session,
              '0501234571',
            );

            expect(result, isTrue);
          },
        );

        test(
          'when the phone is already registered then login still sends OTP '
          'and verifyOtp reuses the existing account',
          () async {
            const phone = '0501234572';
            const formattedPhone = '966501234572';

            final setupSession = sessionBuilder.build();
            final owner = await const AuthUsers().create(setupSession);

            await PhoneAuthAccount.db.insertRow(
              setupSession,
              PhoneAuthAccount(
                authUserId: owner.id,
                phone: formattedPhone,
                createdAt: DateTime.now().toUtc(),
              ),
            );

            // الفحص المسبق يرفض الربط من حساب آخر.
            final otherSession = await authenticatedSessionWithProfile();

            await expectLater(
              endpoint.checkPhoneAvailableForLink(otherSession, phone),
              throwsMeerException('PHONE_ALREADY_IN_USE'),
            );

            // تسجيل الدخول العادي لا يتأثر: يُرسل OTP ويعيد استخدام الحساب.
            final sent = await endpoint.sendOtp(
              sessionBuilder.build(),
              phone,
            );

            expect(sent, isTrue);
            expect(smsService.sendCalls, 1);

            final authSuccess = await endpoint.verifyOtp(
              sessionBuilder.build(),
              phone,
              '123456',
            );

            expect(authSuccess, isA<AuthSuccess>());

            final profile = await MeerUserProfile.db.findFirstRow(
              setupSession,
              where: (t) => t.phone.equals(formattedPhone),
            );

            expect(profile, isNotNull);
            expect(profile!.authUserId, owner.id);
          },
        );
      });

      group('getLinkedAuthMethods', () {
        /// يضيف حساب Google حقيقيًا مرتبطًا بالجلسة الحالية.
        Future<void> linkGoogleAccount(Session session, String userId) {
          return GoogleAccount.db.insertRow(
            sessionBuilder.build(),
            GoogleAccount(
              authUserId: session.authenticated!.authUserId,
              email: 'user-$userId@example.com',
              userIdentifier: 'google-sub-$userId',
            ),
          );
        }

        test(
          'when the caller is not authenticated then it is rejected',
          () async {
            await expectLater(
              endpoint.getLinkedAuthMethods(sessionBuilder.build()),
              throwsMeerException('AUTHENTICATION_REQUIRED'),
            );
          },
        );

        test(
          'when the account has only a phone then phoneLinked is true and '
          'googleLinked is false',
          () async {
            const formattedPhone = '966501234580';

            final session = await authenticatedSessionWithProfile(
              phone: formattedPhone,
            );

            await PhoneAuthAccount.db.insertRow(
              sessionBuilder.build(),
              PhoneAuthAccount(
                authUserId: session.authenticated!.authUserId,
                phone: formattedPhone,
                createdAt: DateTime.now().toUtc(),
              ),
            );

            final result = await endpoint.getLinkedAuthMethods(session);

            expect(result.phoneLinked, isTrue);
            expect(result.googleLinked, isFalse);
          },
        );

        test(
          'when the account has only Google then phoneLinked is false and '
          'googleLinked is true',
          () async {
            final session = await authenticatedSessionWithProfile();

            await linkGoogleAccount(session, 'google-only');

            final result = await endpoint.getLinkedAuthMethods(session);

            expect(result.phoneLinked, isFalse);
            expect(result.googleLinked, isTrue);
          },
        );

        test(
          'when the account has both methods then both are true',
          () async {
            const formattedPhone = '966501234581';

            final session = await authenticatedSessionWithProfile(
              phone: formattedPhone,
            );

            await PhoneAuthAccount.db.insertRow(
              sessionBuilder.build(),
              PhoneAuthAccount(
                authUserId: session.authenticated!.authUserId,
                phone: formattedPhone,
                createdAt: DateTime.now().toUtc(),
              ),
            );

            await linkGoogleAccount(session, 'both');

            final result = await endpoint.getLinkedAuthMethods(session);

            expect(result.phoneLinked, isTrue);
            expect(result.googleLinked, isTrue);
          },
        );

        test(
          'when the profile has a valid phone but no PhoneAuthAccount row '
          'then phoneLinked is false',
          () async {
            const formattedPhone = '966501234582';

            final session = await authenticatedSessionWithProfile(
              phone: formattedPhone,
            );

            // رقم الملف وحده لا يثبت التوثيق: PhoneAuthAccount هو
            // مصدر الحقيقة الوحيد.
            final account = await PhoneAuthAccount.db.findFirstRow(
              sessionBuilder.build(),
              where: (t) =>
                  t.authUserId.equals(session.authenticated!.authUserId),
            );

            expect(account, isNull);

            final result = await endpoint.getLinkedAuthMethods(session);

            expect(result.phoneLinked, isFalse);
            expect(result.googleLinked, isFalse);
          },
        );

        test(
          'when a PhoneAuthAccount belongs to another user only then '
          'phoneLinked is false',
          () async {
            const formattedPhone = '966501234583';

            final session = await authenticatedSessionWithProfile(
              phone: formattedPhone,
            );

            final setup = sessionBuilder.build();
            final otherUser = await const AuthUsers().create(setup);

            await PhoneAuthAccount.db.insertRow(
              setup,
              PhoneAuthAccount(
                authUserId: otherUser.id,
                phone: formattedPhone,
                createdAt: DateTime.now().toUtc(),
              ),
            );

            final result = await endpoint.getLinkedAuthMethods(session);

            expect(result.phoneLinked, isFalse);
          },
        );

        test(
          'when the only PhoneAuthAccount has an invalid phone format then '
          'phoneLinked is false',
          () async {
            final session = await authenticatedSessionWithProfile();

            await PhoneAuthAccount.db.insertRow(
              sessionBuilder.build(),
              PhoneAuthAccount(
                authUserId: session.authenticated!.authUserId,
                phone: 'not-a-phone',
                createdAt: DateTime.now().toUtc(),
              ),
            );

            final result = await endpoint.getLinkedAuthMethods(session);

            expect(result.phoneLinked, isFalse);
          },
        );

        test(
          'when the user has multiple valid PhoneAuthAccount rows then '
          'phoneLinked is false because the identity is ambiguous',
          () async {
            final session = await authenticatedSessionWithProfile();
            final authUserId = session.authenticated!.authUserId;
            final now = DateTime.now().toUtc();

            for (final phone in ['966501234584', '966501234585']) {
              await PhoneAuthAccount.db.insertRow(
                sessionBuilder.build(),
                PhoneAuthAccount(
                  authUserId: authUserId,
                  phone: phone,
                  createdAt: now,
                ),
              );
            }

            final result = await endpoint.getLinkedAuthMethods(session);

            expect(result.phoneLinked, isFalse);
          },
        );

        test(
          'when the account has neither method then both are false',
          () async {
            final session = await authenticatedSessionWithProfile();

            final result = await endpoint.getLinkedAuthMethods(session);

            expect(result.phoneLinked, isFalse);
            expect(result.googleLinked, isFalse);
          },
        );

        test(
          'when the session comes from a real phone OTP login then '
          'phoneLinked is true, so a genuine session never reports both '
          'methods unlinked',
          () async {
            const phone = '0501234590';
            const formattedPhone = '966501234590';

            await endpoint.sendOtp(sessionBuilder.build(), phone);

            final authSuccess = await endpoint.verifyOtp(
              sessionBuilder.build(),
              phone,
              '123456',
            );

            expect(authSuccess, isA<AuthSuccess>());

            // تسجيل الدخول يُصدر جلسة لهوية PhoneAuthAccount دائمًا.
            final account = await PhoneAuthAccount.db.findFirstRow(
              sessionBuilder.build(),
              where: (t) => t.phone.equals(formattedPhone),
            );

            expect(account, isNotNull);

            final session = sessionBuilder
                .copyWith(
                  authentication: AuthenticationOverride.authenticationInfo(
                    account!.authUserId.toString(),
                    {},
                  ),
                )
                .build();

            final result = await endpoint.getLinkedAuthMethods(session);

            expect(result.phoneLinked, isTrue);
            expect(result.googleLinked, isFalse);
          },
        );

        test(
          'the response contains only the phoneLinked and googleLinked '
          'boolean fields',
          () async {
            final session = await authenticatedSessionWithProfile();

            final result = await endpoint.getLinkedAuthMethods(session);

            expect(result.phoneLinked, isA<bool>());
            expect(result.googleLinked, isA<bool>());

            final serialized = result.toJson()..remove('__className__');

            expect(
              serialized.keys,
              unorderedEquals(['phoneLinked', 'googleLinked']),
            );
          },
        );
      });

      group('with the real OTP rate limiter', () {
        late AppAuthEndpoint protectedEndpoint;

        setUp(() {
          protectedEndpoint = AppAuthEndpoint(
            smsService: smsService,
            rateLimitService: OtpRateLimitService(
              clientIpResolver: (_) => '192.0.2.77',
            ),
          );
        });

        Future<int> countAttempts(String purpose) => OtpAttempt.db.count(
          sessionBuilder.build(),
          where: (t) => t.purpose.equals(purpose),
        );

        test(
          'when a send is allowed then the attempt is recorded before '
          'Authentica is called',
          () async {
            int? attemptsSeenByProvider;

            smsService.onSend = () async {
              attemptsSeenByProvider = await countAttempts(
                OtpRateLimitService.sendPurpose,
              );
            };

            final result = await protectedEndpoint.sendOtp(
              sessionBuilder.build(),
              '0500000701',
            );

            expect(result, isTrue);
            expect(attemptsSeenByProvider, 1);
          },
        );

        test(
          'when a second send follows within 60 seconds then it is rate '
          'limited and no SMS is sent',
          () async {
            await protectedEndpoint.sendOtp(
              sessionBuilder.build(),
              '0500000702',
            );

            await expectLater(
              protectedEndpoint.sendOtp(sessionBuilder.build(), '0500000702'),
              throwsMeerException('OTP_RATE_LIMITED'),
            );

            expect(smsService.sendCalls, 1);
            expect(await countAttempts(OtpRateLimitService.sendPurpose), 1);
          },
        );

        test(
          'when the SMS provider fails then the attempt still counts against '
          'the limits',
          () async {
            smsService.sendResult = false;

            expect(
              await protectedEndpoint.sendOtp(
                sessionBuilder.build(),
                '0500000703',
              ),
              isFalse,
            );

            await expectLater(
              protectedEndpoint.sendOtp(sessionBuilder.build(), '0500000703'),
              throwsMeerException('OTP_RATE_LIMITED'),
            );

            expect(smsService.sendCalls, 1);
          },
        );

        test(
          'when the phone format is invalid then no attempt is recorded',
          () async {
            await expectLater(
              protectedEndpoint.sendOtp(sessionBuilder.build(), '12345'),
              throwsMeerException('INVALID_PHONE_FORMAT'),
            );

            expect(await countAttempts(OtpRateLimitService.sendPurpose), 0);
          },
        );

        test(
          'when verifyOtp and linkVerifiedPhone are mixed then they share '
          'one verification counter for the phone',
          () async {
            const phone = '0500000704';

            smsService.verifyResult = false;

            final linkSession = await authenticatedSessionWithProfile();

            // 5 محاولات مسموحة خلال 10 دقائق، موزعة على المسارين.
            for (var i = 0; i < 3; i++) {
              await expectLater(
                protectedEndpoint.verifyOtp(
                  sessionBuilder.build(),
                  phone,
                  '000000',
                ),
                throwsMeerException('INVALID_PHONE_OTP'),
              );
            }

            for (var i = 0; i < 2; i++) {
              await expectLater(
                protectedEndpoint.linkVerifiedPhone(
                  linkSession,
                  phone,
                  '000000',
                ),
                throwsMeerException('INVALID_PHONE_OTP'),
              );
            }

            expect(smsService.verifyCalls, 5);

            // المحاولة السادسة مرفوضة من أي مسار، حتى لو كان الرمز صحيحًا.
            smsService.verifyResult = true;

            await expectLater(
              protectedEndpoint.linkVerifiedPhone(linkSession, phone, '123456'),
              throwsMeerException('OTP_RATE_LIMITED'),
            );
            await expectLater(
              protectedEndpoint.verifyOtp(
                sessionBuilder.build(),
                phone,
                '123456',
              ),
              throwsMeerException('OTP_RATE_LIMITED'),
            );

            expect(smsService.verifyCalls, 5);
            expect(await countAttempts(OtpRateLimitService.verifyPurpose), 5);
          },
        );
      });
    },
  );

  withServerpod(
    'Given Google account linking for a phone-verified account',
    (sessionBuilder, _) {
      late _FakeGoogleIdTokenVerifier verifier;
      late AppAuthEndpoint endpoint;
      late List<UuidValue> revokedAuthUserIds;
      late bool secondaryDeletedWhenRevoked;

      setUp(() {
        verifier = _FakeGoogleIdTokenVerifier();
        revokedAuthUserIds = [];
        secondaryDeletedWhenRevoked = false;

        endpoint = AppAuthEndpoint(
          smsService: _FakeSmsService(),
          rateLimitService: _FakeRateLimitService(),
          googleIdTokenVerifier: verifier.verify,
          authenticationRevoker: (session, authUserId) async {
            revokedAuthUserIds.add(authUserId);

            final removedUser = await AuthUser.db.findById(
              session,
              authUserId,
            );

            secondaryDeletedWhenRevoked = removedUser == null;
          },
        );
      });

      /// ينشئ ملف مِيْر برقم هاتف صالح وجهلسة مصادقة مقابلة.
      Future<(Session, MeerUserProfile)> createPhoneVerifiedUser({
        String phone = '966500000801',
        bool withPhoneAccount = true,
      }) async {
        final session = sessionBuilder.build();
        final authUser = await const AuthUsers().create(session);
        final now = DateTime.now().toUtc();
        final normalizedPhone = phone.trim();

        final profile = await MeerUserProfile.db.insertRow(
          session,
          MeerUserProfile(
            authUserId: authUser.id,
            fullName: 'Google Link User',
            phone: normalizedPhone,
            role: 'customer',
            isSeller: false,
            createdAt: now,
          ),
        );

        // إنشاء هوية الهاتف الفعلية إذا كان الحساب يملك رقمًا موثقًا.
        if (normalizedPhone.isNotEmpty && withPhoneAccount) {
          await PhoneAuthAccount.db.insertRow(
            session,
            PhoneAuthAccount(
              authUserId: authUser.id,
              phone: normalizedPhone,
              createdAt: now,
            ),
          );
        }

        final authenticated = sessionBuilder
            .copyWith(
              authentication: AuthenticationOverride.authenticationInfo(
                authUser.id.toString(),
                {},
              ),
            )
            .build();

        return (authenticated, profile);
      }

      setUpAll(() {
        AuthServices.set(
          tokenManagerBuilders: [
            JwtConfigFromPasswords(),
          ],
          identityProviderBuilders: [
            PhoneOtpIdpConfig(),
            GoogleIdpConfig(
              clientSecret: GoogleClientSecret.fromJsonString(
                '{"web":{"client_id":"test-client-id",'
                '"client_secret":"test-client-secret",'
                '"redirect_uris":[]}}',
              ),
            ),
          ],
          accountMergeConfig: createMeerAccountMergeConfig(),
        );
      });

      group('linkGoogleAccount', () {
        test(
          'when the caller is not authenticated then linking is rejected',
          () async {
            await expectLater(
              endpoint.linkGoogleAccount(
                sessionBuilder.build(),
                'google-id-token',
              ),
              throwsMeerException('AUTHENTICATION_REQUIRED'),
            );

            expect(verifier.calls, 0);
          },
        );

        test(
          'when the ID token cannot be verified then linking is rejected '
          'without side effects',
          () async {
            verifier.error = GoogleIdTokenVerificationException();

            final (session, _) = await createPhoneVerifiedUser();

            await expectLater(
              endpoint.linkGoogleAccount(session, 'bad-token'),
              throwsMeerException('INVALID_GOOGLE_TOKEN'),
            );

            expect(await GoogleAccount.db.count(sessionBuilder.build()), 0);
          },
        );

        test(
          'when the account has no verified phone then linking is rejected',
          () async {
            verifier.resolver = (token) => googleDetails(
              userIdentifier: 'google-sub-unverified',
            );

            final (session, _) = await createPhoneVerifiedUser(phone: '');

            await expectLater(
              endpoint.linkGoogleAccount(session, 'google-id-token'),
              throwsMeerException('PHONE_NOT_VERIFIED'),
            );

            expect(await GoogleAccount.db.count(sessionBuilder.build()), 0);
          },
        );

        test(
          'when the profile has a valid phone but no PhoneAuthAccount row '
          'then linking is rejected',
          () async {
            verifier.resolver = (token) => googleDetails(
              userIdentifier: 'google-sub-unverified-profile',
            );

            // رقم الملف وحده لا يثبت التوثيق؛ يلزم سجل
            // PhoneAuthAccount صالح مرتبط بالحساب الحالي.
            final (session, _) = await createPhoneVerifiedUser(
              withPhoneAccount: false,
            );

            await expectLater(
              endpoint.linkGoogleAccount(session, 'google-id-token'),
              throwsMeerException('PHONE_NOT_VERIFIED'),
            );

            expect(await GoogleAccount.db.count(sessionBuilder.build()), 0);
          },
        );

        test(
          'when linking a valid Google identity then it is attached to the '
          'current AuthUser without changing the profile or session',
          () async {
            verifier.resolver = (token) => googleDetails(
              userIdentifier: 'google-sub-valid',
              email: 'linked@example.com',
            );

            final (session, profile) = await createPhoneVerifiedUser();
            final authUserId = session.authenticated!.authUserId;
            final authUserCount = await AuthUser.db.count(
              sessionBuilder.build(),
            );

            final result = await endpoint.linkGoogleAccount(
              session,
              'google-id-token-valid',
            );

            expect(result.phoneLinked, isTrue);
            expect(result.googleLinked, isTrue);
            expect(verifier.lastToken, 'google-id-token-valid');

            final account = await GoogleAccount.db.findFirstRow(
              sessionBuilder.build(),
              where: (t) => t.userIdentifier.equals('google-sub-valid'),
            );

            expect(account, isNotNull);
            expect(account!.authUserId, authUserId);
            expect(account.email, 'linked@example.com');

            // لا AuthUser جديد، والملف والجلسة لم تتغير.
            expect(
              await AuthUser.db.count(sessionBuilder.build()),
              authUserCount,
            );

            final updatedProfile = await MeerUserProfile.db.findById(
              sessionBuilder.build(),
              profile.id!,
            );

            expect(updatedProfile!.id, profile.id);
            expect(updatedProfile.authUserId, authUserId);
            expect(updatedProfile.phone, '966500000801');
            expect(session.authenticated!.authUserId, authUserId);
          },
        );

        test(
          'when linked then the same session reports googleLinked',
          () async {
            verifier.resolver = (token) => googleDetails(
              userIdentifier: 'google-sub-session',
            );

            final (session, _) = await createPhoneVerifiedUser();

            await endpoint.linkGoogleAccount(session, 'google-id-token');

            final methods = await endpoint.getLinkedAuthMethods(session);

            expect(methods.phoneLinked, isTrue);
            expect(methods.googleLinked, isTrue);
          },
        );

        test(
          'when the Google identity belongs to another account then linking '
          'is rejected without side effects',
          () async {
            final setupSession = sessionBuilder.build();
            final otherUser = await const AuthUsers().create(setupSession);

            await GoogleAccount.db.insertRow(
              setupSession,
              GoogleAccount(
                authUserId: otherUser.id,
                email: 'taken@example.com',
                userIdentifier: 'google-sub-taken',
              ),
            );

            verifier.resolver = (token) => googleDetails(
              userIdentifier: 'google-sub-taken',
            );

            final (session, _) = await createPhoneVerifiedUser();
            final countBefore = await GoogleAccount.db.count(setupSession);

            await expectLater(
              endpoint.linkGoogleAccount(session, 'google-id-token'),
              throwsMeerException('GOOGLE_ACCOUNT_ALREADY_IN_USE'),
            );

            expect(await GoogleAccount.db.count(setupSession), countBefore);
          },
        );

        test(
          'when the account already has a Google identity then a different '
          'one is rejected and the original is kept',
          () async {
            final (session, _) = await createPhoneVerifiedUser();
            final authUserId = session.authenticated!.authUserId;

            await GoogleAccount.db.insertRow(
              sessionBuilder.build(),
              GoogleAccount(
                authUserId: authUserId,
                email: 'first@example.com',
                userIdentifier: 'google-sub-first',
              ),
            );

            verifier.resolver = (token) => googleDetails(
              userIdentifier: 'google-sub-second',
            );

            await expectLater(
              endpoint.linkGoogleAccount(session, 'google-id-token-2'),
              throwsMeerException('ACCOUNT_ALREADY_HAS_GOOGLE'),
            );

            final accounts = await GoogleAccount.db.find(
              sessionBuilder.build(),
              where: (t) => t.authUserId.equals(authUserId),
            );

            expect(accounts, hasLength(1));
            expect(accounts.single.userIdentifier, 'google-sub-first');
          },
        );

        test(
          'when two different Google identities share the same email then '
          'each can link to its own account',
          () async {
            // البريد الإلكتروني ليس مفتاح هوية ولا قيدًا فريدًا؛
            // التمييز يتم عبر userIdentifier فقط.
            verifier.resolver = (token) => googleDetails(
              userIdentifier: token == 'token-a'
                  ? 'google-sub-a'
                  : 'google-sub-b',
              email: 'shared@example.com',
            );

            final (sessionA, profileA) = await createPhoneVerifiedUser(
              phone: '966500000811',
            );
            final (sessionB, profileB) = await createPhoneVerifiedUser(
              phone: '966500000812',
            );

            final resultA = await endpoint.linkGoogleAccount(
              sessionA,
              'token-a',
            );
            final resultB = await endpoint.linkGoogleAccount(
              sessionB,
              'token-b',
            );

            expect(resultA.googleLinked, isTrue);
            expect(resultB.googleLinked, isTrue);

            final setup = sessionBuilder.build();
            final accountA = await GoogleAccount.db.findFirstRow(
              setup,
              where: (t) => t.userIdentifier.equals('google-sub-a'),
            );
            final accountB = await GoogleAccount.db.findFirstRow(
              setup,
              where: (t) => t.userIdentifier.equals('google-sub-b'),
            );

            expect(accountA, isNotNull);
            expect(accountA!.authUserId, profileA.authUserId);
            expect(accountB, isNotNull);
            expect(accountB!.authUserId, profileB.authUserId);
            expect(accountA.authUserId, isNot(accountB.authUserId));
          },
        );

        test(
          'when the same Google identity is linked twice then the retry is '
          'idempotent',
          () async {
            verifier.resolver = (token) => googleDetails(
              userIdentifier: 'google-sub-same',
            );

            final (session, _) = await createPhoneVerifiedUser();

            await endpoint.linkGoogleAccount(session, 'google-id-token');

            final second = await endpoint.linkGoogleAccount(
              session,
              'google-id-token',
            );

            expect(second.phoneLinked, isTrue);
            expect(second.googleLinked, isTrue);
            expect(
              await GoogleAccount.db.count(
                sessionBuilder.build(),
                where: (t) => t.userIdentifier.equals('google-sub-same'),
              ),
              1,
            );
          },
        );
      });

      group('confirmGoogleAccountMerge', () {
        test(
          'when the user confirms merging then the phone identity and '
          'application data move to Google account and secondary '
          'authentication is revoked after commit',
          () async {
            const phone = '966500000850';
            const googleIdentifier = 'google-sub-merge-confirm';

            verifier.resolver = (_) => googleDetails(
              userIdentifier: googleIdentifier,
              email: 'primary@example.com',
            );

            final setupSession = sessionBuilder.build();
            final now = DateTime.now().toUtc();

            // الحساب الأساسي: Google-only.
            final primaryUser = await const AuthUsers().create(setupSession);

            final primaryProfile = await MeerUserProfile.db.insertRow(
              setupSession,
              MeerUserProfile(
                authUserId: primaryUser.id,
                fullName: 'Google Primary',
                phone: '',
                role: 'customer',
                isSeller: false,
                createdAt: now,
              ),
            );

            await GoogleAccount.db.insertRow(
              setupSession,
              GoogleAccount(
                authUserId: primaryUser.id,
                email: 'primary@example.com',
                userIdentifier: googleIdentifier,
              ),
            );

            // الحساب الثانوي: Phone-only.
            // الدالة تنشئ PhoneAuthAccount أيضًا.
            final (secondarySession, secondaryProfile) =
                await createPhoneVerifiedUser(phone: phone);

            final secondaryUserId = secondarySession.authenticated!.authUserId;

            // إنشاء طلب الموافقة أولًا.
            final mergeRequest = await endpoint.requestGoogleAccountMerge(
              secondarySession,
              'google-merge-confirm-token',
            );

            expect(mergeRequest.primaryDisplayName, 'Google Primary');
            expect(mergeRequest.primaryIsSeller, isFalse);
            expect(
              mergeRequest.expiresAt.isAfter(DateTime.now().toUtc()),
              isTrue,
            );

            // تأكيد الدمج باستخدام رمز الطلب الذي أعاده الخادم.
            await endpoint.confirmGoogleAccountMerge(
              secondarySession,
              'google-merge-confirm-token',
              mergeRequest.requestToken,
            );

            // محاولة إعادة استخدام نفس رمز الموافقة بعد نجاح الدمج.
            await expectLater(
              endpoint.confirmGoogleAccountMerge(
                secondarySession,
                'google-merge-confirm-token',
                mergeRequest.requestToken,
              ),
              throwsMeerException('GOOGLE_ACCOUNT_MERGE_UNAVAILABLE'),
            );

            final verificationSession = sessionBuilder.build();

            // تأكد من حذف الحساب الثانوي.
            expect(
              await AuthUser.db.findById(
                verificationSession,
                secondaryUserId,
              ),
              isNull,
            );

            // تأكد من حذف ملفه عبر Cascade.
            expect(
              await MeerUserProfile.db.findById(
                verificationSession,
                secondaryProfile.id!,
              ),
              isNull,
            );

            // ملف الحساب الأساسي محفوظ.
            final storedPrimaryProfile = await MeerUserProfile.db.findById(
              verificationSession,
              primaryProfile.id!,
            );

            expect(storedPrimaryProfile, isNotNull);
            expect(storedPrimaryProfile!.authUserId, primaryUser.id);
            expect(storedPrimaryProfile.fullName, 'Google Primary');
            expect(storedPrimaryProfile.phone, phone);

            // هوية Google لا تزال مرتبطة بالحساب الأساسي.
            final googleAccount = await GoogleAccount.db.findFirstRow(
              verificationSession,
              where: (t) => t.userIdentifier.equals(googleIdentifier),
            );

            expect(googleAccount, isNotNull);
            expect(googleAccount!.authUserId, primaryUser.id);

            // هوية الهاتف انتقلت إلى الحساب الأساسي.
            final phoneAccount = await PhoneAuthAccount.db.findFirstRow(
              verificationSession,
              where: (t) => t.phone.equals(phone),
            );

            expect(phoneAccount, isNotNull);
            expect(phoneAccount!.authUserId, primaryUser.id);

            // طلب الموافقة استُهلك وحُذف بعد نجاح الدمج.
            expect(
              await GoogleAccountMergeRequest.db.count(
                verificationSession,
                where: (t) => t.userToRemoveId.equals(secondaryUserId),
              ),
              0,
            );

            // إبطال المصادقة حدث مرة واحدة وبعد حذف الحساب الثانوي.
            expect(revokedAuthUserIds, [secondaryUserId]);
            expect(secondaryDeletedWhenRevoked, isTrue);

            // تم التحقق من Google ثلاث مرات.
            expect(verifier.calls, 3);
            expect(verifier.lastToken, 'google-merge-confirm-token');
          },
        );

        test(
          'when primary and secondary profiles have different phone numbers '
          'then creating the merge request is rejected without side effects',
          () async {
            const primaryPhone = '966500000851';
            const secondaryPhone = '966500000852';
            const googleIdentifier = 'google-sub-merge-phone-conflict';

            verifier.resolver = (_) => googleDetails(
              userIdentifier: googleIdentifier,
            );

            final setupSession = sessionBuilder.build();
            final now = DateTime.now().toUtc();

            // الحساب الأساسي: Google مع رقم قديم في الملف الشخصي
            // دون PhoneAuthAccount row.
            final primaryUser = await const AuthUsers().create(setupSession);

            final primaryProfile = await MeerUserProfile.db.insertRow(
              setupSession,
              MeerUserProfile(
                authUserId: primaryUser.id,
                fullName: 'Google Primary',
                phone: primaryPhone,
                role: 'customer',
                isSeller: false,
                createdAt: now,
              ),
            );

            await GoogleAccount.db.insertRow(
              setupSession,
              GoogleAccount(
                authUserId: primaryUser.id,
                email: 'primary@example.com',
                userIdentifier: googleIdentifier,
              ),
            );

            // الحساب الثانوي: هاتف موثق.
            final (secondarySession, secondaryProfile) =
                await createPhoneVerifiedUser(phone: secondaryPhone);

            final secondaryUserId = secondarySession.authenticated!.authUserId;

            // يجب رفض إنشاء الطلب بسبب اختلاف الرقمين.
            await expectLater(
              endpoint.requestGoogleAccountMerge(
                secondarySession,
                'google-merge-phone-conflict-token',
              ),
              throwsMeerException('ACCOUNT_MERGE_PHONE_CONFLICT'),
            );

            final verificationSession = sessionBuilder.build();

            // الحسابان ما زالا موجودين.
            expect(
              await AuthUser.db.findById(
                verificationSession,
                primaryUser.id,
              ),
              isNotNull,
            );

            expect(
              await AuthUser.db.findById(
                verificationSession,
                secondaryUserId,
              ),
              isNotNull,
            );

            // الملفان لم يتغيرا.
            final storedPrimaryProfile = await MeerUserProfile.db.findById(
              verificationSession,
              primaryProfile.id!,
            );

            final storedSecondaryProfile = await MeerUserProfile.db.findById(
              verificationSession,
              secondaryProfile.id!,
            );

            expect(storedPrimaryProfile, isNotNull);
            expect(storedPrimaryProfile!.phone, primaryPhone);

            expect(storedSecondaryProfile, isNotNull);
            expect(storedSecondaryProfile!.phone, secondaryPhone);

            // هوية الهاتف بقيت في الحساب الثانوي.
            final phoneAccount = await PhoneAuthAccount.db.findFirstRow(
              verificationSession,
              where: (t) => t.phone.equals(secondaryPhone),
            );

            expect(phoneAccount, isNotNull);
            expect(phoneAccount!.authUserId, secondaryUserId);

            // هوية Google بقيت في الحساب الأساسي.
            final googleAccount = await GoogleAccount.db.findFirstRow(
              verificationSession,
              where: (t) => t.userIdentifier.equals(googleIdentifier),
            );

            expect(googleAccount, isNotNull);
            expect(googleAccount!.authUserId, primaryUser.id);

            // لم يحدث إبطال للمصادقة.
            expect(revokedAuthUserIds, isEmpty);
          },
        );

        test(
          'when both accounts own stores then creating the merge request '
          'is rejected without side effects',
          () async {
            const phone = '966500000853';
            const googleIdentifier = 'google-sub-merge-seller-conflict';

            verifier.resolver = (_) => googleDetails(
              userIdentifier: googleIdentifier,
            );

            final setupSession = sessionBuilder.build();
            final now = DateTime.now().toUtc();

            // الحساب الأساسي: Google وبائع.
            final primaryUser = await const AuthUsers().create(setupSession);

            final primaryProfile = await MeerUserProfile.db.insertRow(
              setupSession,
              MeerUserProfile(
                authUserId: primaryUser.id,
                fullName: 'Google Primary Seller',
                phone: '',
                role: 'seller',
                isSeller: true,
                storeName: 'Primary Store',
                createdAt: now,
              ),
            );

            await GoogleAccount.db.insertRow(
              setupSession,
              GoogleAccount(
                authUserId: primaryUser.id,
                email: 'primary@example.com',
                userIdentifier: googleIdentifier,
              ),
            );

            // الحساب الثانوي: هاتف وبائع.
            final (secondarySession, secondaryProfile) =
                await createPhoneVerifiedUser(phone: phone);

            final secondaryUserId = secondarySession.authenticated!.authUserId;

            secondaryProfile
              ..isSeller = true
              ..role = 'seller'
              ..storeName = 'Secondary Store';

            await MeerUserProfile.db.updateRow(
              setupSession,
              secondaryProfile,
            );

            // يجب رفض إنشاء الطلب عند وجود متجرين.
            await expectLater(
              endpoint.requestGoogleAccountMerge(
                secondarySession,
                'google-merge-seller-conflict-token',
              ),
              throwsMeerException('ACCOUNT_MERGE_SELLER_CONFLICT'),
            );

            final verificationSession = sessionBuilder.build();

            // الحسابان ما زالا موجودين.
            expect(
              await AuthUser.db.findById(
                verificationSession,
                primaryUser.id,
              ),
              isNotNull,
            );

            expect(
              await AuthUser.db.findById(
                verificationSession,
                secondaryUserId,
              ),
              isNotNull,
            );

            // المتجران لم يتغيرا.
            final storedPrimary = await MeerUserProfile.db.findById(
              verificationSession,
              primaryProfile.id!,
            );

            final storedSecondary = await MeerUserProfile.db.findById(
              verificationSession,
              secondaryProfile.id!,
            );

            expect(storedPrimary, isNotNull);
            expect(storedPrimary!.storeName, 'Primary Store');
            expect(storedPrimary.isSeller, isTrue);

            expect(storedSecondary, isNotNull);
            expect(storedSecondary!.storeName, 'Secondary Store');
            expect(storedSecondary.isSeller, isTrue);

            // هوية الهاتف بقيت في الحساب الثانوي.
            final phoneAccount = await PhoneAuthAccount.db.findFirstRow(
              verificationSession,
              where: (t) => t.phone.equals(phone),
            );

            expect(phoneAccount, isNotNull);
            expect(phoneAccount!.authUserId, secondaryUserId);

            // لم يحدث إبطال للمصادقة.
            expect(revokedAuthUserIds, isEmpty);
          },
        );

        test(
          'when the caller is not authenticated then merge is rejected '
          'without verifying the token',
          () async {
            await expectLater(
              endpoint.confirmGoogleAccountMerge(
                sessionBuilder.build(),
                'google-merge-token',
                'merge-request-token',
              ),
              throwsMeerException('AUTHENTICATION_REQUIRED'),
            );

            expect(verifier.calls, 0);
            expect(revokedAuthUserIds, isEmpty);
          },
        );

        test(
          'when the Google ID token is invalid then merge is rejected '
          'without side effects',
          () async {
            verifier.error = GoogleIdTokenVerificationException();

            final (secondarySession, secondaryProfile) =
                await createPhoneVerifiedUser();

            final secondaryUserId = secondarySession.authenticated!.authUserId;

            await expectLater(
              endpoint.confirmGoogleAccountMerge(
                secondarySession,
                'invalid-google-token',
                'merge-request-token',
              ),
              throwsMeerException('INVALID_GOOGLE_TOKEN'),
            );

            final verificationSession = sessionBuilder.build();

            // الحساب الثانوي لا يزال موجودًا.
            expect(
              await AuthUser.db.findById(
                verificationSession,
                secondaryUserId,
              ),
              isNotNull,
            );

            // الملف الشخصي لم يُحذف.
            expect(
              await MeerUserProfile.db.findById(
                verificationSession,
                secondaryProfile.id!,
              ),
              isNotNull,
            );

            // هوية الهاتف لم تتغير.
            final phoneAccount = await PhoneAuthAccount.db.findFirstRow(
              verificationSession,
              where: (t) => t.authUserId.equals(secondaryUserId),
            );

            expect(phoneAccount, isNotNull);
            expect(phoneAccount!.authUserId, secondaryUserId);

            expect(revokedAuthUserIds, isEmpty);
          },
        );

        test(
          'when the primary account already has a phone identity '
          'then creating the merge request is rejected without side effects',
          () async {
            const primaryPhone = '966500000860';
            const secondaryPhone = '966500000861';
            const googleIdentifier = 'google-sub-primary-has-phone';

            verifier.resolver = (_) => googleDetails(
              userIdentifier: googleIdentifier,
            );

            final setupSession = sessionBuilder.build();
            final now = DateTime.now().toUtc();

            final primaryUser = await const AuthUsers().create(setupSession);

            await MeerUserProfile.db.insertRow(
              setupSession,
              MeerUserProfile(
                authUserId: primaryUser.id,
                fullName: 'Google Primary',
                phone: primaryPhone,
                role: 'customer',
                isSeller: false,
                createdAt: now,
              ),
            );

            await GoogleAccount.db.insertRow(
              setupSession,
              GoogleAccount(
                authUserId: primaryUser.id,
                email: 'primary@example.com',
                userIdentifier: googleIdentifier,
              ),
            );

            await PhoneAuthAccount.db.insertRow(
              setupSession,
              PhoneAuthAccount(
                authUserId: primaryUser.id,
                phone: primaryPhone,
                createdAt: now,
              ),
            );

            final (secondarySession, secondaryProfile) =
                await createPhoneVerifiedUser(phone: secondaryPhone);

            final secondaryUserId = secondarySession.authenticated!.authUserId;

            await expectLater(
              endpoint.requestGoogleAccountMerge(
                secondarySession,
                'google-primary-has-phone-token',
              ),
              throwsMeerException('ACCOUNT_ALREADY_HAS_PHONE'),
            );

            final verificationSession = sessionBuilder.build();

            expect(
              await AuthUser.db.findById(
                verificationSession,
                primaryUser.id,
              ),
              isNotNull,
            );

            expect(
              await AuthUser.db.findById(
                verificationSession,
                secondaryUserId,
              ),
              isNotNull,
            );

            final primaryPhoneAccount = await PhoneAuthAccount.db.findFirstRow(
              verificationSession,
              where: (t) => t.phone.equals(primaryPhone),
            );

            final secondaryPhoneAccount = await PhoneAuthAccount.db
                .findFirstRow(
                  verificationSession,
                  where: (t) => t.phone.equals(secondaryPhone),
                );

            expect(primaryPhoneAccount, isNotNull);
            expect(primaryPhoneAccount!.authUserId, primaryUser.id);

            expect(secondaryPhoneAccount, isNotNull);
            expect(secondaryPhoneAccount!.authUserId, secondaryUserId);

            expect(
              await MeerUserProfile.db.findById(
                verificationSession,
                secondaryProfile.id!,
              ),
              isNotNull,
            );

            expect(revokedAuthUserIds, isEmpty);
          },
        );

        test(
          'when the secondary account already has another Google identity '
          'then creating the merge request is rejected without side effects',
          () async {
            const phone = '966500000862';
            const primaryGoogleIdentifier =
                'google-sub-primary-secondary-google';
            const secondaryGoogleIdentifier = 'google-sub-secondary-existing';

            verifier.resolver = (_) => googleDetails(
              userIdentifier: primaryGoogleIdentifier,
            );

            final setupSession = sessionBuilder.build();
            final now = DateTime.now().toUtc();

            final primaryUser = await const AuthUsers().create(setupSession);

            await MeerUserProfile.db.insertRow(
              setupSession,
              MeerUserProfile(
                authUserId: primaryUser.id,
                fullName: 'Google Primary',
                phone: '',
                role: 'customer',
                isSeller: false,
                createdAt: now,
              ),
            );

            await GoogleAccount.db.insertRow(
              setupSession,
              GoogleAccount(
                authUserId: primaryUser.id,
                email: 'primary@example.com',
                userIdentifier: primaryGoogleIdentifier,
              ),
            );

            final (secondarySession, secondaryProfile) =
                await createPhoneVerifiedUser(phone: phone);

            final secondaryUserId = secondarySession.authenticated!.authUserId;

            // إضافة هوية Google مختلفة للحساب الثانوي.
            await GoogleAccount.db.insertRow(
              setupSession,
              GoogleAccount(
                authUserId: secondaryUserId,
                email: 'secondary@example.com',
                userIdentifier: secondaryGoogleIdentifier,
              ),
            );

            await expectLater(
              endpoint.requestGoogleAccountMerge(
                secondarySession,
                'google-secondary-existing-token',
              ),
              throwsMeerException('ACCOUNT_ALREADY_HAS_GOOGLE'),
            );

            final verificationSession = sessionBuilder.build();

            expect(
              await AuthUser.db.findById(
                verificationSession,
                primaryUser.id,
              ),
              isNotNull,
            );

            expect(
              await AuthUser.db.findById(
                verificationSession,
                secondaryUserId,
              ),
              isNotNull,
            );

            final primaryGoogle = await GoogleAccount.db.findFirstRow(
              verificationSession,
              where: (t) => t.userIdentifier.equals(primaryGoogleIdentifier),
            );

            final secondaryGoogle = await GoogleAccount.db.findFirstRow(
              verificationSession,
              where: (t) => t.userIdentifier.equals(secondaryGoogleIdentifier),
            );

            expect(primaryGoogle, isNotNull);
            expect(primaryGoogle!.authUserId, primaryUser.id);

            expect(secondaryGoogle, isNotNull);
            expect(secondaryGoogle!.authUserId, secondaryUserId);

            final phoneAccount = await PhoneAuthAccount.db.findFirstRow(
              verificationSession,
              where: (t) => t.phone.equals(phone),
            );

            expect(phoneAccount, isNotNull);
            expect(phoneAccount!.authUserId, secondaryUserId);

            expect(
              await MeerUserProfile.db.findById(
                verificationSession,
                secondaryProfile.id!,
              ),
              isNotNull,
            );

            expect(revokedAuthUserIds, isEmpty);
          },
        );

        test(
          'when the confirmation uses a different Google identity '
          'then the merge request is rejected without side effects',
          () async {
            const phone = '966500000854';
            const primaryGoogleIdentifier = 'google-sub-request-primary';
            const otherGoogleIdentifier = 'google-sub-request-other';

            verifier.resolver = (token) => googleDetails(
              userIdentifier: token == 'primary-token'
                  ? primaryGoogleIdentifier
                  : otherGoogleIdentifier,
            );

            final setupSession = sessionBuilder.build();
            final now = DateTime.now().toUtc();

            // الحساب الأساسي المرتبط بهوية Google الأولى.
            final primaryUser = await const AuthUsers().create(setupSession);

            await MeerUserProfile.db.insertRow(
              setupSession,
              MeerUserProfile(
                authUserId: primaryUser.id,
                fullName: 'Primary Google User',
                phone: '',
                role: 'customer',
                isSeller: false,
                createdAt: now,
              ),
            );

            await GoogleAccount.db.insertRow(
              setupSession,
              GoogleAccount(
                authUserId: primaryUser.id,
                email: 'primary@example.com',
                userIdentifier: primaryGoogleIdentifier,
              ),
            );

            // حساب آخر يملك هوية Google الثانية.
            final otherUser = await const AuthUsers().create(setupSession);

            await MeerUserProfile.db.insertRow(
              setupSession,
              MeerUserProfile(
                authUserId: otherUser.id,
                fullName: 'Other Google User',
                phone: '',
                role: 'customer',
                isSeller: false,
                createdAt: now,
              ),
            );

            await GoogleAccount.db.insertRow(
              setupSession,
              GoogleAccount(
                authUserId: otherUser.id,
                email: 'other@example.com',
                userIdentifier: otherGoogleIdentifier,
              ),
            );

            // الحساب الثانوي المرتبط بالهاتف.
            final (secondarySession, secondaryProfile) =
                await createPhoneVerifiedUser(phone: phone);

            final secondaryUserId = secondarySession.authenticated!.authUserId;

            // إنشاء الطلب باستخدام هوية Google الأولى.
            final mergeRequest = await endpoint.requestGoogleAccountMerge(
              secondarySession,
              'primary-token',
            );

            // محاولة تأكيد الطلب باستخدام هوية Google مختلفة.
            await expectLater(
              endpoint.confirmGoogleAccountMerge(
                secondarySession,
                'other-token',
                mergeRequest.requestToken,
              ),
              throwsMeerException('GOOGLE_ACCOUNT_MERGE_UNAVAILABLE'),
            );

            final verificationSession = sessionBuilder.build();

            // الحسابات الثلاثة ما زالت موجودة.
            expect(
              await AuthUser.db.findById(verificationSession, primaryUser.id),
              isNotNull,
            );

            expect(
              await AuthUser.db.findById(verificationSession, otherUser.id),
              isNotNull,
            );

            expect(
              await AuthUser.db.findById(verificationSession, secondaryUserId),
              isNotNull,
            );

            // هوية Google الأولى لم تتغير.
            final primaryGoogle = await GoogleAccount.db.findFirstRow(
              verificationSession,
              where: (t) => t.userIdentifier.equals(primaryGoogleIdentifier),
            );

            expect(primaryGoogle, isNotNull);
            expect(primaryGoogle!.authUserId, primaryUser.id);

            // هوية Google الثانية لم تتغير.
            final otherGoogle = await GoogleAccount.db.findFirstRow(
              verificationSession,
              where: (t) => t.userIdentifier.equals(otherGoogleIdentifier),
            );

            expect(otherGoogle, isNotNull);
            expect(otherGoogle!.authUserId, otherUser.id);

            // هوية الهاتف لا تزال في الحساب الثانوي.
            final phoneAccount = await PhoneAuthAccount.db.findFirstRow(
              verificationSession,
              where: (t) => t.phone.equals(phone),
            );

            expect(phoneAccount, isNotNull);
            expect(phoneAccount!.authUserId, secondaryUserId);

            expect(
              await MeerUserProfile.db.findById(
                verificationSession,
                secondaryProfile.id!,
              ),
              isNotNull,
            );

            // الطلب لم يُستهلك بسبب فشل التأكيد.
            expect(
              await GoogleAccountMergeRequest.db.count(
                verificationSession,
                where: (t) => t.userToRemoveId.equals(secondaryUserId),
              ),
              1,
            );

            expect(revokedAuthUserIds, isEmpty);
            expect(verifier.calls, 2);
          },
        );

        test(
          'when the merge request has expired then confirmation is rejected '
          'without side effects',
          () async {
            const phone = '966500000855';
            const googleIdentifier = 'google-sub-expired-request';

            verifier.resolver = (_) => googleDetails(
              userIdentifier: googleIdentifier,
            );

            final setupSession = sessionBuilder.build();
            final now = DateTime.now().toUtc();

            // الحساب الأساسي.
            final primaryUser = await const AuthUsers().create(setupSession);

            await MeerUserProfile.db.insertRow(
              setupSession,
              MeerUserProfile(
                authUserId: primaryUser.id,
                fullName: 'Google Primary',
                phone: '',
                role: 'customer',
                isSeller: false,
                createdAt: now,
              ),
            );

            await GoogleAccount.db.insertRow(
              setupSession,
              GoogleAccount(
                authUserId: primaryUser.id,
                email: 'primary@example.com',
                userIdentifier: googleIdentifier,
              ),
            );

            // الحساب الثانوي.
            final (secondarySession, secondaryProfile) =
                await createPhoneVerifiedUser(phone: phone);

            final secondaryUserId = secondarySession.authenticated!.authUserId;

            // إنشاء طلب صالح.
            final mergeRequest = await endpoint.requestGoogleAccountMerge(
              secondarySession,
              'google-expired-request-token',
            );

            // تعديل تاريخ انتهاء الطلب في قاعدة الاختبار لمحاكاة انتهاء المهلة.
            final requestRow = await GoogleAccountMergeRequest.db.findFirstRow(
              setupSession,
              where: (t) => t.userToRemoveId.equals(secondaryUserId),
            );

            expect(requestRow, isNotNull);

            await GoogleAccountMergeRequest.db.updateRow(
              setupSession,
              requestRow!.copyWith(
                expiresAt: DateTime.now().toUtc().subtract(
                  const Duration(seconds: 1),
                ),
              ),
            );

            // يجب رفض التأكيد بعد انتهاء الصلاحية.
            await expectLater(
              endpoint.confirmGoogleAccountMerge(
                secondarySession,
                'google-expired-request-token',
                mergeRequest.requestToken,
              ),
              throwsMeerException('GOOGLE_ACCOUNT_MERGE_UNAVAILABLE'),
            );

            final verificationSession = sessionBuilder.build();

            // الحسابان ما زالا موجودين.
            expect(
              await AuthUser.db.findById(
                verificationSession,
                primaryUser.id,
              ),
              isNotNull,
            );

            expect(
              await AuthUser.db.findById(
                verificationSession,
                secondaryUserId,
              ),
              isNotNull,
            );

            // الملف الثانوي لم يُحذف.
            expect(
              await MeerUserProfile.db.findById(
                verificationSession,
                secondaryProfile.id!,
              ),
              isNotNull,
            );

            // هوية الهاتف لم تنتقل.
            final phoneAccount = await PhoneAuthAccount.db.findFirstRow(
              verificationSession,
              where: (t) => t.phone.equals(phone),
            );

            expect(phoneAccount, isNotNull);
            expect(phoneAccount!.authUserId, secondaryUserId);

            // الطلب المنتهي لم يُستهلك أو يُحذف بسبب محاولة التأكيد.
            expect(
              await GoogleAccountMergeRequest.db.count(
                verificationSession,
                where: (t) => t.userToRemoveId.equals(secondaryUserId),
              ),
              1,
            );

            expect(revokedAuthUserIds, isEmpty);
            expect(verifier.calls, 2);
          },
        );
      });
    },
  );

  withServerpod(
    'Given concurrent Google account merge confirmations',
    (sessionBuilder, _) {
      late _FakeGoogleIdTokenVerifier verifier;
      late AppAuthEndpoint endpoint;
      late List<UuidValue> revokedAuthUserIds;
      late bool secondaryDeletedWhenRevoked;

      setUp(() {
        verifier = _FakeGoogleIdTokenVerifier();
        revokedAuthUserIds = [];
        secondaryDeletedWhenRevoked = false;

        verifier.resolver = (_) => googleDetails(
          userIdentifier: 'google-sub-concurrent-merge',
          email: 'primary@example.com',
        );

        endpoint = AppAuthEndpoint(
          smsService: _FakeSmsService(),
          rateLimitService: _FakeRateLimitService(),
          googleIdTokenVerifier: verifier.verify,
          authenticationRevoker: (session, authUserId) async {
            revokedAuthUserIds.add(authUserId);

            final removedUser = await AuthUser.db.findById(
              session,
              authUserId,
            );

            secondaryDeletedWhenRevoked = removedUser == null;
          },
        );
      });

      setUpAll(() {
        AuthServices.set(
          tokenManagerBuilders: [
            JwtConfigFromPasswords(),
          ],
          identityProviderBuilders: [
            PhoneOtpIdpConfig(),
            GoogleIdpConfig(
              clientSecret: GoogleClientSecret.fromJsonString(
                '{"web":{"client_id":"test-client-id",'
                '"client_secret":"test-client-secret",'
                '"redirect_uris":[]}}',
              ),
            ),
          ],
          accountMergeConfig: createMeerAccountMergeConfig(),
        );
      });

      test(
        'when two sessions confirm the same merge request concurrently '
        'then only one merge succeeds and authentication is revoked once',
        () async {
          const phone = '966500000856';
          const googleIdentifier = 'google-sub-concurrent-merge';

          final setupSession = sessionBuilder.build();
          final now = DateTime.now().toUtc();

          // الحساب الأساسي: Google-only.
          final primaryUser = await const AuthUsers().create(setupSession);

          await MeerUserProfile.db.insertRow(
            setupSession,
            MeerUserProfile(
              authUserId: primaryUser.id,
              fullName: 'Google Primary',
              phone: '',
              role: 'customer',
              isSeller: false,
              createdAt: now,
            ),
          );

          await GoogleAccount.db.insertRow(
            setupSession,
            GoogleAccount(
              authUserId: primaryUser.id,
              email: 'primary@example.com',
              userIdentifier: googleIdentifier,
            ),
          );

          // الحساب الثانوي: Phone-only.
          final secondaryUser = await const AuthUsers().create(setupSession);

          final secondaryProfile = await MeerUserProfile.db.insertRow(
            setupSession,
            MeerUserProfile(
              authUserId: secondaryUser.id,
              fullName: 'Phone User',
              phone: phone,
              role: 'customer',
              isSeller: false,
              createdAt: now,
            ),
          );

          await PhoneAuthAccount.db.insertRow(
            setupSession,
            PhoneAuthAccount(
              authUserId: secondaryUser.id,
              phone: phone,
              createdAt: now,
            ),
          );

          final secondarySession = sessionBuilder
              .copyWith(
                authentication: AuthenticationOverride.authenticationInfo(
                  secondaryUser.id.toString(),
                  {},
                ),
              )
              .build();

          // إنشاء طلب موافقة واحد.
          final mergeRequest = await endpoint.requestGoogleAccountMerge(
            secondarySession,
            'google-concurrent-merge-token',
          );

          // إنشاء جلسة ثانية للحساب نفسه.
          final secondSession = sessionBuilder
              .copyWith(
                authentication: AuthenticationOverride.authenticationInfo(
                  secondaryUser.id.toString(),
                  {},
                ),
              )
              .build();

          // انتظار وصول محاولتي التأكيد إلى التحقق من Google.
          final startGate = Completer<void>();
          verifier.onVerify = () => startGate.future;

          Future<Object?> confirmMerge(Session session) async {
            try {
              await endpoint.confirmGoogleAccountMerge(
                session,
                'google-concurrent-merge-token',
                mergeRequest.requestToken,
              );

              return null;
            } catch (error) {
              return error;
            }
          }

          final attempts = [
            confirmMerge(secondarySession),
            confirmMerge(secondSession),
          ];

          // إنشاء الطلب + محاولتا التأكيد.
          expect(verifier.calls, 3);

          // السماح للمحاولتين بالاستمرار.
          startGate.complete();

          final results = await Future.wait(attempts);

          final successes = results.where((result) => result == null).toList();

          final failures = results.where((result) => result != null).toList();

          // يجب أن تنجح عملية دمج واحدة فقط.
          expect(successes, hasLength(1));
          expect(failures, hasLength(1));

          expect(
            failures.single.toString(),
            contains('GOOGLE_ACCOUNT_MERGE_UNAVAILABLE'),
          );

          final verificationSession = sessionBuilder.build();

          // الحساب الأساسي لا يزال موجودًا.
          expect(
            await AuthUser.db.findById(
              verificationSession,
              primaryUser.id,
            ),
            isNotNull,
          );

          // الحساب الثانوي حُذف.
          expect(
            await AuthUser.db.findById(
              verificationSession,
              secondaryUser.id,
            ),
            isNull,
          );

          expect(
            await MeerUserProfile.db.findById(
              verificationSession,
              secondaryProfile.id!,
            ),
            isNull,
          );

          // هوية Google مرتبطة بالحساب الأساسي.
          final googleAccount = await GoogleAccount.db.findFirstRow(
            verificationSession,
            where: (t) => t.userIdentifier.equals(googleIdentifier),
          );

          expect(googleAccount, isNotNull);
          expect(googleAccount!.authUserId, primaryUser.id);

          // هوية الهاتف انتقلت للحساب الأساسي.
          final phoneAccount = await PhoneAuthAccount.db.findFirstRow(
            verificationSession,
            where: (t) => t.phone.equals(phone),
          );

          expect(phoneAccount, isNotNull);
          expect(phoneAccount!.authUserId, primaryUser.id);

          // طلب الموافقة استُهلك.
          expect(
            await GoogleAccountMergeRequest.db.count(
              verificationSession,
              where: (t) => t.userToRemoveId.equals(secondaryUser.id),
            ),
            0,
          );

          // إبطال المصادقة حدث مرة واحدة فقط وبعد حذف الحساب.
          expect(revokedAuthUserIds, [secondaryUser.id]);
          expect(secondaryDeletedWhenRevoked, isTrue);

          // إنشاء الطلب + محاولتا التأكيد.
          expect(verifier.calls, 3);
        },
      );
    },
    rollbackDatabase: RollbackDatabase.disabled,
  );

  withServerpod(
    'Given concurrent Google account linking attempts',
    (sessionBuilder, _) {
      late _FakeGoogleIdTokenVerifier verifier;
      late AppAuthEndpoint endpoint;

      setUp(() {
        verifier = _FakeGoogleIdTokenVerifier();
        verifier.resolver = (token) => googleDetails(
          userIdentifier: 'google-sub-race',
        );
        endpoint = AppAuthEndpoint(
          smsService: _FakeSmsService(),
          rateLimitService: _FakeRateLimitService(),
          googleIdTokenVerifier: verifier.verify,
        );
      });

      test(
        'when two accounts link the same Google identity concurrently then '
        'only one succeeds',
        () async {
          Future<(Session, UuidValue)> createUser({
            String phone = '966500000901',
          }) async {
            final setupSession = sessionBuilder.build();
            final authUser = await const AuthUsers().create(setupSession);

            await MeerUserProfile.db.insertRow(
              setupSession,
              MeerUserProfile(
                authUserId: authUser.id,
                fullName: 'Race User',
                phone: phone,
                role: 'customer',
                isSeller: false,
                createdAt: DateTime.now().toUtc(),
              ),
            );

            await PhoneAuthAccount.db.insertRow(
              setupSession,
              PhoneAuthAccount(
                authUserId: authUser.id,
                phone: phone,
                createdAt: DateTime.now().toUtc(),
              ),
            );

            final session = sessionBuilder
                .copyWith(
                  authentication: AuthenticationOverride.authenticationInfo(
                    authUser.id.toString(),
                    {},
                  ),
                )
                .build();

            return (session, authUser.id);
          }

          final (sessionA, authUserIdA) = await createUser();
          final (sessionB, authUserIdB) = await createUser(
            phone: '966500000903',
          );

          // حاجز لإطلاق الطلبين معًا بعد التحقق من الرمز.
          final startGate = Completer<void>();
          verifier.onVerify = () => startGate.future;

          Future<Object> linkGoogle(Session session) async {
            try {
              return await endpoint.linkGoogleAccount(
                session,
                'google-id-token-race',
              );
            } catch (error) {
              return error;
            }
          }

          final requests = [linkGoogle(sessionA), linkGoogle(sessionB)];

          startGate.complete();

          final results = await Future.wait(requests);

          final successes = results.whereType<LinkedAuthMethods>().toList();
          final failures = results
              .where((result) => result is! LinkedAuthMethods)
              .toList();

          expect(successes, hasLength(1));
          expect(failures, hasLength(1));
          expect(
            failures.single.toString(),
            contains('GOOGLE_ACCOUNT_ALREADY_IN_USE'),
          );

          // هوية Google مرتبطة بواحد من المستخدمين فقط.
          final account = await GoogleAccount.db.findFirstRow(
            sessionBuilder.build(),
            where: (t) => t.userIdentifier.equals('google-sub-race'),
          );

          expect(account, isNotNull);
          expect(account!.authUserId, anyOf(authUserIdA, authUserIdB));
        },
      );

      test(
        'when one account links two different Google identities '
        'concurrently then only one succeeds',
        () async {
          final setupSession = sessionBuilder.build();
          final authUser = await const AuthUsers().create(setupSession);

          await MeerUserProfile.db.insertRow(
            setupSession,
            MeerUserProfile(
              authUserId: authUser.id,
              fullName: 'Single Account Race',
              phone: '966500000902',
              role: 'customer',
              isSeller: false,
              createdAt: DateTime.now().toUtc(),
            ),
          );

          await PhoneAuthAccount.db.insertRow(
            setupSession,
            PhoneAuthAccount(
              authUserId: authUser.id,
              phone: '966500000902',
              createdAt: DateTime.now().toUtc(),
            ),
          );

          // طلبان متزامنان للحساب نفسه عبر جلستين منفصلتين،
          // كما لو وصلا من جهازين أو محاولتين متتاليتين.
          Session authenticatedSession() => sessionBuilder
              .copyWith(
                authentication: AuthenticationOverride.authenticationInfo(
                  authUser.id.toString(),
                  {},
                ),
              )
              .build();

          final sessionA = authenticatedSession();
          final sessionB = authenticatedSession();

          // كل رمز ينتج هوية Google مختلفة لنفس الحساب.
          verifier.resolver = (token) => googleDetails(
            userIdentifier: token == 'token-a'
                ? 'google-sub-a'
                : 'google-sub-b',
            email: 'same-account@example.com',
          );

          // حاجز لإطلاق الطلبين معًا بعد التحقق من الرمز.
          final startGate = Completer<void>();
          verifier.onVerify = () => startGate.future;

          Future<Object> linkGoogle(Session session, String token) async {
            try {
              return await endpoint.linkGoogleAccount(session, token);
            } catch (error) {
              return error;
            }
          }

          final requests = [
            linkGoogle(sessionA, 'token-a'),
            linkGoogle(sessionB, 'token-b'),
          ];

          startGate.complete();

          final results = await Future.wait(requests);

          final successes = results.whereType<LinkedAuthMethods>().toList();
          final failures = results
              .where((result) => result is! LinkedAuthMethods)
              .toList();

          expect(successes, hasLength(1));
          expect(failures, hasLength(1));
          expect(
            failures.single.toString(),
            contains('ACCOUNT_ALREADY_HAS_GOOGLE'),
          );

          // صف GoogleAccount واحد فقط مرتبط بالحساب، والجلسة لم تتغير.
          final accounts = await GoogleAccount.db.find(
            setupSession,
            where: (t) => t.authUserId.equals(authUser.id),
          );

          expect(accounts, hasLength(1));
          expect(
            accounts.single.userIdentifier,
            anyOf('google-sub-a', 'google-sub-b'),
          );
          expect(sessionA.authenticated!.authUserId, authUser.id);
          expect(sessionB.authenticated!.authUserId, authUser.id);
        },
      );
    },
    rollbackDatabase: RollbackDatabase.disabled,
  );

  group('Given Google identity unique violation classification', () {
    test(
      'when the violated constraint is the Google userIdentifier index '
      'then it is classified as an identity conflict',
      () {
        final error = DatabaseUniqueViolationException(
          'duplicate key value violates unique constraint',
          constraintName: 'serverpod_auth_google_account_user_identifier',
        );

        expect(isGoogleIdentityUniqueViolation(error), isTrue);
      },
    );

    test(
      'when the violated constraint is unrelated then it is not classified '
      'as an identity conflict',
      () {
        final error = DatabaseUniqueViolationException(
          'duplicate key value violates unique constraint',
          constraintName: 'serverpod_auth_idp_google_account_pkey',
          tableName: 'serverpod_auth_idp_google_account',
        );

        expect(isGoogleIdentityUniqueViolation(error), isFalse);
      },
    );

    test(
      'when the constraint name is missing then it is not classified as an '
      'identity conflict',
      () {
        final error = DatabaseUniqueViolationException(
          'duplicate key value violates unique constraint',
          tableName: 'serverpod_auth_idp_google_account',
        );

        expect(isGoogleIdentityUniqueViolation(error), isFalse);
      },
    );
  });

  group('Given auth errors sent to the client', () {
    final errors = {
      'OTP_RATE_LIMITED': AuthErrors.rateLimited(),
      'INVALID_PHONE_OTP': AuthErrors.invalidOtp(),
      'INVALID_PHONE_FORMAT': AuthErrors.invalidPhoneFormat(),
      'PHONE_ALREADY_IN_USE': AuthErrors.phoneAlreadyInUse(),
      'ACCOUNT_ALREADY_HAS_PHONE': AuthErrors.accountAlreadyHasPhone(),
    };

    for (final MapEntry(key: code, value: error) in errors.entries) {
      test(
        'when $code is serialized for the protocol then it keeps its type, '
        'code and message',
        () {
          final protocol = Protocol();

          expect(error, isA<SerializableException>());
          expect(error.code, code);

          // نفس الترميز الذي يستخدمه Serverpod في رد الخطأ (HTTP 400).
          final body = protocol.encodeWithTypeForProtocol(error);
          final json = jsonDecode(body) as Map<String, dynamic>;

          expect(json['className'], 'MeerException');
          expect(
            (json['data'] as Map<String, dynamic>).keys,
            unorderedEquals(['__className__', 'code', 'message']),
          );

          final decoded = protocol.decodeWithType(body);

          expect(
            decoded,
            isA<MeerException>()
                .having((e) => e.code, 'code', code)
                .having((e) => e.message, 'message', error.message),
          );
        },
      );
    }
  });

  withServerpod(
    'Given concurrent phone linking requests',
    (sessionBuilder, _) {
      late AppAuthEndpoint endpoint;

      setUp(() {
        endpoint = AppAuthEndpoint(
          smsService: _FakeSmsService(),
          rateLimitService: _FakeRateLimitService(),
        );
      });

      test(
        'when two users link the same phone concurrently then only one succeeds',
        () async {
          const phone = '0501234567';

          final setupSession = sessionBuilder.build();

          // إنشاء المستخدم الأول.
          final userA = await const AuthUsers().create(
            setupSession,
          );

          // إنشاء المستخدم الثاني.
          final userB = await const AuthUsers().create(
            setupSession,
          );

          // إنشاء ملف مِيْر للمستخدم الأول.
          await MeerUserProfile.db.insertRow(
            setupSession,
            MeerUserProfile(
              authUserId: userA.id,
              fullName: 'User A',
              phone: '',
              role: 'customer',
              isSeller: false,
              storeName: null,
              storeAddress: null,
              storeCity: null,
              offersDelivery: false,
              deliveryFee: 0,
              createdAt: DateTime.now().toUtc(),
            ),
          );

          // إنشاء ملف مِيْر للمستخدم الثاني.
          await MeerUserProfile.db.insertRow(
            setupSession,
            MeerUserProfile(
              authUserId: userB.id,
              fullName: 'User B',
              phone: '',
              role: 'customer',
              isSeller: false,
              storeName: null,
              storeAddress: null,
              storeCity: null,
              offersDelivery: false,
              deliveryFee: 0,
              createdAt: DateTime.now().toUtc(),
            ),
          );

          // إنشاء جلسة المستخدم الأول.
          final sessionA = sessionBuilder
              .copyWith(
                authentication: AuthenticationOverride.authenticationInfo(
                  userA.id.toString(),
                  {},
                ),
              )
              .build();

          // إنشاء جلسة المستخدم الثاني.
          final sessionB = sessionBuilder
              .copyWith(
                authentication: AuthenticationOverride.authenticationInfo(
                  userB.id.toString(),
                  {},
                ),
              )
              .build();

          // حاجز لإطلاق الطلبين معًا.
          final startGate = Completer<void>();

          Future<Object> linkPhone(Session session) async {
            await startGate.future;

            try {
              return await endpoint.linkVerifiedPhone(
                session,
                phone,
                '123456',
              );
            } catch (error) {
              return error;
            }
          }

          final requests = [
            linkPhone(sessionA),
            linkPhone(sessionB),
          ];

          startGate.complete();

          final results = await Future.wait(requests);

          // يجب أن ينجح طلب واحد فقط.
          final successes = results.whereType<MeerUserProfile>().toList();

          final failures = results
              .where((result) => result is! MeerUserProfile)
              .toList();

          expect(successes.length, 1);
          expect(failures.length, 1);

          expect(
            failures.single.toString(),
            contains('PHONE_ALREADY_IN_USE'),
          );

          // التحقق من ملكية الرقم في قاعدة البيانات.
          final verificationSession = sessionBuilder.build();

          final account = await PhoneAuthAccount.db.findFirstRow(
            verificationSession,
            where: (t) => t.phone.equals('966501234567'),
          );

          expect(account, isNotNull);

          expect(
            account!.authUserId,
            anyOf(userA.id, userB.id),
          );

          // التأكد من أن ملف مستخدم واحد فقط يحمل الرقم.
          final profileA = await MeerUserProfile.db.findFirstRow(
            verificationSession,
            where: (t) => t.authUserId.equals(userA.id),
          );

          final profileB = await MeerUserProfile.db.findFirstRow(
            verificationSession,
            where: (t) => t.authUserId.equals(userB.id),
          );

          final linkedProfiles =
              [
                profileA,
                profileB,
              ].where(
                (profile) => profile?.phone == '966501234567',
              );

          expect(linkedProfiles.length, 1);
        },
      );
    },
    rollbackDatabase: RollbackDatabase.disabled,
  );

  withServerpod(
    'Given verifyPhoneLinkOtp',
    (sessionBuilder, _) {
      late _FakeSmsService smsService;
      late _FakeRateLimitService rateLimitService;
      late AppAuthEndpoint endpoint;

      setUp(() {
        smsService = _FakeSmsService();
        rateLimitService = _FakeRateLimitService();

        endpoint = AppAuthEndpoint(
          smsService: smsService,
          rateLimitService: rateLimitService,
        );
      });

      setUpAll(() {
        AuthServices.set(
          tokenManagerBuilders: [
            JwtConfigFromPasswords(),
          ],
          identityProviderBuilders: [
            PhoneOtpIdpConfig(),
            GoogleIdpConfig(
              clientSecret: GoogleClientSecret.fromJsonString(
                '{"web":{"client_id":"test-client-id",'
                '"client_secret":"test-client-secret",'
                '"redirect_uris":[]}}',
              ),
            ),
          ],
          accountMergeConfig: createMeerAccountMergeConfig(),
        );
      });

      /// ينشئ حساب Google مصادقًا عليه مع ملف مِيْر اختياري ورقم مختلف.
      Future<(Session, UuidValue, MeerUserProfile)> createGoogleUser({
        String phone = '',
        bool isSeller = false,
        String? storeName,
        String fullName = 'Google User',
        bool withGoogleAccount = true,
      }) async {
        final setup = sessionBuilder.build();
        final authUser = await const AuthUsers().create(setup);
        final now = DateTime.now().toUtc();

        final profile = await MeerUserProfile.db.insertRow(
          setup,
          MeerUserProfile(
            authUserId: authUser.id,
            fullName: fullName,
            phone: phone,
            role: isSeller ? 'seller' : 'customer',
            isSeller: isSeller,
            storeName: storeName,
            createdAt: now,
          ),
        );

        if (withGoogleAccount) {
          await GoogleAccount.db.insertRow(
            setup,
            GoogleAccount(
              authUserId: authUser.id,
              email: 'google-${authUser.id}@example.com',
              userIdentifier: 'google-sub-${authUser.id}',
            ),
          );
        }

        final session = sessionBuilder
            .copyWith(
              authentication: AuthenticationOverride.authenticationInfo(
                authUser.id.toString(),
                {},
              ),
            )
            .build();

        return (session, authUser.id, profile);
      }

      /// ينشئ حسابًا هاتفيًا (بدون جلسة مصادقة) مع ملف وهويات اختيارية.
      Future<(UuidValue, MeerUserProfile)> createPhoneUser({
        required String phone,
        String? profilePhone,
        bool isSeller = false,
        String? storeName,
        String fullName = 'Phone User',
        bool withPhoneAccount = true,
        bool withGoogleAccount = false,
        bool blocked = false,
      }) async {
        final setup = sessionBuilder.build();
        final authUser = await const AuthUsers().create(setup);
        final now = DateTime.now().toUtc();

        if (blocked) {
          await const AuthUsers().update(
            setup,
            authUserId: authUser.id,
            blocked: true,
          );
        }

        final profile = await MeerUserProfile.db.insertRow(
          setup,
          MeerUserProfile(
            authUserId: authUser.id,
            fullName: fullName,
            phone: profilePhone ?? phone,
            role: isSeller ? 'seller' : 'customer',
            isSeller: isSeller,
            storeName: storeName,
            createdAt: now,
          ),
        );

        if (withPhoneAccount) {
          await PhoneAuthAccount.db.insertRow(
            setup,
            PhoneAuthAccount(
              authUserId: authUser.id,
              phone: phone,
              createdAt: now,
            ),
          );
        }

        if (withGoogleAccount) {
          await GoogleAccount.db.insertRow(
            setup,
            GoogleAccount(
              authUserId: authUser.id,
              email: 'secondary-${authUser.id}@example.com',
              userIdentifier: 'google-sub-secondary-${authUser.id}',
            ),
          );
        }

        return (authUser.id, profile);
      }

      Future<MeerUserProfile?> findProfile(UuidValue authUserId) {
        return MeerUserProfile.db.findFirstRow(
          sessionBuilder.build(),
          where: (t) => t.authUserId.equals(authUserId),
        );
      }

      Future<PhoneAuthAccount?> findPhoneAccount(String phone) {
        return PhoneAuthAccount.db.findFirstRow(
          sessionBuilder.build(),
          where: (t) => t.phone.equals(phone),
        );
      }

      test(
        'when the caller is not authenticated then linking is rejected',
        () async {
          await expectLater(
            endpoint.verifyPhoneLinkOtp(
              sessionBuilder.build(),
              '966501234601',
              '123456',
            ),
            throwsMeerException('AUTHENTICATION_REQUIRED'),
          );

          expect(smsService.verifyCalls, 0);
        },
      );

      test(
        'when the phone format is invalid then linking is rejected',
        () async {
          final (session, _, _) = await createGoogleUser();

          await expectLater(
            endpoint.verifyPhoneLinkOtp(session, 'invalid-phone', '123456'),
            throwsMeerException('INVALID_PHONE_FORMAT'),
          );

          expect(rateLimitService.calls, 0);
          expect(smsService.verifyCalls, 0);
        },
      );

      test(
        'when the rate limit rejects the attempt then OTP is not verified',
        () async {
          rateLimitService.allowed = false;

          final (session, _, _) = await createGoogleUser();

          await expectLater(
            endpoint.verifyPhoneLinkOtp(
              session,
              '966501234602',
              '123456',
            ),
            throwsMeerException('OTP_RATE_LIMITED'),
          );

          expect(rateLimitService.lastPurpose, 'verify');
          expect(smsService.verifyCalls, 0);
        },
      );

      test(
        'when the OTP is invalid then no data changes',
        () async {
          smsService.verifyResult = false;

          final (session, authUserId, profile) = await createGoogleUser();
          final authUserCount = await AuthUser.db.count(
            sessionBuilder.build(),
          );

          await expectLater(
            endpoint.verifyPhoneLinkOtp(
              session,
              '966501234603',
              '000000',
            ),
            throwsMeerException('INVALID_PHONE_OTP'),
          );

          expect(smsService.verifyCalls, 1);
          expect(smsService.lastPhone, '966501234603');
          expect(
            await findPhoneAccount('966501234603'),
            isNull,
          );

          final storedProfile = await findProfile(authUserId);
          expect(storedProfile!.phone, '');
          expect(storedProfile.id, profile.id);
          expect(
            await AuthUser.db.count(sessionBuilder.build()),
            authUserCount,
          );
        },
      );

      test(
        'when the phone is available then it is linked directly',
        () async {
          final (session, authUserId, profile) = await createGoogleUser();
          final authUserCount = await AuthUser.db.count(
            sessionBuilder.build(),
          );

          final result = await endpoint.verifyPhoneLinkOtp(
            session,
            '966501234604',
            '123456',
          );

          expect(result.status, PhoneLinkStatus.linked);
          expect(result.mergeRequest, isNull);
          expect(smsService.verifyCalls, 1);

          final account = await findPhoneAccount('966501234604');
          expect(account, isNotNull);
          expect(account!.authUserId, authUserId);

          final storedProfile = await findProfile(authUserId);
          expect(storedProfile!.phone, '966501234604');

          // لا حساب جديد ولا تغيير في الجلسة الحالية.
          expect(
            await AuthUser.db.count(sessionBuilder.build()),
            authUserCount,
          );
          expect(session.authenticated!.authUserId, authUserId);
        },
      );

      test(
        'when the phone identity already belongs to the current account '
        'then alreadyLinkedToCurrentAccount is returned',
        () async {
          const phone = '966501234605';

          final (session, authUserId, _) = await createGoogleUser(
            phone: phone,
          );

          await PhoneAuthAccount.db.insertRow(
            sessionBuilder.build(),
            PhoneAuthAccount(
              authUserId: authUserId,
              phone: phone,
              createdAt: DateTime.now().toUtc(),
            ),
          );

          final result = await endpoint.verifyPhoneLinkOtp(
            session,
            phone,
            '123456',
          );

          expect(
            result.status,
            PhoneLinkStatus.alreadyLinkedToCurrentAccount,
          );

          final accounts = await PhoneAuthAccount.db.find(
            sessionBuilder.build(),
            where: (t) => t.phone.equals(phone),
          );
          expect(accounts.length, 1);
          expect(accounts.single.authUserId, authUserId);
        },
      );

      test(
        'when the phone account exists but the profile phone is empty '
        'then the profile is repaired',
        () async {
          const phone = '966501234606';

          final (session, authUserId, _) = await createGoogleUser();

          await PhoneAuthAccount.db.insertRow(
            sessionBuilder.build(),
            PhoneAuthAccount(
              authUserId: authUserId,
              phone: phone,
              createdAt: DateTime.now().toUtc(),
            ),
          );

          final result = await endpoint.verifyPhoneLinkOtp(
            session,
            phone,
            '123456',
          );

          expect(
            result.status,
            PhoneLinkStatus.alreadyLinkedToCurrentAccount,
          );
          expect((await findProfile(authUserId))!.phone, phone);
        },
      );

      test(
        'when the profile claims the phone but the identity is missing '
        'then the phone account is repaired',
        () async {
          const phone = '966501234607';

          final (session, authUserId, _) = await createGoogleUser(
            phone: phone,
          );

          final accountBefore = await findPhoneAccount(phone);
          expect(accountBefore, isNull);

          final result = await endpoint.verifyPhoneLinkOtp(
            session,
            phone,
            '123456',
          );

          expect(
            result.status,
            PhoneLinkStatus.alreadyLinkedToCurrentAccount,
          );

          final account = await findPhoneAccount(phone);
          expect(account, isNotNull);
          expect(account!.authUserId, authUserId);
        },
      );

      test(
        'when the phone belongs to a phone-only account then a merge '
        'request is created without moving the identity',
        () async {
          const phone = '966501234608';

          final (session, authUserId, _) = await createGoogleUser();
          final (secondaryId, secondaryProfile) = await createPhoneUser(
            phone: phone,
            fullName: 'Phone Secondary',
            isSeller: true,
            storeName: 'Secondary Store',
          );

          final authUserCount = await AuthUser.db.count(
            sessionBuilder.build(),
          );

          final result = await endpoint.verifyPhoneLinkOtp(
            session,
            phone,
            '123456',
          );

          expect(
            result.status,
            PhoneLinkStatus.phoneAccountMergeRequired,
          );

          final info = result.mergeRequest;
          expect(info, isNotNull);
          expect(info!.requestToken, isNotEmpty);
          expect(info.secondaryDisplayName, 'Secondary Store');
          expect(info.secondaryIsSeller, isTrue);
          expect(info.expiresAt.isAfter(DateTime.now().toUtc()), isTrue);

          // الرمز الخام لا يُخزن؛ يُخزن الهاش فقط.
          final requests = await PhoneAccountMergeRequest.db.find(
            sessionBuilder.build(),
          );

          expect(requests.length, 1);

          final request = requests.single;
          expect(request.requestTokenHash, isNot(info.requestToken));
          expect(request.requestTokenHash.length, 64);
          expect(request.userToKeepId, authUserId);
          expect(request.userToRemoveId, secondaryId);
          expect(request.phone, phone);
          expect(request.expiresAt.isAfter(DateTime.now().toUtc()), isTrue);

          // الهوية لم تنتقل بعد: لا يوجد confirm في هذه المرحلة.
          final account = await findPhoneAccount(phone);
          expect(account!.authUserId, secondaryId);

          // لا حساب جديد ولا تغيير في الجلسة الحالية.
          expect(
            await AuthUser.db.count(sessionBuilder.build()),
            authUserCount,
          );
          expect(session.authenticated!.authUserId, authUserId);
          expect((await findProfile(secondaryId))!.id, secondaryProfile.id);
        },
      );

      test(
        'when the phone owner also has a Google account '
        'then googleAccountConflict is returned',
        () async {
          const phone = '966501234609';

          final (session, _, _) = await createGoogleUser();
          await createPhoneUser(
            phone: phone,
            withGoogleAccount: true,
          );

          final result = await endpoint.verifyPhoneLinkOtp(
            session,
            phone,
            '123456',
          );

          expect(result.status, PhoneLinkStatus.googleAccountConflict);
          expect(result.mergeRequest, isNull);
          expect(
            await PhoneAccountMergeRequest.db.count(
              sessionBuilder.build(),
            ),
            0,
          );
        },
      );

      test(
        'when a legacy profile claims the phone without a phone identity '
        'then otherConflict is returned',
        () async {
          const phone = '966501234610';

          final (session, _, _) = await createGoogleUser();

          // ملف قديم يطالب بالرقم دون PhoneAuthAccount، لحساب آخر.
          await createPhoneUser(
            phone: phone,
            withPhoneAccount: false,
          );

          final result = await endpoint.verifyPhoneLinkOtp(
            session,
            phone,
            '123456',
          );

          expect(result.status, PhoneLinkStatus.otherConflict);
          expect(await findPhoneAccount(phone), isNull);
        },
      );

      test(
        'when the current profile has a different phone '
        'then otherConflict is returned',
        () async {
          final (session, _, _) = await createGoogleUser(
            phone: '966501234611',
          );

          final result = await endpoint.verifyPhoneLinkOtp(
            session,
            '966501234612',
            '123456',
          );

          expect(result.status, PhoneLinkStatus.otherConflict);
          expect(await findPhoneAccount('966501234612'), isNull);
        },
      );

      test(
        'when the phone owner account is blocked then otherConflict '
        'is returned',
        () async {
          const phone = '966501234613';

          final (session, _, _) = await createGoogleUser();
          await createPhoneUser(phone: phone, blocked: true);

          final result = await endpoint.verifyPhoneLinkOtp(
            session,
            phone,
            '123456',
          );

          expect(result.status, PhoneLinkStatus.otherConflict);
          expect(
            await PhoneAccountMergeRequest.db.count(
              sessionBuilder.build(),
            ),
            0,
          );
        },
      );

      test(
        'when both accounts are sellers then otherConflict is returned',
        () async {
          const phone = '966501234614';

          final (session, _, _) = await createGoogleUser(
            isSeller: true,
            storeName: 'Primary Store',
          );

          await createPhoneUser(
            phone: phone,
            isSeller: true,
            storeName: 'Secondary Store',
          );

          final result = await endpoint.verifyPhoneLinkOtp(
            session,
            phone,
            '123456',
          );

          expect(result.status, PhoneLinkStatus.otherConflict);
          expect(
            await PhoneAccountMergeRequest.db.count(
              sessionBuilder.build(),
            ),
            0,
          );
        },
      );

      test(
        'when the current account has no Google identity '
        'then the request is rejected',
        () async {
          final (session, _, _) = await createGoogleUser(
            withGoogleAccount: false,
          );

          await expectLater(
            endpoint.verifyPhoneLinkOtp(
              session,
              '966501234615',
              '123456',
            ),
            throwsMeerException('GOOGLE_ACCOUNT_REQUIRED'),
          );

          expect(await findPhoneAccount('966501234615'), isNull);
        },
      );

      test(
        'when a new merge request is created it supersedes the previous '
        'request for the same phone account',
        () async {
          const phone = '966501234616';

          final (session, _, _) = await createGoogleUser();
          final (secondaryId, _) = await createPhoneUser(phone: phone);

          final first = await endpoint.verifyPhoneLinkOtp(
            session,
            phone,
            '123456',
          );

          final second = await endpoint.verifyPhoneLinkOtp(
            session,
            phone,
            '123456',
          );

          expect(
            first.status,
            PhoneLinkStatus.phoneAccountMergeRequired,
          );
          expect(
            second.status,
            PhoneLinkStatus.phoneAccountMergeRequired,
          );
          expect(
            second.mergeRequest!.requestToken,
            isNot(first.mergeRequest!.requestToken),
          );

          final requests = await PhoneAccountMergeRequest.db.find(
            sessionBuilder.build(),
            where: (t) => t.userToRemoveId.equals(secondaryId),
          );

          expect(requests.length, 1);
          expect(
            requests.single.requestTokenHash,
            isNot(first.mergeRequest!.requestToken),
          );
        },
      );

      group('confirmPhoneAccountMerge', () {
        const otpCode = '123456';

        /// ينشئ طلب دمج فعليًا عبر verifyPhoneLinkOtp ويعيد مدخلاته.
        Future<
          ({
            Session session,
            UuidValue keepId,
            UuidValue removeId,
            String phone,
            String token,
          })
        >
        createPendingMerge({
          required String phone,
          bool primarySeller = false,
          bool secondarySeller = false,
        }) async {
          final (session, keepId, _) = await createGoogleUser(
            isSeller: primarySeller,
            storeName: primarySeller ? 'Primary Store' : null,
          );

          final (removeId, _) = await createPhoneUser(
            phone: phone,
            isSeller: secondarySeller,
            storeName: secondarySeller ? 'Secondary Store' : null,
          );

          final result = await endpoint.verifyPhoneLinkOtp(
            session,
            phone,
            otpCode,
          );

          expect(
            result.status,
            PhoneLinkStatus.phoneAccountMergeRequired,
          );

          return (
            session: session,
            keepId: keepId,
            removeId: removeId,
            phone: phone,
            token: result.mergeRequest!.requestToken,
          );
        }

        Future<PhoneAccountMergeRequest?> findRequest(UuidValue removeId) {
          return PhoneAccountMergeRequest.db.findFirstRow(
            sessionBuilder.build(),
            where: (t) => t.userToRemoveId.equals(removeId),
          );
        }

        test(
          'when confirmed then the phone identity and phone move to the '
          'Google account and the secondary account is deleted',
          () async {
            final merge = await createPendingMerge(
              phone: '966501234620',
            );

            await endpoint.confirmPhoneAccountMerge(
              merge.session,
              merge.token,
            );

            // الحساب الأساسي يبقى وحساب Google لم يتغير.
            expect(
              await AuthUser.db.findById(
                sessionBuilder.build(),
                merge.keepId,
              ),
              isNotNull,
            );

            final googleAccount = await GoogleAccount.db.findFirstRow(
              sessionBuilder.build(),
              where: (t) =>
                  t.authUserId.equals(merge.keepId) &
                  t.userIdentifier.equals('google-sub-${merge.keepId}'),
            );

            expect(googleAccount, isNotNull);

            // الحساب الثانوي وملفه حُذفا.
            expect(
              await AuthUser.db.findById(
                sessionBuilder.build(),
                merge.removeId,
              ),
              isNull,
            );
            expect(await findProfile(merge.removeId), isNull);

            // هوية الهاتف ورقم الملف انتقلا للأساسي.
            final phoneAccount = await findPhoneAccount(merge.phone);
            expect(phoneAccount, isNotNull);
            expect(phoneAccount!.authUserId, merge.keepId);
            expect((await findProfile(merge.keepId))!.phone, merge.phone);

            // الطلب استُهلك.
            expect(await findRequest(merge.removeId), isNull);

            // جلسة المستخدم الحالي ما زالت للمحاسب الأساسي.
            expect(
              merge.session.authenticated!.authUserId,
              merge.keepId,
            );
          },
        );

        test(
          'when the request is expired then confirmation is rejected '
          'without changes',
          () async {
            final merge = await createPendingMerge(
              phone: '966501234621',
            );

            final request = await findRequest(merge.removeId);
            expect(request, isNotNull);

            await PhoneAccountMergeRequest.db.updateRow(
              sessionBuilder.build(),
              request!
                ..expiresAt = DateTime.now().toUtc().subtract(
                  const Duration(minutes: 1),
                ),
            );

            await expectLater(
              endpoint.confirmPhoneAccountMerge(
                merge.session,
                merge.token,
              ),
              throwsMeerException('PHONE_ACCOUNT_MERGE_UNAVAILABLE'),
            );

            expect(
              await AuthUser.db.findById(
                sessionBuilder.build(),
                merge.removeId,
              ),
              isNotNull,
            );
            expect(
              (await findPhoneAccount(merge.phone))!.authUserId,
              merge.removeId,
            );
          },
        );

        test(
          'when the token is wrong then confirmation is rejected',
          () async {
            final merge = await createPendingMerge(
              phone: '966501234622',
            );

            await expectLater(
              endpoint.confirmPhoneAccountMerge(
                merge.session,
                'not-the-real-token',
              ),
              throwsMeerException('PHONE_ACCOUNT_MERGE_UNAVAILABLE'),
            );

            expect(await findRequest(merge.removeId), isNotNull);
          },
        );

        test(
          'when the request was already consumed then confirmation is '
          'rejected',
          () async {
            final merge = await createPendingMerge(
              phone: '966501234623',
            );

            await endpoint.confirmPhoneAccountMerge(
              merge.session,
              merge.token,
            );

            await expectLater(
              endpoint.confirmPhoneAccountMerge(
                merge.session,
                merge.token,
              ),
              throwsMeerException('PHONE_ACCOUNT_MERGE_UNAVAILABLE'),
            );
          },
        );

        test(
          'when a different user confirms the request then it is rejected',
          () async {
            final merge = await createPendingMerge(
              phone: '966501234624',
            );

            final (otherSession, _, _) = await createGoogleUser(
              fullName: 'Other Google User',
            );

            await expectLater(
              endpoint.confirmPhoneAccountMerge(
                otherSession,
                merge.token,
              ),
              throwsMeerException('PHONE_ACCOUNT_MERGE_UNAVAILABLE'),
            );

            expect(await findRequest(merge.removeId), isNotNull);
            expect(
              (await findPhoneAccount(merge.phone))!.authUserId,
              merge.removeId,
            );
          },
        );

        test(
          'when the secondary account gained a Google identity after the '
          'request then confirmation is rejected and the request remains',
          () async {
            final merge = await createPendingMerge(
              phone: '966501234625',
            );

            await GoogleAccount.db.insertRow(
              sessionBuilder.build(),
              GoogleAccount(
                authUserId: merge.removeId,
                email: 'late-google@example.com',
                userIdentifier: 'google-sub-late-${merge.removeId}',
              ),
            );

            await expectLater(
              endpoint.confirmPhoneAccountMerge(
                merge.session,
                merge.token,
              ),
              throwsMeerException('ACCOUNT_ALREADY_HAS_GOOGLE'),
            );

            expect(await findRequest(merge.removeId), isNotNull);
            expect(
              await AuthUser.db.findById(
                sessionBuilder.build(),
                merge.removeId,
              ),
              isNotNull,
            );
          },
        );

        test(
          'when the phone identity moved away after the request '
          'then confirmation is rejected',
          () async {
            final merge = await createPendingMerge(
              phone: '966501234626',
            );

            final phoneAccount = await findPhoneAccount(merge.phone);
            phoneAccount!.phone = '966501234699';
            await PhoneAuthAccount.db.updateRow(
              sessionBuilder.build(),
              phoneAccount,
            );

            await expectLater(
              endpoint.confirmPhoneAccountMerge(
                merge.session,
                merge.token,
              ),
              throwsMeerException('PHONE_ACCOUNT_MERGE_UNAVAILABLE'),
            );

            expect(await findRequest(merge.removeId), isNotNull);
          },
        );

        test(
          'when a third profile claims the phone after the request '
          'then confirmation is rejected',
          () async {
            final merge = await createPendingMerge(
              phone: '966501234627',
            );

            await createPhoneUser(
              phone: merge.phone,
              withPhoneAccount: false,
              fullName: 'Claiming User',
            );

            await expectLater(
              endpoint.confirmPhoneAccountMerge(
                merge.session,
                merge.token,
              ),
              throwsMeerException('PHONE_ACCOUNT_MERGE_UNAVAILABLE'),
            );

            expect(await findRequest(merge.removeId), isNotNull);
          },
        );

        test(
          'when both accounts became sellers after the request '
          'then confirmation is rejected without consuming the request',
          () async {
            final merge = await createPendingMerge(
              phone: '966501234628',
            );

            for (final userId in [merge.keepId, merge.removeId]) {
              final profile = await findProfile(userId);
              profile!
                ..isSeller = true
                ..role = 'seller'
                ..storeName = 'Store $userId';
              await MeerUserProfile.db.updateRow(
                sessionBuilder.build(),
                profile,
              );
            }

            await expectLater(
              endpoint.confirmPhoneAccountMerge(
                merge.session,
                merge.token,
              ),
              throwsMeerException('ACCOUNT_MERGE_SELLER_CONFLICT'),
            );

            // فشل الدمج لا يستهلك الطلب ولا يغير البيانات.
            expect(await findRequest(merge.removeId), isNotNull);
            expect(
              await AuthUser.db.findById(
                sessionBuilder.build(),
                merge.removeId,
              ),
              isNotNull,
            );
            expect(
              (await findPhoneAccount(merge.phone))!.authUserId,
              merge.removeId,
            );
          },
        );
      });
    },
  );

  withServerpod(
    'Given concurrent phone account merge confirmations',
    (sessionBuilder, _) {
      late _FakeSmsService smsService;
      late _FakeRateLimitService rateLimitService;
      late AppAuthEndpoint endpoint;

      setUp(() {
        smsService = _FakeSmsService();
        rateLimitService = _FakeRateLimitService();

        endpoint = AppAuthEndpoint(
          smsService: smsService,
          rateLimitService: rateLimitService,
        );
      });

      setUpAll(() {
        AuthServices.set(
          tokenManagerBuilders: [
            JwtConfigFromPasswords(),
          ],
          identityProviderBuilders: [
            PhoneOtpIdpConfig(),
            GoogleIdpConfig(
              clientSecret: GoogleClientSecret.fromJsonString(
                '{"web":{"client_id":"test-client-id",'
                '"client_secret":"test-client-secret",'
                '"redirect_uris":[]}}',
              ),
            ),
          ],
          accountMergeConfig: createMeerAccountMergeConfig(),
        );
      });

      test(
        'when two confirmations of the same request arrive concurrently '
        'then exactly one merge succeeds',
        () async {
          const phone = '966501234630';

          // حساب Google أساسي وحساب هاتف ثانوي وطلب دمج حقيقي.
          final setup = sessionBuilder.build();
          final now = DateTime.now().toUtc();

          final primaryUser = await const AuthUsers().create(setup);
          await MeerUserProfile.db.insertRow(
            setup,
            MeerUserProfile(
              authUserId: primaryUser.id,
              fullName: 'Concurrent Primary',
              phone: '',
              role: 'customer',
              isSeller: false,
              createdAt: now,
            ),
          );

          await GoogleAccount.db.insertRow(
            setup,
            GoogleAccount(
              authUserId: primaryUser.id,
              email: 'concurrent-primary@example.com',
              userIdentifier: 'google-sub-concurrent-primary',
            ),
          );

          final secondaryUser = await const AuthUsers().create(setup);
          await MeerUserProfile.db.insertRow(
            setup,
            MeerUserProfile(
              authUserId: secondaryUser.id,
              fullName: 'Concurrent Secondary',
              phone: phone,
              role: 'customer',
              isSeller: false,
              createdAt: now,
            ),
          );

          await PhoneAuthAccount.db.insertRow(
            setup,
            PhoneAuthAccount(
              authUserId: secondaryUser.id,
              phone: phone,
              createdAt: now,
            ),
          );

          final session = sessionBuilder
              .copyWith(
                authentication: AuthenticationOverride.authenticationInfo(
                  primaryUser.id.toString(),
                  {},
                ),
              )
              .build();

          final verification = await endpoint.verifyPhoneLinkOtp(
            session,
            phone,
            '123456',
          );

          expect(
            verification.status,
            PhoneLinkStatus.phoneAccountMergeRequired,
          );

          final token = verification.mergeRequest!.requestToken;

          // جلستان لنفس الحساب الأساسي تحاكيان طلبَي تأكيد متزامنين.
          final concurrentSession = sessionBuilder
              .copyWith(
                authentication: AuthenticationOverride.authenticationInfo(
                  primaryUser.id.toString(),
                  {},
                ),
              )
              .build();

          Future<Object> confirm(Session confirmSession) async {
            try {
              await endpoint.confirmPhoneAccountMerge(
                confirmSession,
                token,
              );
              return 'merged';
            } catch (error) {
              return error;
            }
          }

          final results = await Future.wait([
            confirm(session),
            confirm(concurrentSession),
          ]);

          final successes = results.where((r) => r == 'merged').length;
          final failures = results.where((r) => r is! String).length;

          expect(successes, 1);
          expect(failures, 1);
          expect(
            results.firstWhere((r) => r is! String).toString(),
            contains('PHONE_ACCOUNT_MERGE_UNAVAILABLE'),
          );

          // الدمج تم مرة واحدة فقط.
          expect(
            await AuthUser.db.findById(
              sessionBuilder.build(),
              secondaryUser.id,
            ),
            isNull,
          );

          final phoneAccount = await PhoneAuthAccount.db.findFirstRow(
            sessionBuilder.build(),
            where: (t) => t.phone.equals(phone),
          );

          expect(phoneAccount, isNotNull);
          expect(phoneAccount!.authUserId, primaryUser.id);

          expect(
            await PhoneAccountMergeRequest.db.count(
              sessionBuilder.build(),
            ),
            0,
          );
        },
      );
    },
    rollbackDatabase: RollbackDatabase.disabled,
  );
}

// Fake SMS service used in tests.
class _FakeSmsService extends SmsService {
  bool sendResult = true;
  bool verifyResult = true;

  int sendCalls = 0;
  int verifyCalls = 0;

  String? lastPhone;
  String? lastOtp;

  /// يُستدعى لحظة وصول الطلب إلى مزود الرسائل.
  Future<void> Function()? onSend;

  @override
  Future<bool> sendOtp(Session session, String phone) async {
    sendCalls++;
    lastPhone = phone;

    await onSend?.call();

    return sendResult;
  }

  @override
  Future<bool> verifyOtp(
    Session session,
    String phone,
    String otp,
  ) async {
    verifyCalls++;
    lastPhone = phone;
    lastOtp = otp;

    return verifyResult;
  }
}

/// يبني بيانات حساب Google كما تعيدها واجهة التحقق الموثّقة.
GoogleAccountDetails googleDetails({
  required String userIdentifier,
  String? email,
}) => (
  userIdentifier: userIdentifier,
  email: email ?? '$userIdentifier@example.com',
  name: null,
  fullName: null,
  image: null,
  verifiedEmail: true,
);

// Fake Google ID token verifier used in tests.
class _FakeGoogleIdTokenVerifier {
  int calls = 0;
  String? lastToken;
  Object? error;
  GoogleAccountDetails Function(String idToken)? resolver;

  /// يُستدعى بعد نجاح التحقق من الرمز، قبل فتح معاملة الربط.
  Future<void> Function()? onVerify;

  Future<GoogleAccountDetails> verify(
    Session session, {
    required String idToken,
  }) async {
    calls++;
    lastToken = idToken;

    final failure = error;
    if (failure != null) throw failure;

    await onVerify?.call();

    final resolve = resolver;
    if (resolve != null) return resolve(idToken);

    throw StateError('No fake Google account details configured.');
  }
}

// Fake Rate Limit service used in tests.
class _FakeRateLimitService extends OtpRateLimitService {
  bool allowed = true;

  int calls = 0;

  String? lastPurpose;
  String? lastPhone;

  @override
  Future<bool> allowAttempt(
    Session session, {
    required String phone,
    required String purpose,
  }) async {
    calls++;
    lastPhone = phone;
    lastPurpose = purpose;

    return allowed;
  }
}
