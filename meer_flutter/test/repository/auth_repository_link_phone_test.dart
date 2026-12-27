import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:meer_client/meer_client.dart';
import 'package:meer_flutter/core/class/failure.dart';
import 'package:meer_flutter/repository/auth_repository.dart';

LinkedAuthMethods _methods({
  bool phoneLinked = false,
  bool googleLinked = true,
}) {
  return LinkedAuthMethods(
    phoneLinked: phoneLinked,
    googleLinked: googleLinked,
  );
}

PhoneLinkVerificationResult _verificationResult(
  PhoneLinkStatus status, {
  PhoneAccountMergeRequestInfo? mergeRequest,
}) {
  return PhoneLinkVerificationResult(
    status: status,
    mergeRequest: mergeRequest,
  );
}

PhoneAccountMergeRequestInfo _mergeRequest({String token = 'raw-token-123'}) {
  return PhoneAccountMergeRequestInfo(
    requestToken: token,
    secondaryDisplayName: 'حساب هاتف قديم',
    secondaryIsSeller: true,
    expiresAt: DateTime.utc(2026, 12, 27, 13),
  );
}

/// الملف الشخصي بالحساب الأساسي؛رقمه يطابق '0500000001' المدخل
/// في الاختبارات ما لم يُذكر خلاف ذلك.
MeerUserProfile _profile({String phone = '966500000001'}) {
  return MeerUserProfile(
    id: 7,
    fullName: 'مستخدم تجريبي',
    phone: phone,
    role: 'customer',
    createdAt: DateTime.utc(2026),
  );
}

void main() {
  group('AuthRepository.verifyPhoneLinkOtp', () {
    test('linked returns refreshed auth methods', () async {
      final calls = <({String phone, String code})>[];
      final repository = AuthRepository(
        phoneLinkVerifier: (phone, code) async {
          calls.add((phone: phone, code: code));
          return _verificationResult(PhoneLinkStatus.linked);
        },
        linkedAuthMethodsFetcher: () async =>
            Right(_methods(phoneLinked: true)),
      );

      final result = await repository.verifyPhoneLinkOtp(
        phone: '0500000001',
        code: '123456',
      );

      expect(calls, [(phone: '0500000001', code: '123456')]);
      expect(result, isA<PhoneLinkLinked>());
      expect((result as PhoneLinkLinked).methods.phoneLinked, isTrue);
    });

    test('alreadyLinkedToCurrentAccount is treated as success', () async {
      var fetchCalls = 0;
      final repository = AuthRepository(
        phoneLinkVerifier: (_, _) async => _verificationResult(
          PhoneLinkStatus.alreadyLinkedToCurrentAccount,
        ),
        linkedAuthMethodsFetcher: () async {
          fetchCalls++;
          return Right(_methods(phoneLinked: true));
        },
      );

      final result = await repository.verifyPhoneLinkOtp(
        phone: '0500000001',
        code: '123456',
      );

      expect(result, isA<PhoneLinkLinked>());
      expect(fetchCalls, 1);
    });

    test(
      'phoneAccountMergeRequired returns safe details and keeps the token',
      () async {
        final confirmedTokens = <String>[];
        var confirmCalls = 0;
        final repository = AuthRepository(
          phoneLinkVerifier: (_, _) async => _verificationResult(
            PhoneLinkStatus.phoneAccountMergeRequired,
            mergeRequest: _mergeRequest(),
          ),
          phoneMergeConfirmer: (token) async {
            confirmCalls++;
            confirmedTokens.add(token);
          },
        );

        final result = await repository.verifyPhoneLinkOtp(
          phone: '0500000001',
          code: '123456',
        );

        expect(result, isA<PhoneLinkMergeConfirmationRequired>());

        final details = (result as PhoneLinkMergeConfirmationRequired).details;

        expect(details.secondaryDisplayName, 'حساب هاتف قديم');
        expect(details.secondaryIsSeller, isTrue);
        expect(details.expiresAt, DateTime.utc(2026, 12, 27, 13));

        // لا يُنفَّذ الدمج إلا بعد موافقة المستخدم.
        expect(confirmCalls, 0);
      },
    );

    test('confirmPhoneAccountMerge uses the stored request token', () async {
      final confirmedTokens = <String>[];
      final repository = AuthRepository(
        phoneLinkVerifier: (_, _) async => _verificationResult(
          PhoneLinkStatus.phoneAccountMergeRequired,
          mergeRequest: _mergeRequest(token: 'secret-token-abc'),
        ),
        phoneMergeConfirmer: (token) async {
          confirmedTokens.add(token);
        },
        linkedAuthMethodsFetcher: () async =>
            Right(_methods(phoneLinked: true)),
        currentProfileFetcher: () async => _profile(),
      );

      await repository.verifyPhoneLinkOtp(
        phone: '0500000001',
        code: '123456',
      );

      final result = await repository.confirmPhoneAccountMerge();

      expect(confirmedTokens, ['secret-token-abc']);
      expect(result, isA<PhoneLinkMergeCompleted>());
      expect(
        (result as PhoneLinkMergeCompleted).methods.phoneLinked,
        isTrue,
      );
    });

    test('googleAccountConflict returns a safe failure', () async {
      final repository = AuthRepository(
        phoneLinkVerifier: (_, _) async => _verificationResult(
          PhoneLinkStatus.googleAccountConflict,
        ),
      );

      final result = await repository.verifyPhoneLinkOtp(
        phone: '0500000001',
        code: '123456',
      );

      expect(result, isA<PhoneLinkFailed>());
      expect(
        (result as PhoneLinkFailed).failure.message,
        'رقم الهاتف مرتبط بحساب Google آخر، ولا يمكن دمجه مع حسابك.',
      );
    });

    test('otherConflict returns a safe failure', () async {
      final repository = AuthRepository(
        phoneLinkVerifier: (_, _) async => _verificationResult(
          PhoneLinkStatus.otherConflict,
        ),
      );

      final result = await repository.verifyPhoneLinkOtp(
        phone: '0500000001',
        code: '123456',
      );

      expect(result, isA<PhoneLinkFailed>());
      expect(
        (result as PhoneLinkFailed).failure.message,
        'تعذر ربط رقم الهاتف بسبب تعارض في بيانات الحساب.',
      );
    });

    test('backend errors map to safe failures', () async {
      final repository = AuthRepository(
        phoneLinkVerifier: (_, _) async => throw MeerException(
          code: 'INVALID_PHONE_OTP',
          message: 'raw server text',
        ),
      );

      final result = await repository.verifyPhoneLinkOtp(
        phone: '0500000001',
        code: '000000',
      );

      expect(result, isA<PhoneLinkFailed>());
      final failure = (result as PhoneLinkFailed).failure;
      expect(failure.message, 'رمز التحقق غير صحيح أو انتهت صلاحيته.');
      expect(failure.code, 'INVALID_PHONE_OTP');
    });

    test('mergeRequest without token fails safely', () async {
      final repository = AuthRepository(
        phoneLinkVerifier: (_, _) async => _verificationResult(
          PhoneLinkStatus.phoneAccountMergeRequired,
          mergeRequest: PhoneAccountMergeRequestInfo(
            requestToken: '',
            secondaryDisplayName: 'x',
            secondaryIsSeller: false,
            expiresAt: DateTime.utc(2026),
          ),
        ),
      );

      final result = await repository.verifyPhoneLinkOtp(
        phone: '0500000001',
        code: '123456',
      );

      expect(result, isA<PhoneLinkFailed>());
    });
  });

  group('AuthRepository.confirmPhoneAccountMerge', () {
    test(
      'without a pending request fails without calling the backend',
      () async {
        var confirmCalls = 0;
        final repository = AuthRepository(
          phoneMergeConfirmer: (_) async {
            confirmCalls++;
          },
        );

        final result = await repository.confirmPhoneAccountMerge();

        expect(result, isA<PhoneLinkFailed>());
        expect(
          (result as PhoneLinkFailed).failure.code,
          'PHONE_ACCOUNT_MERGE_UNAVAILABLE',
        );
        expect(confirmCalls, 0);
      },
    );

    test(
      'PHONE_ACCOUNT_MERGE_UNAVAILABLE with unlinked phone clears the request',
      () async {
        var confirmCalls = 0;
        final repository = AuthRepository(
          phoneLinkVerifier: (_, _) async => _verificationResult(
            PhoneLinkStatus.phoneAccountMergeRequired,
            mergeRequest: _mergeRequest(),
          ),
          phoneMergeConfirmer: (_) async {
            confirmCalls++;
            throw MeerException(
              code: 'PHONE_ACCOUNT_MERGE_UNAVAILABLE',
              message: 'raw server text',
            );
          },
          linkedAuthMethodsFetcher: () async =>
              Right(_methods(phoneLinked: false)),
        );

        await repository.verifyPhoneLinkOtp(
          phone: '0500000001',
          code: '123456',
        );

        final first = await repository.confirmPhoneAccountMerge();
        expect(first, isA<PhoneLinkFailed>());
        expect(confirmCalls, 1);

        final second = await repository.confirmPhoneAccountMerge();
        expect(second, isA<PhoneLinkFailed>());
        expect(confirmCalls, 1);
      },
    );

    test('cancelPhoneAccountMerge clears the pending request', () async {
      var confirmCalls = 0;
      final repository = AuthRepository(
        phoneLinkVerifier: (_, _) async => _verificationResult(
          PhoneLinkStatus.phoneAccountMergeRequired,
          mergeRequest: _mergeRequest(),
        ),
        phoneMergeConfirmer: (_) async {
          confirmCalls++;
        },
      );

      await repository.verifyPhoneLinkOtp(
        phone: '0500000001',
        code: '123456',
      );

      repository.cancelPhoneAccountMerge();

      final result = await repository.confirmPhoneAccountMerge();

      expect(result, isA<PhoneLinkFailed>());
      expect(confirmCalls, 0);
    });

    test(
      'overlapping verify calls are rejected while one is in progress',
      () async {
        final repository = AuthRepository(
          phoneLinkVerifier: (_, _) async => _verificationResult(
            PhoneLinkStatus.linked,
          ),
          linkedAuthMethodsFetcher: () async =>
              Right(_methods(phoneLinked: true)),
        );

        // نستدعي verifyPhoneLinkOtp مرة واحدة فقط هنا لأن الدالة غير
        // متزامنة Timeout؛ نتحقق من حارس التداخل عبر confirm:
        final first = repository.verifyPhoneLinkOtp(
          phone: '0500000001',
          code: '123456',
        );
        final second = await repository.verifyPhoneLinkOtp(
          phone: '0500000001',
          code: '654321',
        );

        expect(second, isA<PhoneLinkFailed>());
        expect(
          (second as PhoneLinkFailed).failure.message,
          contains('جارية'),
        );

        expect(await first, isA<PhoneLinkLinked>());
      },
    );

    group('merge outcome recovery', () {
      AuthRepository repositoryWithPendingMerge({
        required Future<void> Function(String token) confirmer,
        Future<Either<Failure, LinkedAuthMethods>> Function()? fetcher,
        Future<MeerUserProfile> Function()? profileFetcher,
      }) {
        return AuthRepository(
          phoneLinkVerifier: (_, _) async => _verificationResult(
            PhoneLinkStatus.phoneAccountMergeRequired,
            mergeRequest: _mergeRequest(),
          ),
          phoneMergeConfirmer: confirmer,
          linkedAuthMethodsFetcher:
              fetcher ?? (() async => Right(_methods(phoneLinked: true))),
          currentProfileFetcher: profileFetcher ?? (() async => _profile()),
        );
      }

      Future<AuthRepository> pendingRepository({
        required Future<void> Function(String token) confirmer,
        Future<Either<Failure, LinkedAuthMethods>> Function()? fetcher,
        Future<MeerUserProfile> Function()? profileFetcher,
      }) async {
        final repository = repositoryWithPendingMerge(
          confirmer: confirmer,
          fetcher: fetcher,
          profileFetcher: profileFetcher,
        );
        await repository.verifyPhoneLinkOtp(
          phone: '0500000001',
          code: '123456',
        );
        return repository;
      }

      test(
        'confirmed merge with failed methods fetch is not a failure',
        () async {
          var confirmCalls = 0;
          final repository = await pendingRepository(
            confirmer: (_) async {
              confirmCalls++;
            },
            fetcher: () async => Left(const ServerFailure('offline')),
          );

          final result = await repository.confirmPhoneAccountMerge();

          expect(result, isA<PhoneLinkMergeCompletedUnverified>());
          expect(confirmCalls, 1);

          // الرمز مُسح بعد تأكيد الخادم: محاولة ثانية لا تستدعي الخادم.
          final second = await repository.confirmPhoneAccountMerge();
          expect(second, isA<PhoneLinkFailed>());
          expect(confirmCalls, 1);
        },
      );

      test(
        'confirmed merge with throwing methods fetch is not a failure',
        () async {
          final repository = await pendingRepository(
            confirmer: (_) async {},
            fetcher: () async => throw const ServerFailure('boom'),
          );

          final result = await repository.confirmPhoneAccountMerge();

          expect(result, isA<PhoneLinkMergeCompletedUnverified>());
        },
      );

      test(
        'connection error followed by linked methods counts as merged',
        () async {
          final repository = await pendingRepository(
            confirmer: (_) async =>
                throw const OfflineFailure('connection lost'),
            fetcher: () async => Right(_methods(phoneLinked: true)),
          );

          final result = await repository.confirmPhoneAccountMerge();

          expect(result, isA<PhoneLinkMergeCompleted>());
          expect(
            (result as PhoneLinkMergeCompleted).methods.phoneLinked,
            isTrue,
          );
        },
      );

      test(
        'PHONE_ACCOUNT_MERGE_UNAVAILABLE with linked phone counts as merged',
        () async {
          final repository = await pendingRepository(
            confirmer: (_) async => throw MeerException(
              code: 'PHONE_ACCOUNT_MERGE_UNAVAILABLE',
              message: 'raw server text',
            ),
            fetcher: () async => Right(_methods(phoneLinked: true)),
          );

          final result = await repository.confirmPhoneAccountMerge();

          expect(result, isA<PhoneLinkMergeCompleted>());
        },
      );

      test(
        'connection error with unlinked phone returns the original failure',
        () async {
          var confirmCalls = 0;
          final repository = await pendingRepository(
            confirmer: (_) async {
              confirmCalls++;
              throw const OfflineFailure('connection lost');
            },
            fetcher: () async => Right(_methods(phoneLinked: false)),
          );

          final result = await repository.confirmPhoneAccountMerge();

          expect(result, isA<PhoneLinkFailed>());
          expect((result as PhoneLinkFailed).failure, isA<OfflineFailure>());

          // الطلب غير المستهلك يبقى متاحًا لإعادة محاولة آمنة.
          final second = await repository.confirmPhoneAccountMerge();
          expect(second, isA<PhoneLinkFailed>());
          expect(confirmCalls, 2);
        },
      );

      test(
        'connection error with failed fetch reports unknown outcome',
        () async {
          var confirmCalls = 0;
          final repository = await pendingRepository(
            confirmer: (_) async {
              confirmCalls++;
              throw const OfflineFailure('connection lost');
            },
            fetcher: () async => Left(const ServerFailure('still offline')),
          );

          final result = await repository.confirmPhoneAccountMerge();

          expect(result, isA<PhoneLinkOutcomeUnknown>());

          // الطلب لم يُفقد: إعادة المحاولة تستدعي الخادم مجددًا
          // ويمكنها حسم النتيجة.
          final second = await repository.confirmPhoneAccountMerge();
          expect(second, isA<PhoneLinkOutcomeUnknown>());
          expect(confirmCalls, 2);
        },
      );

      test(
        'connection error with throwing fetch reports unknown outcome',
        () async {
          final repository = await pendingRepository(
            confirmer: (_) async =>
                throw const OfflineFailure('connection lost'),
            fetcher: () async => throw const ServerFailure('boom'),
          );

          final result = await repository.confirmPhoneAccountMerge();

          expect(result, isA<PhoneLinkOutcomeUnknown>());
        },
      );

      test(
        'PHONE_ACCOUNT_MERGE_UNAVAILABLE with failed fetch is unknown, not cleared blindly',
        () async {
          var confirmCalls = 0;
          final repository = await pendingRepository(
            confirmer: (_) async {
              confirmCalls++;
              throw MeerException(
                code: 'PHONE_ACCOUNT_MERGE_UNAVAILABLE',
                message: 'raw server text',
              );
            },
            fetcher: () async => Left(const ServerFailure('offline')),
          );

          final result = await repository.confirmPhoneAccountMerge();

          // لا يمكن الجزم بأن الطلب غير صالح دون معرفة حالة الربط.
          expect(result, isA<PhoneLinkOutcomeUnknown>());

          // الطلب لم يُمسح: إعادة المحاولة تستدعي الخادم مجددًا.
          final second = await repository.confirmPhoneAccountMerge();
          expect(second, isA<PhoneLinkOutcomeUnknown>());
          expect(confirmCalls, 2);
        },
      );

      test(
        'linked methods with a different profile phone is not a success',
        () async {
          // طُلب دمج '0500000001' لكن الحساب مرتبط بـ '0500000099'.
          var confirmCalls = 0;
          final repository = await pendingRepository(
            confirmer: (_) async {
              confirmCalls++;
              throw const OfflineFailure('connection lost');
            },
            fetcher: () async => Right(_methods(phoneLinked: true)),
            profileFetcher: () async => _profile(phone: '966500000099'),
          );

          final result = await repository.confirmPhoneAccountMerge();

          // لا نجاح تخميني: الرقم المرتبط ليس المستهدف.
          expect(result, isA<PhoneLinkFailed>());
          expect(
            (result as PhoneLinkFailed).failure,
            isA<OfflineFailure>(),
          );

          // الطلب يبقى لإعادة محاولة آمنة.
          final second = await repository.confirmPhoneAccountMerge();
          expect(second, isA<PhoneLinkFailed>());
          expect(confirmCalls, 2);
        },
      );

      test(
        'linked methods with unverifiable profile phone is unknown',
        () async {
          final repository = await pendingRepository(
            confirmer: (_) async =>
                throw const OfflineFailure('connection lost'),
            fetcher: () async => Right(_methods(phoneLinked: true)),
            profileFetcher: () async => throw const ServerFailure('boom'),
          );

          final result = await repository.confirmPhoneAccountMerge();

          // الربط ظاهر لكن رقم الحساب تعذّر التحقق منه.
          expect(result, isA<PhoneLinkOutcomeUnknown>());
        },
      );

      test(
        'confirmed merge with mismatched profile phone is unverified',
        () async {
          final repository = await pendingRepository(
            confirmer: (_) async {},
            fetcher: () async => Right(_methods(phoneLinked: true)),
            profileFetcher: () async => _profile(phone: '966500000099'),
          );

          final result = await repository.confirmPhoneAccountMerge();

          // الخادم أكّد الدمج لكن لا يمكن إثبات الرقم المرتبط.
          expect(result, isA<PhoneLinkMergeCompletedUnverified>());
          expect(repository.phoneMergeAuthMethodsRefreshPending, isTrue);
        },
      );

      test(
        'refreshPhoneMergeAuthMethods verifies the target phone without remerging',
        () async {
          var confirmCalls = 0;
          var methodsFail = true;
          final repository = await pendingRepository(
            confirmer: (_) async {
              confirmCalls++;
            },
            fetcher: () async => methodsFail
                ? Left(const ServerFailure('offline'))
                : Right(_methods(phoneLinked: true)),
          );

          final first = await repository.confirmPhoneAccountMerge();
          expect(first, isA<PhoneLinkMergeCompletedUnverified>());
          expect(repository.phoneMergeAuthMethodsRefreshPending, isTrue);

          // تعذّر الشبكة ثم عادت: الجلب اللاحق يتحقق من الرقم
          // المستهدف ويحدّث الطرق دون إعادة تنفيذ الدمج.
          methodsFail = false;

          final refreshed = await repository.refreshPhoneMergeAuthMethods();

          expect(refreshed, isNotNull);
          expect(refreshed!.phoneLinked, isTrue);
          expect(refreshed.googleLinked, isTrue);
          expect(confirmCalls, 1);
          expect(repository.phoneMergeAuthMethodsRefreshPending, isFalse);
        },
      );

      test(
        'refreshPhoneMergeAuthMethods returns null on phone mismatch',
        () async {
          var methodsFail = true;
          final repository = await pendingRepository(
            confirmer: (_) async {},
            fetcher: () async => methodsFail
                ? Left(const ServerFailure('offline'))
                : Right(_methods(phoneLinked: true)),
            profileFetcher: () async => _profile(phone: '966500000099'),
          );

          await repository.confirmPhoneAccountMerge();

          methodsFail = false;

          final refreshed = await repository.refreshPhoneMergeAuthMethods();

          expect(refreshed, isNull);
          expect(repository.phoneMergeAuthMethodsRefreshPending, isTrue);
        },
      );

      test(
        'refreshPhoneMergeAuthMethods returns null without pending merge',
        () async {
          final repository = AuthRepository(
            currentProfileFetcher: () async => _profile(),
          );

          expect(await repository.refreshPhoneMergeAuthMethods(), isNull);
          expect(repository.phoneMergeAuthMethodsRefreshPending, isFalse);
        },
      );
    });
  });
}
