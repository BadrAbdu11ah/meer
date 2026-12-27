import 'package:meer_server/src/auth/active_auth_user_authentication_handler.dart';
import 'package:serverpod/serverpod.dart';
import 'package:serverpod_auth_idp_server/core.dart';
import 'package:test/test.dart';

import 'test_tools/serverpod_test_tools.dart';

void main() {
  withServerpod(
    'Given active auth user authentication handler',
    (sessionBuilder, _) {
      test(
        'when the auth user exists and is not blocked '
        'then authentication info is returned unchanged',
        () async {
          final session = sessionBuilder.build();

          final authUser = await const AuthUsers().create(session);

          final expectedInfo = AuthenticationInfo(
            authUser.id.toString(),
            const <Scope>{},
            authId: 'test-auth-id',
          );

          var delegateCalls = 0;

          final handler = enforceExistingUnblockedAuthUser(
            (session, token) async {
              delegateCalls++;
              expect(token, 'valid-token');
              return expectedInfo;
            },
          );

          final result = await handler(session, 'valid-token');

          expect(result, same(expectedInfo));
          expect(delegateCalls, 1);
        },
      );

      test(
        'when the auth user has been deleted '
        'then authentication is rejected',
        () async {
          final session = sessionBuilder.build();

          final authUser = await const AuthUsers().create(session);

          await const AuthUsers().delete(
            session,
            authUserId: authUser.id,
          );

          final expectedInfo = AuthenticationInfo(
            authUser.id.toString(),
            const <Scope>{},
            authId: 'test-auth-id',
          );

          final handler = enforceExistingUnblockedAuthUser(
            (session, token) async => expectedInfo,
          );

          final result = await handler(session, 'old-token');

          expect(result, isNull);
        },
      );

      test(
        'when the auth user is blocked '
        'then authentication is rejected',
        () async {
          final session = sessionBuilder.build();

          final authUser = await const AuthUsers().create(session);

          await const AuthUsers().update(
            session,
            authUserId: authUser.id,
            blocked: true,
          );

          final expectedInfo = AuthenticationInfo(
            authUser.id.toString(),
            const <Scope>{},
            authId: 'test-auth-id',
          );

          final handler = enforceExistingUnblockedAuthUser(
            (session, token) async => expectedInfo,
          );

          final result = await handler(session, 'blocked-token');

          expect(result, isNull);
        },
      );

      test(
        'when the authentication info contains an invalid user identifier '
        'then authentication is rejected',
        () async {
          final session = sessionBuilder.build();

          final expectedInfo = AuthenticationInfo(
            'not-a-valid-uuid',
            const <Scope>{},
            authId: 'test-auth-id',
          );

          final handler = enforceExistingUnblockedAuthUser(
            (session, token) async => expectedInfo,
          );

          final result = await handler(session, 'invalid-token');

          expect(result, isNull);
        },
      );

      test(
        'when the delegate rejects authentication '
        'then null is returned without additional processing',
        () async {
          final session = sessionBuilder.build();

          var delegateCalls = 0;

          final handler = enforceExistingUnblockedAuthUser(
            (session, token) async {
              delegateCalls++;
              return null;
            },
          );

          final result = await handler(session, 'rejected-token');

          expect(result, isNull);
          expect(delegateCalls, 1);
        },
      );
    },
  );
}
