import 'package:flutter/foundation.dart';
import 'package:meer_flutter/core/constant/app_route.dart';
import 'package:meer_flutter/core/routes/app_navigator.dart';
import 'package:meer_flutter/core/services/current_user_profile_store.dart';
import 'package:meer_flutter/presentation/cart/bloc/cart_bloc.dart';
import 'package:meer_flutter/presentation/favorites/bloc/favorites_bloc.dart';

/// يملك تنظيف حالة العميل عند تغيّر الهوية المصادَق عليها.
///
/// يستمع إلى [Listenable] الخاص بمصادقة Serverpod ويغطي حالتين:
/// - انتقال من مصادَق إلى غير مصادَق (تسجيل خروج أو انتهاء جلسة):
///   يمسح حالة السلة والمفضلة وملف المستخدم، ويفتح شاشة الدخول مع
///   مسح سجل التنقل لإتلاف الـ BLoCs الخاصة بالمسارات واشتراكاتها.
/// - انتقال مباشر من حساب إلى آخر دون حالة وسيطة: نفس التنظيف مع
///   فتح الشاشة الرئيسية للحساب الجديد.
///
/// عند تسجيل الدخول (غير مصادَق → مصادَق) يعيد تعيين الحالة دفاعيًا
/// فقط، لأن تدفق تسجيل الدخول نفسه يتولى الانتقال إلى الرئيسية.
class AuthStateCleanupService {
  AuthStateCleanupService({
    required this._authInfoListenable,
    required this._isAuthenticated,
    required this._authenticatedUserId,
    required this._cartBloc,
    required this._favoritesBloc,
    required this._profileStore,
    this._onIdentitySwitch,
    void Function(String routeName)? navigate,
  }) : _navigate = navigate ?? clearStackAndNavigate;

  final Listenable _authInfoListenable;
  final bool Function() _isAuthenticated;
  final String? Function() _authenticatedUserId;
  final CartBloc _cartBloc;
  final FavoritesBloc _favoritesBloc;
  final CurrentUserProfileStore _profileStore;
  final void Function()? _onIdentitySwitch;
  final void Function(String routeName) _navigate;

  bool _initialized = false;
  bool _disposed = false;
  bool _wasAuthenticated = false;
  String? _previousUserId;

  /// يلتقط حالة المصادقة الحالية قبل بدء الاستماع، حتى لا تُعامل
  /// الحالة الابتدائية (مثل جلسة مستعادة أو تطبيق غير مسجل) كحدث.
  void initialize() {
    if (_initialized || _disposed) return;

    _wasAuthenticated = _isAuthenticated();
    _previousUserId = _authenticatedUserId();

    _authInfoListenable.addListener(_handleAuthChanged);
    _initialized = true;
  }

  void _handleAuthChanged() {
    if (_disposed) return;

    final isAuthenticated = _isAuthenticated();
    final userId = _authenticatedUserId();

    final wasAuthenticated = _wasAuthenticated;
    final previousUserId = _previousUserId;

    _wasAuthenticated = isAuthenticated;

    if (isAuthenticated == wasAuthenticated) {
      if (isAuthenticated) {
        // تبديل مباشر بين حسابين دون المرور بحالة الخروج.
        // نتجاهل القيم null المؤقتة ولا نمسح آخر معرّف معروف.
        if (previousUserId != null &&
            userId != null &&
            previousUserId != userId) {
          _handleIdentitySwitch();
        }
        if (userId != null) _previousUserId = userId;
      }
      return;
    }

    _previousUserId = userId;

    if (wasAuthenticated) {
      _handleSignedOut();
    } else {
      _handleSignedIn();
    }
  }

  /// خروج أو انتهاء جلسة: مسح الحالة والتنقل إلى الدخول.
  void _handleSignedOut() {
    _resetUserScopedState();
    _navigate(AppRoute.loginScreen);
  }

  /// دخول: تنظيف دفاعي فقط؛ الانتقال إلى الرئيسية يتم من تدفق الدخول.
  void _handleSignedIn() {
    _resetUserScopedState();
  }

  /// تبديل مباشر بين حسابين: تنظيف + فتح الرئيسية للحساب الجديد.
  void _handleIdentitySwitch() {
    _resetUserScopedState();
    _onIdentitySwitch?.call();
    _navigate(AppRoute.mainScreen);
  }

  /// تصفير حالة العميل الخاصة بالمستخدم دون المساس ببيانات الخادم.
  void _resetUserScopedState() {
    _cartBloc.add(const CartEvent.reset());
    _favoritesBloc.add(const FavoritesEvent.reset());
    _profileStore.clear();
  }

  void dispose() {
    if (_disposed) return;

    _disposed = true;
    _authInfoListenable.removeListener(_handleAuthChanged);
  }
}
