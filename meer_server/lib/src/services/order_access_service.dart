import 'package:meer_server/src/auth/auth_errors.dart';
import 'package:meer_server/src/generated/protocol.dart';
import 'package:serverpod/serverpod.dart';
import 'package:serverpod_auth_idp_server/core.dart';

class OrderAccessService {
  Future<MeerUserProfile> getCurrentProfile(Session session) async {
    final authUserId = session.authenticated?.authUserId;

    if (authUserId == null) {
      throw AuthErrors.loginRequired();
    }

    final profile = await MeerUserProfile.db.findFirstRow(
      session,
      where: (p) => p.authUserId.equals(authUserId),
    );

    if (profile == null || profile.id == null) {
      throw AuthErrors.profileNotFound();
    }

    return profile;
  }
}
