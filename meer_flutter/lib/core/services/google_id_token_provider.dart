import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';

/// المستخدم ألغى اختيار حساب Google قبل إكمال المصادقة.
///
/// ليس خطأً: يجب ألا يُعامل كفشل ولا يصل إلى الخادم.
class GoogleAccountSelectionCancelled implements Exception {
  const GoogleAccountSelectionCancelled();

  @override
  String toString() => 'GoogleAccountSelectionCancelled';
}

/// تعذر الحصول على رمز Google ID بعد إتمام المصادقة مع Google.
///
/// يغطي غياب الرمز وأخطاء مزود Google. لا يحمل نص الاستثناء الخام
/// لتجنب تسريب تفاصيل داخلية إلى الواجهة.
class GoogleIdTokenFailure implements Exception {
  const GoogleIdTokenFailure([this.cause]);

  final Object? cause;

  @override
  String toString() => 'GoogleIdTokenFailure';
}

/// واجهة صغيرة للحصول على Google ID token دون أي عملية تسجيل دخول.
///
/// التنفيذ الافتراضي يعيد استخدام تهيئة Google Sign-In الموجودة
/// (`GoogleSignIn.instance` التي هيأها `client.auth.initializeGoogleSignIn`)
/// ولا تستدعي أي مسار ينشئ جلسة Serverpod أو يحدّث المستخدم المسجل.
abstract interface class GoogleIdTokenProvider {
  /// يعرض اختيار حساب Google ويعيد رمز ID الموثّق.
  ///
  /// - ترمي [GoogleAccountSelectionCancelled] عند إلغاء المستخدم.
  /// - ترمي [GoogleIdTokenFailure] عند فشل المزود أو غياب الرمز.
  /// - أي استثناء آخر يعني خطأ غير متوقع ويُعامل كفشل عام.
  Future<String> obtainIdToken();
}

/// تنفيذ الإنتاج عبر Google Sign-In 7.x.
///
/// [GoogleSignIn.instance.authenticate] يعرض منتقي الحسابات ويعيد
/// `GoogleSignInAccount` الذي يحمل `authentication.idToken`. لا يتم
/// استدعاء `signOut` أو `disconnect` ولا الاشتراك في أحداث المصادقة،
/// فالرمز يُستخدم للربط فقط ولا يتحول إلى تسجيل دخول.
class GoogleSignInIdTokenProvider implements GoogleIdTokenProvider {
  const GoogleSignInIdTokenProvider();

  @override
  Future<String> obtainIdToken() async {
    if (kIsWeb || !GoogleSignIn.instance.supportsAuthenticate()) {
      throw const GoogleIdTokenFailure('unsupported-platform');
    }

    final GoogleSignInAccount account;
    try {
      account = await GoogleSignIn.instance.authenticate();
    } on GoogleSignInException catch (error) {
      if (error.code == GoogleSignInExceptionCode.canceled) {
        throw const GoogleAccountSelectionCancelled();
      }
      throw GoogleIdTokenFailure(error);
    }

    final idToken = account.authentication.idToken;

    if (idToken == null || idToken.isEmpty) {
      throw const GoogleIdTokenFailure('missing-id-token');
    }

    return idToken;
  }
}
