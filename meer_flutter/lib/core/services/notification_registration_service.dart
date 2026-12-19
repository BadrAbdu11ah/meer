import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:meer_flutter/core/services/notification_service.dart';
import 'package:meer_flutter/repository/notification_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

class NotificationRegistrationService {
  NotificationRegistrationService({
    required this._notificationService,
    required this._notificationRepository,
    required this._preferences,
    required this._isAuthenticated,
    required this._authInfoListenable,
  });

  final NotificationRegistrar _notificationService;
  final NotificationRepository _notificationRepository;
  final SharedPreferences _preferences;
  final bool Function() _isAuthenticated;
  final Listenable _authInfoListenable;

  static const _permissionPromptHandledKey =
      'notification_permission_prompt_handled';

  bool _automaticActivationInProgress = false;

  static const _enabledKey = 'notifications_enabled';

  static const _registeredInstallationIdKey =
      'registered_notification_installation_id';

  StreamSubscription<String>? _installationSubscription;

  Future<void> _syncQueue = Future<void>.value();

  bool _initialized = false;
  bool _disposed = false;
  bool _signingOut = false;

  /// آخر معرّف تم مزامنته مع الخادم بنجاح، لتجنب المزامنة المكررة.
  String? _lastSyncedInstallationId;

  bool get _notificationsEnabled => _preferences.getBool(_enabledKey) ?? false;

  /// بدء مراقبة تغيّر FID وحالة المصادقة.
  Future<void> initialize() async {
    if (_initialized) return;

    // الاستماع إلى تغيّر Firebase Installation ID.
    _installationSubscription = _notificationService.onInstallationIdRegistered
        .listen(
          _handleInstallationRegistered,
          onError: (Object error) {
            if (kDebugMode) {
              debugPrint('Notification registration stream error: $error');
            }
          },
        );

    // الاستماع إلى تسجيل الدخول والخروج في Serverpod.
    _authInfoListenable.addListener(
      _handleAuthChanged,
    );

    _initialized = true;

    // مزامنة الجهاز عند استعادة جلسة المستخدم.
    await _refreshForCurrentSession();
  }

  /// معالجة تفعيل الإشعارات بعد دخول المستخدم إلى التطبيق.
  Future<void> handleAfterLogin() async {
    if (!_initialized) {
      throw StateError(
        'NotificationRegistrationService must be initialized first.',
      );
    }

    if (_disposed ||
        _signingOut ||
        !_isAuthenticated() ||
        _notificationService.supportedPlatform == null ||
        _automaticActivationInProgress) {
      return;
    }

    _automaticActivationInProgress = true;

    try {
      // 1. إذا كان الإذن ممنوحًا مسبقًا، نسجل الجهاز مباشرة.
      final permissionGranted = await _notificationService
          .hasNotificationPermission();

      if (permissionGranted) {
        await _preferences.setBool(_enabledKey, true);

        await _refreshForCurrentSession();
        return;
      }

      // احترام حالة المستخدم إذا سبق أن فعّل الإشعارات ثم عطّلها
      // من إعدادات نظام التشغيل.
      if (_notificationsEnabled) return;

      // 2. عدم تكرار طلب الإذن في كل تسجيل دخول.
      final promptHandled =
          _preferences.getBool(_permissionPromptHandledKey) ?? false;

      if (promptHandled) return;

      // نحفظ الحالة قبل فتح مربع إذن النظام.
      await _preferences.setBool(
        _permissionPromptHandledKey,
        true,
      );

      // 3. طلب الإذن وتسجيل الجهاز.
      await enableNotifications();
    } catch (error, stackTrace) {
      if (kDebugMode) {
        debugPrint('Automatic notification activation failed: $error');
        debugPrintStack(stackTrace: stackTrace);
      }
    } finally {
      _automaticActivationInProgress = false;
    }
  }

  void _handleInstallationRegistered(String installationId) {
    if (_disposed || _signingOut) return;

    if (!_notificationsEnabled || !_isAuthenticated()) {
      return;
    }

    _enqueueSync(installationId);
  }

  void _handleAuthChanged() {
    if (_disposed) return;

    if (_isAuthenticated()) {
      _signingOut = false;
      unawaited(_refreshForCurrentSession());
    }
  }

  /// تحديث التسجيل بعد استعادة الجلسة أو تسجيل الدخول.
  Future<void> _refreshForCurrentSession() async {
    if (_disposed ||
        _signingOut ||
        !_notificationsEnabled ||
        !_isAuthenticated()) {
      return;
    }

    // مزامنة آخر FID معروف، إن كان موجودًا.
    final currentId = _notificationService.latestInstallationId;

    if (currentId != null) {
      _enqueueSync(currentId);
    }

    try {
      // يطلب من Firebase إصدار حدث التسجيل بالمعرّف الحالي.
      await _notificationService.refreshRegistrationIfPermitted();
    } catch (error) {
      if (kDebugMode) {
        debugPrint('Failed to refresh Firebase registration: $error');
      }
    }
  }

  /// إضافة عملية المزامنة إلى طابور حتى لا تتداخل الطلبات.
  void _enqueueSync(String installationId) {
    _syncQueue = _syncQueue.then(
      (_) => _syncInstallation(installationId),
    );
  }

  Future<void> _registerAndReplaceInstallation({
    required String installationId,
    required String platform,
  }) async {
    final previousInstallationId = _preferences.getString(
      _registeredInstallationIdKey,
    );

    // أولًا: تسجيل المعرّف الجديد بنجاح.
    await _notificationRepository.registerInstallation(
      installationId: installationId,
      platform: platform,
    );

    // ثانيًا: حذف التسجيل السابق إذا تغيّر FID.
    if (previousInstallationId != null &&
        previousInstallationId != installationId) {
      await _notificationRepository.unregisterInstallation(
        previousInstallationId,
      );
    }

    // ثالثًا: حفظ المعرّف الجديد بعد نجاح العمليتين.
    await _preferences.setString(
      _registeredInstallationIdKey,
      installationId,
    );

    _lastSyncedInstallationId = installationId;
  }

  Future<void> _syncInstallation(String installationId) async {
    if (_disposed ||
        _signingOut ||
        !_notificationsEnabled ||
        !_isAuthenticated()) {
      return;
    }

    if (installationId == _lastSyncedInstallationId) return;

    final platform = _notificationService.supportedPlatform;

    if (platform == null) return;

    try {
      await _registerAndReplaceInstallation(
        installationId: installationId,
        platform: platform,
      );
    } catch (error, stackTrace) {
      if (kDebugMode) {
        debugPrint('Failed to sync notification installation: $error');
        debugPrintStack(stackTrace: stackTrace);
      }
    }
  }

  /// تفعيل الإشعارات وتسجيل الجهاز للمستخدم الحالي.
  ///
  /// يرجع true إذا اكتمل التسجيل على الخادم.
  Future<bool> enableNotifications() async {
    if (!_initialized) {
      throw StateError(
        'NotificationRegistrationService must be initialized first.',
      );
    }

    if (_disposed || _signingOut || !_isAuthenticated()) return false;

    final platform = _notificationService.supportedPlatform;

    if (platform == null) return false;

    await _preferences.setBool(
      _permissionPromptHandledKey,
      true,
    );

    final installationId = await _notificationService
        .requestPermissionAndRegister();

    if (installationId == null) return false;

    // تنفيذ التسجيل داخل طابور المزامنة حتى لا يتداخل مع مزامنة
    // جارية بسبب حدث FID أو استعادة جلسة.
    final completer = Completer<bool>();

    _syncQueue = _syncQueue.then((_) async {
      try {
        if (_disposed || _signingOut || !_isAuthenticated()) {
          completer.complete(false);
          return;
        }

        await _registerAndReplaceInstallation(
          installationId: installationId,
          platform: platform,
        );

        await _preferences.setBool(_enabledKey, true);

        completer.complete(true);
      } catch (error, stackTrace) {
        completer.completeError(error, stackTrace);
      }
    });

    final enabled = await completer.future;

    _signingOut = false;

    return enabled;
  }

  /// حذف ارتباط الجهاز قبل تسجيل خروج المستخدم.
  Future<void> unregisterCurrentInstallation() async {
    _signingOut = true;

    // إعادة تعيين معرّف آخر مزامنة حتى لا تتخطى إعادة المزامنة
    // تسجيل الجهاز إذا فشل تسجيل الخروج لاحقًا.
    _lastSyncedInstallationId = null;

    // انتظار عمليات المزامنة التي بدأت قبل تسجيل الخروج.
    await _syncQueue;

    // قد يختلف المعرّف المحفوظ عن آخر FID معروف إذا فشلت مزامنة سابقة،
    // لذلك نحذف كلا الاحتمالين حتى لا يبقى الجهاز مرتبطًا بالحساب.
    final installationIds = <String>{};

    final storedInstallationId = _preferences.getString(
      _registeredInstallationIdKey,
    );
    if (storedInstallationId != null) {
      installationIds.add(storedInstallationId);
    }

    final latestInstallationId = _notificationService.latestInstallationId;
    if (latestInstallationId != null) {
      installationIds.add(latestInstallationId);
    }

    if (installationIds.isEmpty) return;

    for (final installationId in installationIds) {
      await _notificationRepository.unregisterInstallation(installationId);
    }

    await _preferences.remove(
      _registeredInstallationIdKey,
    );
  }

  /// إعادة المزامنة إذا فشل تسجيل الخروج وبقي المستخدم مسجلًا.
  void resumeAfterSignOutFailure() {
    _signingOut = false;
    _lastSyncedInstallationId = null;

    if (!_notificationsEnabled || !_isAuthenticated()) {
      return;
    }

    final installationId = _notificationService.latestInstallationId;

    if (installationId != null) {
      _enqueueSync(installationId);
    }
  }

  Future<void> dispose() async {
    if (_disposed) return;

    _disposed = true;

    _authInfoListenable.removeListener(
      _handleAuthChanged,
    );

    await _installationSubscription?.cancel();
  }
}
