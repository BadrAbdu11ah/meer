import 'package:meer_server/src/generated/protocol.dart';
import 'package:serverpod/serverpod.dart';

/// التحقق من هوية الهاتف الموثقة عبر PhoneAuthAccount.
///
/// PhoneAuthAccount هو مصدر الحقيقة الوحيد لإثبات ربط الهاتف.
/// رقم MeerUserProfile.phone وحده — حتى لو طابق الصيغة —
/// لا يُثبت التوثيق لأنه قد يكون بيانات قديمة أو غير متسقة.
class PhoneIdentityService {
  static final RegExp _saudiPhonePattern = RegExp(r'^9665\d{8}$');

  /// يعيد حساب الهاتف الوحيد الصالح للمستخدم، أو null.
  ///
  /// السجلات ذات الأرقام غير الصالحة تُتجاهل. تعدد الحسابات
  /// الصالحة للمستخدم نفسه حالة غامضة ولا تُثبت التوثيق.
  /// السجلات التابعة لمستخدمين آخرين لا تُقرأ أصلًا لأن
  /// الاستعلام مقيد بـ [authUserId].
  Future<PhoneAuthAccount?> findVerifiedPhoneAccount(
    Session session, {
    required UuidValue authUserId,
    Transaction? transaction,
  }) async {
    final accounts = await PhoneAuthAccount.db.find(
      session,
      where: (account) => account.authUserId.equals(authUserId),
      transaction: transaction,
    );

    final validAccounts = accounts
        .where(
          (account) => _saudiPhonePattern.hasMatch(account.phone.trim()),
        )
        .toList();

    if (validAccounts.length != 1) {
      return null;
    }

    return validAccounts.single;
  }
}
