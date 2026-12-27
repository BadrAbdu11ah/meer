import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:meer_client/meer_client.dart';
import 'package:meer_flutter/core/class/failure.dart';
import 'package:meer_flutter/core/services/google_id_token_provider.dart';
import 'package:meer_flutter/repository/auth_repository.dart';

class _FakeTokenProvider implements GoogleIdTokenProvider {
  _FakeTokenProvider({this.token, this.error});

  String? token;
  Object? error;
  var calls = 0;

  @override
  Future<String> obtainIdToken() async {
    calls++;
    final failure = error;
    if (failure != null) throw failure;
    return token!;
  }
}

LinkedAuthMethods _methods({bool googleLinked = false}) {
  return LinkedAuthMethods(
    phoneLinked: true,
    googleLinked: googleLinked,
  );
}

void main() {
  group('AuthRepository.linkGoogleAccount', () {
    test('passes the ID token unchanged and returns linked methods', () async {
      final provider = _FakeTokenProvider(token: 'id-token-abc');
      final linkerTokens = <String>[];
      final repository = AuthRepository(
        googleIdTokenProvider: provider,
        googleAccountLinker: (idToken) async {
          linkerTokens.add(idToken);
          return _methods(googleLinked: true);
        },
      );

      final result = await repository.linkGoogleAccount();

      expect(provider.calls, 1);
      expect(linkerTokens, ['id-token-abc']);
      expect(result, isA<GoogleLinkSucceeded>());
      expect(
        (result as GoogleLinkSucceeded).methods.googleLinked,
        isTrue,
      );
    });

    test('user cancellation never reaches the backend', () async {
      final provider = _FakeTokenProvider(
        error: const GoogleAccountSelectionCancelled(),
      );
      var linkerCalls = 0;
      final repository = AuthRepository(
        googleIdTokenProvider: provider,
        googleAccountLinker: (_) async {
          linkerCalls++;
          return _methods();
        },
      );

      final result = await repository.linkGoogleAccount();

      expect(result, isA<GoogleLinkCancelled>());
      expect(linkerCalls, 0);
    });

    test('missing ID token fails without calling the backend', () async {
      final provider = _FakeTokenProvider(
        error: const GoogleIdTokenFailure('missing-id-token'),
      );
      var linkerCalls = 0;
      final repository = AuthRepository(
        googleIdTokenProvider: provider,
        googleAccountLinker: (_) async {
          linkerCalls++;
          return _methods();
        },
      );

      final result = await repository.linkGoogleAccount();

      expect(result, isA<GoogleLinkFailed>());
      expect(linkerCalls, 0);
    });

    test('unexpected provider errors become a safe failure', () async {
      final provider = _FakeTokenProvider(error: StateError('boom'));
      var linkerCalls = 0;
      final repository = AuthRepository(
        googleIdTokenProvider: provider,
        googleAccountLinker: (_) async {
          linkerCalls++;
          return _methods();
        },
      );

      final result = await repository.linkGoogleAccount();

      expect(result, isA<GoogleLinkFailed>());
      expect(linkerCalls, 0);
      expect(
        (result as GoogleLinkFailed).failure.message,
        'تعذر ربط حساب Google. حاول مرة أخرى.',
      );
    });

    const expectedMessages = {
      'INVALID_GOOGLE_TOKEN': 'تعذر التحقق من حساب Google. حاول مرة أخرى.',
      'PHONE_NOT_VERIFIED': 'يجب توثيق رقم الهاتف قبل ربط حساب Google.',
      'ACCOUNT_ALREADY_HAS_GOOGLE': 'هذا الحساب مرتبط بحساب Google آخر بالفعل.',
    };

    for (final MapEntry(key: code, value: message)
        in expectedMessages.entries) {
      test('backend code $code maps to its Arabic message', () async {
        final repository = AuthRepository(
          googleIdTokenProvider: _FakeTokenProvider(token: 'token'),
          googleAccountLinker: (_) async =>
              throw MeerException(code: code, message: 'raw server text'),
        );

        final result = await repository.linkGoogleAccount();

        expect(result, isA<GoogleLinkFailed>());
        final failure = (result as GoogleLinkFailed).failure;
        expect(failure, isA<AuthFailure>());
        expect(failure.message, message);
        expect(failure.code, code);
      });
    }

    test(
      'when Google identity belongs to another account '
      'then merge confirmation is requested',
      () async {
        final provider = _FakeTokenProvider(token: 'google-id-token');

        final linkedTokens = <String>[];
        final requestedTokens = <String>[];

        final repository = AuthRepository(
          googleIdTokenProvider: provider,
          googleAccountLinker: (idToken) async {
            linkedTokens.add(idToken);

            throw MeerException(
              code: 'GOOGLE_ACCOUNT_ALREADY_IN_USE',
              message: 'raw server text',
            );
          },
          googleAccountMergeRequester: (idToken) async {
            requestedTokens.add(idToken);

            return GoogleAccountMergeRequestInfo(
              requestToken: 'one-time-request-token',
              primaryDisplayName: 'Primary Account',
              primaryIsSeller: false,
              expiresAt: DateTime.now().toUtc().add(
                const Duration(minutes: 5),
              ),
            );
          },
        );

        final result = await repository.linkGoogleAccount();

        expect(provider.calls, 1);
        expect(linkedTokens, ['google-id-token']);
        expect(requestedTokens, ['google-id-token']);

        expect(result, isA<GoogleLinkMergeConfirmationRequired>());

        final confirmation =
            (result as GoogleLinkMergeConfirmationRequired).details;

        expect(confirmation.primaryDisplayName, 'Primary Account');
        expect(confirmation.primaryIsSeller, isFalse);
        expect(
          confirmation.expiresAt.isAfter(DateTime.now().toUtc()),
          isTrue,
        );
      },
    );

    test('overlapping calls are rejected while one is in progress', () async {
      final gate = Completer<String>();
      final repository = AuthRepository(
        googleIdTokenProvider: _SequenceTokenProvider(gate.future),
        googleAccountLinker: (_) async => _methods(),
      );

      final first = repository.linkGoogleAccount();
      final second = await repository.linkGoogleAccount();

      expect(second, isA<GoogleLinkFailed>());
      expect(
        (second as GoogleLinkFailed).failure.message,
        contains('جارية'),
      );

      gate.complete('late-token');
      expect(await first, isA<GoogleLinkSucceeded>());
    });
  });
}

/// مزوّد رموز متسلسل لاختبار حارس التداخل: الطلب الأول ينتظر
/// الاكتمال بينما الطلب الثاني يجب أن يُرفض فورًا.
class _SequenceTokenProvider implements GoogleIdTokenProvider {
  _SequenceTokenProvider(this._pending);

  final Future<String> _pending;

  @override
  Future<String> obtainIdToken() => _pending;
}
