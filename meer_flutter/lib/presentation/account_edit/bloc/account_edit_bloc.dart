import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:meer_client/meer_client.dart';
import 'package:meer_flutter/core/services/current_user_profile_store.dart';
import 'package:meer_flutter/core/services/location_service.dart';
import 'package:meer_flutter/repository/auth_repository.dart';
import 'package:meer_flutter/repository/seller_repository.dart';

part 'account_edit_event.dart';
part 'account_edit_state.dart';
part 'account_edit_bloc.freezed.dart';

class AccountEditBloc extends Bloc<AccountEditEvent, AccountEditState> {
  AccountEditBloc(
    this._sellerRepository,
    this._authRepository,
    this._locationService,
    this._profileStore,
  ) : super(const AccountEditState.loading()) {
    on<_AccountEditStarted>(_onStarted);
    on<_AccountEditSaveRequested>(_onSaveRequested);
    on<_AccountEditCurrentLocationRequested>(_onCurrentLocationRequested);
    on<_AccountEditGoogleLinkRequested>(_onGoogleLinkRequested);
    on<_AccountEditGoogleMergeConfirmationAccepted>(
      _onGoogleMergeConfirmationAccepted,
    );
    on<_AccountEditGoogleMergeConfirmationCancelled>(
      _onGoogleMergeConfirmationCancelled,
    );
  }

  final SellerRepository _sellerRepository;
  final AuthRepository _authRepository;
  final LocationService _locationService;
  final CurrentUserProfileStore _profileStore;

  MeerUserProfile? _profile;
  LinkedAuthMethods? _authMethods;

  // يمنع تداخل العمليات المختلفة.
  var _operationInProgress = false;

  AccountEditState _ready() {
    final profile = _profile;
    final authMethods = _authMethods;

    if (profile == null || authMethods == null) {
      return const AccountEditState.loading();
    }

    return AccountEditState.ready(
      profile: profile,
      authMethods: authMethods,
    );
  }

  /// يرسل الحالة العابرة، ثم يتيح معالجة تحديث الواجهة قبل العودة إلى ready.
  Future<void> _emitTransientThenReady(
    Emitter<AccountEditState> emit,
    AccountEditState transient,
  ) async {
    // إرسال حالة النجاح أو الخطأ أولًا حتى تستقبلها الشاشة.
    emit(transient);

    // إتاحة فرصة لمعالجة الحالة العابرة.
    await Future<void>.delayed(Duration.zero);

    if (emit.isDone) return;

    // مهم: تحرير القفل قبل إصدار ready.
    // وصول ready يعني أن استقبال عملية جديدة أصبح مسموحًا.
    _operationInProgress = false;

    emit(_ready());
  }

  Future<void> _onStarted(
    _AccountEditStarted event,
    Emitter<AccountEditState> emit,
  ) async {
    emit(const AccountEditState.loading());

    final profileResult = await _profileStore.getOrLoadProfile();

    late final MeerUserProfile profile;

    final hasProfile = profileResult.fold(
      (failure) {
        emit(AccountEditState.loadError(failure.message));
        return false;
      },
      (value) {
        profile = value;
        return true;
      },
    );

    if (!hasProfile) return;

    final methodsResult = await _authRepository.getLinkedAuthMethods();

    late final LinkedAuthMethods methods;
    String? loadErrorMessage;

    methodsResult.fold(
      (failure) => loadErrorMessage = failure.message,
      (value) => methods = value,
    );

    if (loadErrorMessage != null) {
      emit(AccountEditState.loadError(loadErrorMessage!));
      return;
    }

    _profile = profile;

    // استرداد نتيجة دمج هاتف سابقة أصبح مسؤولية PhoneLinkBloc؛
    // هنا نكتفي بتحميل طرق المصادقة كما هي.
    _authMethods = methods;

    emit(_ready());
  }

  Future<void> _onSaveRequested(
    _AccountEditSaveRequested event,
    Emitter<AccountEditState> emit,
  ) async {
    if (_operationInProgress || _profile == null) return;

    _operationInProgress = true;

    try {
      emit(const AccountEditState.saving());

      final result = await _sellerRepository.updateMyAccountProfile(
        fullName: event.fullName,
        address: event.address,
        latitude: event.latitude,
        longitude: event.longitude,
      );

      Future<void>? transition;

      result.fold(
        (failure) {
          transition = _emitTransientThenReady(
            emit,
            AccountEditState.saveError(failure.message),
          );
        },
        (updated) {
          _profileStore.setProfile(updated);
          _profile = updated;

          emit(AccountEditState.saved(updated));
        },
      );

      await transition;
    } catch (error, stackTrace) {
      addError(error, stackTrace);

      await _emitTransientThenReady(
        emit,
        const AccountEditState.saveError(
          'تعذر حفظ بيانات الحساب. حاول مرة أخرى.',
        ),
      );
    } finally {
      _operationInProgress = false;
    }
  }

  Future<void> _onCurrentLocationRequested(
    _AccountEditCurrentLocationRequested event,
    Emitter<AccountEditState> emit,
  ) async {
    if (_operationInProgress || _profile == null) return;

    _operationInProgress = true;

    try {
      emit(const AccountEditState.locating());

      final coordinates = await _locationService.currentCoordinates();

      if (coordinates == null) {
        await _emitTransientThenReady(
          emit,
          const AccountEditState.locationError(
            'تعذر تحديد موقعك. تأكد من تفعيل الموقع والسماح للتطبيق بالوصول إليه.',
          ),
        );

        return;
      }

      await _emitTransientThenReady(
        emit,
        AccountEditState.locationFound(
          latitude: coordinates.latitude,
          longitude: coordinates.longitude,
        ),
      );
    } catch (error, stackTrace) {
      addError(error, stackTrace);

      await _emitTransientThenReady(
        emit,
        const AccountEditState.locationError(
          'تعذر تحديد موقعك. حاول مرة أخرى.',
        ),
      );
    } finally {
      _operationInProgress = false;
    }
  }

  Future<void> _onGoogleLinkRequested(
    _AccountEditGoogleLinkRequested event,
    Emitter<AccountEditState> emit,
  ) async {
    if (_operationInProgress || _authMethods == null) return;

    _operationInProgress = true;

    try {
      emit(const AccountEditState.linkingGoogle());

      final result = await _authRepository.linkGoogleAccount();

      switch (result) {
        case GoogleLinkSucceeded(methods: final methods):
          _authMethods = methods;

          await _emitTransientThenReady(
            emit,
            AccountEditState.googleLinked(methods),
          );

        case GoogleLinkMergeConfirmationRequired(details: final details):
          // نبقي الحالة حتى يوافق المستخدم أو يلغي طلب الدمج.
          emit(AccountEditState.googleMergeConfirmationRequired(details));

        case GoogleLinkMerged():
          await _emitTransientThenReady(
            emit,
            const AccountEditState.googleMergeCompleted(),
          );

        case GoogleLinkCancelled():
          await _emitTransientThenReady(
            emit,
            const AccountEditState.googleLinkCancelled(),
          );

        case GoogleLinkFailed(failure: final failure):
          await _emitTransientThenReady(
            emit,
            AccountEditState.googleLinkError(failure.message),
          );
      }
    } catch (error, stackTrace) {
      addError(error, stackTrace);

      await _emitTransientThenReady(
        emit,
        const AccountEditState.googleLinkError(
          'تعذر ربط حساب Google. حاول مرة أخرى.',
        ),
      );
    } finally {
      _operationInProgress = false;
    }
  }

  Future<void> _onGoogleMergeConfirmationAccepted(
    _AccountEditGoogleMergeConfirmationAccepted event,
    Emitter<AccountEditState> emit,
  ) async {
    if (_operationInProgress) return;

    _operationInProgress = true;

    try {
      emit(const AccountEditState.linkingGoogle());

      final result = await _authRepository.confirmGoogleAccountMerge();

      switch (result) {
        case GoogleLinkMerged():
          // جلسة الحساب الثانوي حُذفت محليًا.
          // AuthStateCleanupService مسؤول عن تنظيف بيانات المستخدم
          // والتنقل إلى شاشة تسجيل الدخول.
          emit(const AccountEditState.googleMergeCompleted());

        case GoogleLinkFailed(failure: final failure):
          await _emitTransientThenReady(
            emit,
            AccountEditState.googleLinkError(failure.message),
          );

        case GoogleLinkSucceeded(methods: final methods):
          _authMethods = methods;

          await _emitTransientThenReady(
            emit,
            AccountEditState.googleLinked(methods),
          );

        case GoogleLinkCancelled():
          await _emitTransientThenReady(
            emit,
            const AccountEditState.googleLinkCancelled(),
          );

        case GoogleLinkMergeConfirmationRequired():
          await _emitTransientThenReady(
            emit,
            const AccountEditState.googleLinkError(
              'تعذر إتمام طلب دمج الحسابين.',
            ),
          );
      }
    } catch (error, stackTrace) {
      addError(error, stackTrace);

      await _emitTransientThenReady(
        emit,
        const AccountEditState.googleLinkError(
          'تعذر إتمام دمج الحسابين. حاول مرة أخرى.',
        ),
      );
    } finally {
      _operationInProgress = false;
    }
  }

  Future<void> _onGoogleMergeConfirmationCancelled(
    _AccountEditGoogleMergeConfirmationCancelled event,
    Emitter<AccountEditState> emit,
  ) async {
    if (_operationInProgress) return;

    _authRepository.cancelGoogleAccountMerge();

    await _emitTransientThenReady(
      emit,
      const AccountEditState.googleLinkCancelled(),
    );
  }
}
