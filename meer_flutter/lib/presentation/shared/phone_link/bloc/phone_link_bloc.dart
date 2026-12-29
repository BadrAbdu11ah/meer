import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:meer_client/meer_client.dart';
import 'package:meer_flutter/core/function/saudi_phone.dart';
import 'package:meer_flutter/core/services/current_user_profile_store.dart';
import 'package:meer_flutter/repository/auth_repository.dart';

sealed class PhoneLinkEvent {
  const PhoneLinkEvent();
}

final class PhoneLinkStarted extends PhoneLinkEvent {
  const PhoneLinkStarted();
}

final class PhoneLinkOtpRequested extends PhoneLinkEvent {
  const PhoneLinkOtpRequested(this.phone);

  final String phone;
}

final class PhoneLinkVerificationSubmitted extends PhoneLinkEvent {
  const PhoneLinkVerificationSubmitted(this.code);

  final String code;
}

final class PhoneLinkMergeConfirmationAccepted extends PhoneLinkEvent {
  const PhoneLinkMergeConfirmationAccepted();
}

final class PhoneLinkMergeConfirmationCancelled extends PhoneLinkEvent {
  const PhoneLinkMergeConfirmationCancelled();
}

final class PhoneLinkNoticeDismissed extends PhoneLinkEvent {
  const PhoneLinkNoticeDismissed();
}

enum PhoneLinkPhase {
  initial,
  loading,
  ready,
  sendingOtp,
  verifyingOtp,
  awaitingMergeConfirmation,
  confirmingMerge,
}

enum PhoneLinkNoticeType {
  linked,
  mergeCompleted,
  mergeCompletedUnverified,
  outcomeUnknown,
  cancelled,
  error,
}

class PhoneLinkNotice {
  const PhoneLinkNotice({
    required this.type,
    this.message,
  });

  final PhoneLinkNoticeType type;
  final String? message;
}

class PhoneLinkState {
  const PhoneLinkState({
    this.phase = PhoneLinkPhase.initial,
    this.profile,
    this.methods,
    this.phone,
    this.linkedPhone,
    this.codeSentAt,
    this.mergeDetails,
    this.notice,
  });

  final PhoneLinkPhase phase;
  final MeerUserProfile? profile;
  final LinkedAuthMethods? methods;

  /// الرقم الجاري ربطه.
  final String? phone;

  /// الرقم الذي تأكد ربطه، ويُستخدم عند تعذر تحديث الملف الشخصي.
  final String? linkedPhone;

  /// وقت آخر إرسال ناجح للرمز، ويستخدم لمهلة إعادة الإرسال.
  final DateTime? codeSentAt;

  final PhoneMergeConfirmationDetails? mergeDetails;
  final PhoneLinkNotice? notice;

  bool get isPhoneLinked => methods?.phoneLinked ?? false;

  bool get isCodeSent => codeSentAt != null;

  bool get isBusy =>
      phase == PhoneLinkPhase.loading ||
      phase == PhoneLinkPhase.sendingOtp ||
      phase == PhoneLinkPhase.verifyingOtp ||
      phase == PhoneLinkPhase.confirmingMerge;

  String get displayPhone {
    if (linkedPhone != null && linkedPhone!.isNotEmpty) {
      return linkedPhone!;
    }

    if (profile?.phone.isNotEmpty == true) {
      return profile!.phone;
    }

    return '';
  }

  PhoneLinkState copyWith({
    PhoneLinkPhase? phase,
    MeerUserProfile? profile,
    bool clearProfile = false,
    LinkedAuthMethods? methods,
    bool clearMethods = false,
    String? phone,
    bool clearPhone = false,
    String? linkedPhone,
    bool clearLinkedPhone = false,
    DateTime? codeSentAt,
    bool clearCodeSentAt = false,
    PhoneMergeConfirmationDetails? mergeDetails,
    bool clearMergeDetails = false,
    PhoneLinkNotice? notice,
    bool clearNotice = false,
  }) {
    return PhoneLinkState(
      phase: phase ?? this.phase,
      profile: clearProfile ? null : profile ?? this.profile,
      methods: clearMethods ? null : methods ?? this.methods,
      phone: clearPhone ? null : phone ?? this.phone,
      linkedPhone: clearLinkedPhone ? null : linkedPhone ?? this.linkedPhone,
      codeSentAt: clearCodeSentAt ? null : codeSentAt ?? this.codeSentAt,
      mergeDetails: clearMergeDetails
          ? null
          : mergeDetails ?? this.mergeDetails,
      notice: clearNotice ? null : notice ?? this.notice,
    );
  }
}

class PhoneLinkBloc extends Bloc<PhoneLinkEvent, PhoneLinkState> {
  PhoneLinkBloc(
    this._authRepository,
    this._profileStore, {
    DateTime Function()? now,
  }) : _now = now ?? DateTime.now,
       super(const PhoneLinkState()) {
    on<PhoneLinkStarted>(_onStarted);
    on<PhoneLinkOtpRequested>(_onOtpRequested);
    on<PhoneLinkVerificationSubmitted>(_onVerificationSubmitted);
    on<PhoneLinkMergeConfirmationAccepted>(_onMergeConfirmationAccepted);
    on<PhoneLinkMergeConfirmationCancelled>(_onMergeConfirmationCancelled);
    on<PhoneLinkNoticeDismissed>(_onNoticeDismissed);
  }

  final AuthRepository _authRepository;
  final CurrentUserProfileStore _profileStore;
  final DateTime Function() _now;

  var _operationInProgress = false;

  Future<void> _onStarted(
    PhoneLinkStarted event,
    Emitter<PhoneLinkState> emit,
  ) async {
    if (_operationInProgress) return;

    _operationInProgress = true;
    emit(
      state.copyWith(
        phase: PhoneLinkPhase.loading,
        clearNotice: true,
      ),
    );

    try {
      MeerUserProfile? profile;

      final profileResult = await _profileStore.getOrLoadProfile();

      profileResult.fold(
        (_) {},
        (value) => profile = value,
      );

      final methodsResult = await _authRepository.getLinkedAuthMethods();

      LinkedAuthMethods? methods;
      String? errorMessage;

      methodsResult.fold(
        (failure) => errorMessage = failure.message,
        (value) => methods = value,
      );

      if (errorMessage != null || methods == null) {
        emit(
          PhoneLinkState(
            phase: PhoneLinkPhase.ready,
            profile: profile,
            methods: state.methods,
            notice: PhoneLinkNotice(
              type: PhoneLinkNoticeType.error,
              message: errorMessage ?? 'تعذر تحميل طرق تسجيل الدخول.',
            ),
          ),
        );
        return;
      }

      // استرداد نتيجة دمج هاتف سابقة إذا كانت معلقة.
      if (_authRepository.phoneMergeAuthMethodsRefreshPending) {
        final refreshed = await _authRepository.refreshPhoneMergeAuthMethods();

        if (refreshed != null) {
          methods = refreshed;
          profile = await _refreshProfileQuietly() ?? profile;
        }
      }

      final linked = methods!.phoneLinked;

      emit(
        PhoneLinkState(
          phase: PhoneLinkPhase.ready,
          profile: profile,
          methods: methods,
          linkedPhone: linked ? _nonEmpty(profile?.phone) : null,
        ),
      );
    } catch (error, stackTrace) {
      addError(error, stackTrace);

      emit(
        state.copyWith(
          phase: PhoneLinkPhase.ready,
          notice: const PhoneLinkNotice(
            type: PhoneLinkNoticeType.error,
            message: 'تعذر تحميل بيانات ربط الهاتف.',
          ),
        ),
      );
    } finally {
      _operationInProgress = false;
    }
  }

  Future<void> _onOtpRequested(
    PhoneLinkOtpRequested event,
    Emitter<PhoneLinkState> emit,
  ) async {
    if (_operationInProgress ||
        state.phase != PhoneLinkPhase.ready ||
        state.isPhoneLinked) {
      return;
    }

    final phone = event.phone.trim();

    if (phone.isEmpty) return;

    _operationInProgress = true;

    final samePhone = state.phone == phone;

    emit(
      state.copyWith(
        phase: PhoneLinkPhase.sendingOtp,
        phone: phone,
        clearCodeSentAt: !samePhone,
        clearNotice: true,
      ),
    );

    try {
      final result = await _authRepository.sendOtp(phone: phone);

      result.fold(
        (failure) {
          emit(
            state.copyWith(
              phase: PhoneLinkPhase.ready,
              notice: PhoneLinkNotice(
                type: PhoneLinkNoticeType.error,
                message: failure.message,
              ),
            ),
          );
        },
        (_) {
          emit(
            state.copyWith(
              phase: PhoneLinkPhase.ready,
              codeSentAt: _now().toUtc(),
              clearNotice: true,
            ),
          );
        },
      );
    } catch (error, stackTrace) {
      addError(error, stackTrace);

      emit(
        state.copyWith(
          phase: PhoneLinkPhase.ready,
          notice: const PhoneLinkNotice(
            type: PhoneLinkNoticeType.error,
            message: 'تعذر إرسال رمز التحقق. حاول مرة أخرى.',
          ),
        ),
      );
    } finally {
      _operationInProgress = false;
    }
  }

  Future<void> _onVerificationSubmitted(
    PhoneLinkVerificationSubmitted event,
    Emitter<PhoneLinkState> emit,
  ) async {
    final current = state;

    if (_operationInProgress ||
        current.phase != PhoneLinkPhase.ready ||
        current.isPhoneLinked ||
        !current.isCodeSent ||
        current.phone == null) {
      return;
    }

    _operationInProgress = true;

    emit(
      current.copyWith(
        phase: PhoneLinkPhase.verifyingOtp,
        clearNotice: true,
      ),
    );

    try {
      final result = await _authRepository.verifyPhoneLinkOtp(
        phone: current.phone!.trim(),
        code: event.code.trim(),
      );

      switch (result) {
        case PhoneLinkLinked(methods: final methods):
          await _publishLinked(
            emit,
            methods: methods,
            fallbackPhone: current.phone,
            noticeType: PhoneLinkNoticeType.linked,
          );

        case PhoneLinkMergeConfirmationRequired(details: final details):
          emit(
            state.copyWith(
              phase: PhoneLinkPhase.awaitingMergeConfirmation,
              mergeDetails: details,
              clearNotice: true,
            ),
          );

        case PhoneLinkMergeCompleted(methods: final methods):
          await _publishLinked(
            emit,
            methods: methods,
            fallbackPhone: current.phone,
            noticeType: PhoneLinkNoticeType.mergeCompleted,
          );

        case PhoneLinkFailed(failure: final failure):
          _emitError(emit, failure.message);

        case PhoneLinkMergeCompletedUnverified():
          await _resolveMergeOutcome(
            emit,
            optimisticMethods: true,
            targetPhone: current.phone,
          );

        case PhoneLinkOutcomeUnknown():
          await _resolveMergeOutcome(
            emit,
            optimisticMethods: false,
            targetPhone: current.phone,
          );
      }
    } catch (error, stackTrace) {
      addError(error, stackTrace);

      _emitError(
        emit,
        'تعذر إتمام ربط رقم الهاتف. حاول مرة أخرى.',
      );
    } finally {
      _operationInProgress = false;
    }
  }

  Future<void> _onMergeConfirmationAccepted(
    PhoneLinkMergeConfirmationAccepted event,
    Emitter<PhoneLinkState> emit,
  ) async {
    if (_operationInProgress ||
        state.phase != PhoneLinkPhase.awaitingMergeConfirmation) {
      return;
    }

    _operationInProgress = true;

    final targetPhone = state.phone;

    emit(
      state.copyWith(
        phase: PhoneLinkPhase.confirmingMerge,
        clearNotice: true,
      ),
    );

    try {
      final result = await _authRepository.confirmPhoneAccountMerge();

      switch (result) {
        case PhoneLinkMergeCompleted(methods: final methods):
          await _publishLinked(
            emit,
            methods: methods,
            fallbackPhone: targetPhone,
            noticeType: PhoneLinkNoticeType.mergeCompleted,
          );

        case PhoneLinkMergeCompletedUnverified():
          await _resolveMergeOutcome(
            emit,
            optimisticMethods: true,
            targetPhone: targetPhone,
          );

        case PhoneLinkOutcomeUnknown():
          await _resolveMergeOutcome(
            emit,
            optimisticMethods: false,
            targetPhone: targetPhone,
          );

        case PhoneLinkFailed(failure: final failure):
          _emitError(emit, failure.message, clearMerge: true);

        case PhoneLinkLinked():
        case PhoneLinkMergeConfirmationRequired():
          _emitError(
            emit,
            'تعذر إتمام طلب دمج الحسابين.',
            clearMerge: true,
          );
      }
    } catch (error, stackTrace) {
      addError(error, stackTrace);

      _emitError(
        emit,
        'تعذر إتمام دمج الحسابين. حاول مرة أخرى.',
        clearMerge: true,
      );
    } finally {
      _operationInProgress = false;
    }
  }

  Future<void> _onMergeConfirmationCancelled(
    PhoneLinkMergeConfirmationCancelled event,
    Emitter<PhoneLinkState> emit,
  ) async {
    if (_operationInProgress ||
        state.phase != PhoneLinkPhase.awaitingMergeConfirmation) {
      return;
    }

    _authRepository.cancelPhoneAccountMerge();

    emit(
      state.copyWith(
        phase: PhoneLinkPhase.ready,
        clearPhone: true,
        clearCodeSentAt: true,
        clearMergeDetails: true,
        notice: const PhoneLinkNotice(
          type: PhoneLinkNoticeType.cancelled,
        ),
      ),
    );
  }

  Future<void> _publishLinked(
    Emitter<PhoneLinkState> emit, {
    required LinkedAuthMethods methods,
    required String? fallbackPhone,
    required PhoneLinkNoticeType noticeType,
  }) async {
    final refreshedProfile = await _refreshProfileQuietly();
    final profile = refreshedProfile ?? state.profile;

    emit(
      state.copyWith(
        phase: PhoneLinkPhase.ready,
        profile: profile,
        methods: methods,
        linkedPhone: _resolveLinkedPhone(
          targetPhone: fallbackPhone,
          refreshedProfile: refreshedProfile,
        ),
        clearPhone: true,
        clearCodeSentAt: true,
        clearMergeDetails: true,
        notice: PhoneLinkNotice(type: noticeType),
      ),
    );
  }

  Future<void> _resolveMergeOutcome(
    Emitter<PhoneLinkState> emit, {
    required bool optimisticMethods,
    required String? targetPhone,
  }) async {
    LinkedAuthMethods? optimistic;

    if (optimisticMethods) {
      optimistic = LinkedAuthMethods(
        phoneLinked: true,
        googleLinked: state.methods?.googleLinked ?? true,
      );
    }

    LinkedAuthMethods? refreshedMethods;

    try {
      refreshedMethods = await _authRepository.refreshPhoneMergeAuthMethods();
    } catch (error, stackTrace) {
      addError(error, stackTrace);
    }

    if (refreshedMethods?.phoneLinked == true) {
      await _publishLinked(
        emit,
        methods: refreshedMethods!,
        fallbackPhone: targetPhone,
        noticeType: PhoneLinkNoticeType.mergeCompleted,
      );
      return;
    }

    if (optimisticMethods && optimistic != null) {
      final refreshedProfile = await _refreshProfileQuietly();

      emit(
        state.copyWith(
          phase: PhoneLinkPhase.ready,
          profile: refreshedProfile ?? state.profile,
          methods: optimistic,
          linkedPhone: _resolveLinkedPhone(
            targetPhone: targetPhone,
            refreshedProfile: refreshedProfile,
          ),
          clearPhone: true,
          clearCodeSentAt: true,
          clearMergeDetails: true,
          notice: const PhoneLinkNotice(
            type: PhoneLinkNoticeType.mergeCompletedUnverified,
          ),
        ),
      );
      return;
    }

    emit(
      state.copyWith(
        phase: PhoneLinkPhase.ready,
        clearMergeDetails: true,
        notice: const PhoneLinkNotice(
          type: PhoneLinkNoticeType.outcomeUnknown,
        ),
      ),
    );
  }

  void _emitError(
    Emitter<PhoneLinkState> emit,
    String message, {
    bool clearMerge = false,
  }) {
    emit(
      state.copyWith(
        phase: PhoneLinkPhase.ready,
        clearMergeDetails: clearMerge,
        clearPhone: clearMerge,
        clearCodeSentAt: clearMerge,
        notice: PhoneLinkNotice(
          type: PhoneLinkNoticeType.error,
          message: message,
        ),
      ),
    );
  }

  Future<MeerUserProfile?> _refreshProfileQuietly() async {
    try {
      final result = await _profileStore.refreshProfile();

      return await result.fold(
        (_) => null,
        (profile) => profile,
      );
    } catch (error, stackTrace) {
      addError(error, stackTrace);
      return null;
    }
  }

  /// يحدد الرقم المرتبط المعروض: الرقم المستهدف الذي أكّده الخادم هو
  /// المرجع، ويُعرض بالصيغة الموحدة `9665XXXXXXXX` المعتمدة في المشروع.
  /// لا يُعتمد رقم الملف الشخصي إلا إذا طابق الهدف بعد التطبيع؛ رقم
  /// قديم أو مختلف في الملف لا يُعرض أبدًا على أنه الرقم المرتبط.
  String? _resolveLinkedPhone({
    required String? targetPhone,
    required MeerUserProfile? refreshedProfile,
  }) {
    final target = canonicalSaudiPhone(targetPhone ?? '');
    final refreshed = _nonEmpty(refreshedProfile?.phone);

    if (target != null) {
      if (refreshed != null && canonicalSaudiPhone(refreshed) == target) {
        return canonicalSaudiPhone(refreshed);
      }

      return target;
    }

    return refreshed ?? _nonEmpty(targetPhone) ?? state.linkedPhone;
  }

  String? _nonEmpty(String? value) {
    if (value == null || value.trim().isEmpty) return null;
    return value.trim();
  }

  void _onNoticeDismissed(
    PhoneLinkNoticeDismissed event,
    Emitter<PhoneLinkState> emit,
  ) {
    emit(state.copyWith(clearNotice: true));
  }
}
