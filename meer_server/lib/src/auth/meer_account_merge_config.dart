import 'package:serverpod/serverpod.dart';
import 'package:serverpod_auth_idp_server/core.dart';

import 'auth_errors.dart';
import '../services/meer_account_merge_service.dart';

AccountMergeConfig createMeerAccountMergeConfig() {
  return AccountMergeConfig.custom(
    mergeHooks: [
      _validateAccounts,
      AccountMergeConfig.defaultIdpMergeHandler,
      _mergeApplicationData,
      AccountMergeConfig.defaultMergeCleanupHandler,
    ],
  );
}

/// Rejects missing or blocked accounts before transferring identities.
Future<void> _validateAccounts(
  Session session, {
  required UuidValue userToKeepId,
  required UuidValue userToRemoveId,
  required Transaction transaction,
}) async {
  if (userToKeepId == userToRemoveId) {
    throw ArgumentError('Cannot merge an account into itself.');
  }

  final users = await Future.wait([
    AuthUser.db.findById(
      session,
      userToKeepId,
      transaction: transaction,
    ),
    AuthUser.db.findById(
      session,
      userToRemoveId,
      transaction: transaction,
    ),
  ]);

  final primaryUser = users[0];
  final secondaryUser = users[1];

  if (primaryUser == null || secondaryUser == null) {
    throw AuthUserNotFoundException();
  }

  if (primaryUser.blocked || secondaryUser.blocked) {
    throw AuthErrors.accountBlocked();
  }

  // Deliberately do not merge scopeNames.
  // The primary account keeps its existing permissions.
}

/// Moves or deletes Meer application data within the same transaction.
Future<void> _mergeApplicationData(
  Session session, {
  required UuidValue userToKeepId,
  required UuidValue userToRemoveId,
  required Transaction transaction,
}) async {
  await MeerAccountMergeService().mergeApplicationData(
    session,
    userToKeepId: userToKeepId,
    userToRemoveId: userToRemoveId,
    transaction: transaction,
  );
}
