import 'package:meer_server/src/auth/phone_otp_idp_config.dart';
import 'package:meer_server/src/generated/protocol.dart';
import 'package:serverpod_auth_idp_server/core.dart';
import 'package:serverpod_auth_idp_server/providers/google.dart';
import 'package:test/test.dart';

import 'test_tools/serverpod_test_tools.dart';

void main() {
  withServerpod('Given phone identity account merging', (
    sessionBuilder,
    _,
  ) {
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
      );
    });

    test(
      'when merging phone identity into Google account then only '
      'identity rows move and Meer profiles remain unchanged',
      () async {
        const phone = '966500000701';
        const googleIdentifier = 'google-sub-merge-primary';
        final session = sessionBuilder.build();
        final now = DateTime.now().toUtc();

        // الحساب الأساسي: Google-only.
        final primaryUser = await const AuthUsers().create(session);

        final primaryProfile = await MeerUserProfile.db.insertRow(
          session,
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
          session,
          GoogleAccount(
            authUserId: primaryUser.id,
            email: 'primary@example.com',
            userIdentifier: googleIdentifier,
          ),
        );

        // الحساب الثانوي: Phone-only.
        final secondaryUser = await const AuthUsers().create(session);

        final secondaryProfile = await MeerUserProfile.db.insertRow(
          session,
          MeerUserProfile(
            authUserId: secondaryUser.id,
            fullName: 'Phone Secondary',
            phone: phone,
            role: 'customer',
            isSeller: false,
            createdAt: now,
          ),
        );

        await PhoneAuthAccount.db.insertRow(
          session,
          PhoneAuthAccount(
            authUserId: secondaryUser.id,
            phone: phone,
            createdAt: now,
          ),
        );

        // تنفيذ معالجات مزودي الهوية الرسمية في Serverpod.
        await session.db.transaction((transaction) async {
          await AccountMergeConfig.defaultIdpMergeHandler(
            session,
            userToKeepId: primaryUser.id,
            userToRemoveId: secondaryUser.id,
            transaction: transaction,
          );
        });

        // هوية Google تبقى على الحساب الأساسي.
        final googleAccount = await GoogleAccount.db.findFirstRow(
          session,
          where: (t) => t.userIdentifier.equals(googleIdentifier),
        );

        expect(googleAccount, isNotNull);
        expect(googleAccount!.authUserId, primaryUser.id);

        // هوية الهاتف تنتقل إلى الحساب الأساسي.
        final phoneAccount = await PhoneAuthAccount.db.findFirstRow(
          session,
          where: (t) => t.phone.equals(phone),
        );

        expect(phoneAccount, isNotNull);
        expect(phoneAccount!.authUserId, primaryUser.id);

        // معالج الهوية لا يدمج ملفات مِيْر.
        final storedPrimaryProfile = await MeerUserProfile.db.findById(
          session,
          primaryProfile.id!,
        );

        final storedSecondaryProfile = await MeerUserProfile.db.findById(
          session,
          secondaryProfile.id!,
        );

        expect(storedPrimaryProfile, isNotNull);
        expect(storedPrimaryProfile!.authUserId, primaryUser.id);
        expect(storedPrimaryProfile.fullName, 'Google Primary');

        expect(storedSecondaryProfile, isNotNull);
        expect(storedSecondaryProfile!.authUserId, secondaryUser.id);
        expect(storedSecondaryProfile.fullName, 'Phone Secondary');
      },
    );
  });
}
