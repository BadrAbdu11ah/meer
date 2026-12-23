import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:serverpod/serverpod.dart';

/// قفل استشاري يخص هوية Google (المعرّف `sub` في ID token).
///
/// يُستخدم لتسلسل محاولات ربط نفس هوية Google من حسابات مختلفة،
/// إلى جانب قفل الحساب في [PhoneAuthAccountLock.acquireUser].
class GoogleIdentityLock {
  /// اكتساب قفل على معرّف هوية Google.
  static Future<void> acquire({
    required Session session,
    required Transaction transaction,
    required String userIdentifier,
  }) async {
    if (userIdentifier.trim().isEmpty) {
      throw ArgumentError('userIdentifier cannot be empty.');
    }

    // عدم تمرير معرّف Google مباشرة إلى مفتاح القفل.
    final digest = sha256
        .convert(utf8.encode(userIdentifier.trim()))
        .toString();

    final lockKey = 'google-account-link:identity:$digest';

    await session.db.unsafeQuery(
      'SELECT pg_advisory_xact_lock('
      'hashtextextended(@lockKey, 0))',
      parameters: QueryParameters.named({
        'lockKey': lockKey,
      }),
      transaction: transaction,
    );
  }
}
