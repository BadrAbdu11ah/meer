import 'package:serverpod/serverpod.dart';
import 'package:serverpod_auth_idp_server/core.dart';

/// Rejects JWTs belonging to deleted or blocked AuthUsers.
AuthenticationHandler enforceExistingUnblockedAuthUser(
  AuthenticationHandler delegate,
) {
  return (session, token) async {
    final authenticationInfo = await delegate(session, token);

    if (authenticationInfo == null) {
      return null;
    }

    late final UuidValue authUserId;

    try {
      authUserId = UuidValue.withValidation(
        authenticationInfo.userIdentifier,
      );
    } catch (_) {
      return null;
    }

    final authUser = await AuthUser.db.findById(
      session,
      authUserId,
    );

    if (authUser == null || authUser.blocked) {
      return null;
    }

    return authenticationInfo;
  };
}
