import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:meer_client/meer_client.dart';
import 'package:meer_flutter/presentation/account_edit/bloc/account_edit_bloc.dart';
import 'package:meer_flutter/presentation/account_edit/view/account_edit_view.dart';
import 'package:meer_flutter/presentation/shared/phone_link/bloc/phone_link_bloc.dart';
import 'package:meer_flutter/repository/auth_repository.dart';

/// شاشة تعديل معلومات الحساب — تملك الحقول النصية وربطها بحالة [AccountEditBloc].
class AccountEditScreen extends StatefulWidget {
  const AccountEditScreen({super.key});

  @override
  State<AccountEditScreen> createState() => _AccountEditScreenState();
}

class _AccountEditScreenState extends State<AccountEditScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _addressController = TextEditingController();

  MeerUserProfile? _profile;
  LinkedAuthMethods? _authMethods;
  double? _latitude;
  double? _longitude;
  var _hydrated = false;

  GoogleMergeConfirmationDetails? _pendingGoogleMergeDetails;

  @override
  void dispose() {
    _nameController.dispose();
    _addressController.dispose();
    super.dispose();
  }

  void _hydrate(MeerUserProfile profile) {
    _profile = profile;
    _nameController.text = profile.fullName;
    _addressController.text = profile.address ?? '';
    _latitude = profile.latitude;
    _longitude = profile.longitude;
    _hydrated = true;
  }

  void _submit() {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    FocusScope.of(context).unfocus();

    final address = _addressController.text.trim();
    final hasCoordinates = _latitude != null && _longitude != null;

    context.read<AccountEditBloc>().add(
      AccountEditEvent.saveRequested(
        fullName: _nameController.text,
        address: address.isEmpty ? null : address,
        latitude: hasCoordinates ? _latitude : null,
        longitude: hasCoordinates ? _longitude : null,
      ),
    );
  }

  void _useCurrentLocation() {
    context.read<AccountEditBloc>().add(
      const AccountEditEvent.currentLocationRequested(),
    );
  }

  void _clearLocation() {
    setState(() {
      _latitude = null;
      _longitude = null;
    });
    _addressController.clear();
  }

  void _linkGoogle() {
    context.read<AccountEditBloc>().add(
      const AccountEditEvent.googleLinkRequested(),
    );
  }

  void _showSnackBar(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _confirmGoogleAccountMerge(
    BuildContext screenContext,
    GoogleMergeConfirmationDetails details,
  ) async {
    final confirmed = await showDialog<bool>(
      context: screenContext,
      barrierDismissible: true,
      builder: (dialogContext) => AlertDialog(
        title: const Text('تأكيد دمج الحسابين'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'سيتم الاحتفاظ بالحساب التالي ودمج حسابك الحالي معه:',
              ),
              const SizedBox(height: 12),
              Text(
                details.primaryDisplayName,
                style:
                    Theme.of(
                      dialogContext,
                    ).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
              ),
              const SizedBox(height: 4),
              Text(
                details.primaryIsSeller ? 'حساب بائع' : 'حساب مستخدم',
              ),
              const SizedBox(height: 16),
              Text(
                'ما الذي سيحدث بعد الدمج؟',
                style:
                    Theme.of(
                      dialogContext,
                    ).textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
              ),
              const SizedBox(height: 8),
              const Text(
                '• سيتم الاحتفاظ ببيانات الحساب الأساسي وربط رقم هاتفك به.',
              ),
              const SizedBox(height: 8),
              const Text(
                '• ستُدمج المفضلة من الحسابين مع إزالة المنتجات المكررة.',
              ),
              const SizedBox(height: 8),
              const Text(
                '• ستبقى سلة الحساب الأساسي، وستُحذف سلة حسابك الحالي.',
              ),
              const SizedBox(height: 8),
              const Text(
                '• ستُحذف الطلبات والمحادثات المرتبطة بالحسابين.',
              ),
              const SizedBox(height: 8),
              const Text(
                '• سيُنقل المتجر ومنتجاته من حسابك الحالي عند انطباق شروط الدمج.',
              ),
              const SizedBox(height: 16),
              Text(
                'تنبيه: سيتم حذف حسابك الحالي، وإنهاء جلسته. '
                'بعد نجاح الدمج ستحتاج إلى تسجيل الدخول مجددًا '
                'باستخدام حساب Google الأساسي.',
                style: Theme.of(dialogContext).textTheme.bodyMedium?.copyWith(
                  color: Theme.of(dialogContext).colorScheme.error,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 12),
              const Text(
                'طلب الدمج صالح لمدة خمس دقائق من وقت إنشائه.',
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('إلغاء'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('موافقة ودمج الحسابين'),
          ),
        ],
      ),
    );

    if (!screenContext.mounted) return;

    setState(() {
      _pendingGoogleMergeDetails = null;
    });

    screenContext.read<AccountEditBloc>().add(
      confirmed == true
          ? const AccountEditEvent.googleMergeConfirmationAccepted()
          : const AccountEditEvent.googleMergeConfirmationCancelled(),
    );
  }

  Widget _buildGoogleMergeConfirmationPrompt(
    BuildContext context,
    GoogleMergeConfirmationDetails details,
  ) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.account_circle_outlined,
                    size: 48,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'تم العثور على حساب Google مرتبط بحساب آخر.',
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    details.primaryDisplayName,
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  Text(
                    details.primaryIsSeller ? 'حساب بائع' : 'حساب مستخدم',
                  ),
                  const SizedBox(height: 20),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      onPressed: () => _confirmGoogleAccountMerge(
                        context,
                        details,
                      ),
                      child: const Text('مراجعة دمج الحسابين'),
                    ),
                  ),
                  TextButton(
                    onPressed: () {
                      setState(() {
                        _pendingGoogleMergeDetails = null;
                      });

                      context.read<AccountEditBloc>().add(
                        const AccountEditEvent.googleMergeConfirmationCancelled(),
                      );
                    },
                    child: const Text('إلغاء'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final accountEditBloc = context.read<AccountEditBloc>();

    return Scaffold(
      appBar: AppBar(title: const Text('تعديل معلومات الحساب')),
      body: BlocListener<AccountEditBloc, AccountEditState>(
        bloc: accountEditBloc,
        listenWhen: (previous, current) => previous != current,
        listener: (context, state) {
          state.whenOrNull(
            saved: (_) {
              _showSnackBar('تم حفظ بيانات الحساب.');
              Navigator.of(context).pop(true);
            },
            saveError: _showSnackBar,
            locationFound: (latitude, longitude) {
              setState(() {
                _latitude = latitude;
                _longitude = longitude;
              });
              _showSnackBar('تم تحديد موقعك الحالي.');
            },
            locationError: _showSnackBar,
            googleLinked: (methods) {
              setState(() {
                _authMethods = methods;
              });
              _showSnackBar('تم ربط حساب Google بنجاح.');
            },
            googleLinkCancelled: () {
              _showSnackBar('تم إلغاء اختيار حساب Google.');
            },
            googleLinkError: _showSnackBar,
            googleMergeConfirmationRequired: (details) {
              setState(() {
                _pendingGoogleMergeDetails = details;
              });
            },
          );
        },
        child: _pendingGoogleMergeDetails != null
            ? _buildGoogleMergeConfirmationPrompt(
                context,
                _pendingGoogleMergeDetails!,
              )
            : BlocBuilder<AccountEditBloc, AccountEditState>(
                bloc: accountEditBloc,
                builder: (context, state) {
                  final flags = state.maybeWhen(
                    saving: () => (
                      saving: true,
                      locating: false,
                      linking: false,
                    ),
                    saveError: (_) => (
                      saving: true,
                      locating: false,
                      linking: false,
                    ),
                    locating: () => (
                      saving: false,
                      locating: true,
                      linking: false,
                    ),
                    locationFound: (_, _) => (
                      saving: false,
                      locating: true,
                      linking: false,
                    ),
                    locationError: (_) => (
                      saving: false,
                      locating: true,
                      linking: false,
                    ),
                    linkingGoogle: () => (
                      saving: false,
                      locating: false,
                      linking: true,
                    ),
                    googleLinked: (_) => (
                      saving: false,
                      locating: false,
                      linking: true,
                    ),
                    googleLinkCancelled: () => (
                      saving: false,
                      locating: false,
                      linking: true,
                    ),
                    googleLinkError: (_) => (
                      saving: false,
                      locating: false,
                      linking: true,
                    ),
                    orElse: () => (
                      saving: false,
                      locating: false,
                      linking: false,
                    ),
                  );

                  // حالة الهاتف تُقرأ من PhoneLinkBloc حتى لا تعتمد
                  // واجهة Google على phoneLinked قديم في AccountEditBloc.
                  final phoneLinkState = context.watch<PhoneLinkBloc>().state;
                  final phoneLinked = phoneLinkState.isPhoneLinked;
                  final phoneLinkReady = phoneLinkState.methods != null;

                  return state.maybeWhen(
                    loading: () => const Center(
                      child: CircularProgressIndicator(),
                    ),
                    loadError: (message) => _LoadErrorView(
                      message: message,
                      onRetry: () => context.read<AccountEditBloc>().add(
                        const AccountEditEvent.started(),
                      ),
                    ),
                    googleMergeCompleted: () => const Center(
                      child: CircularProgressIndicator(),
                    ),
                    orElse: () {
                      // حالة ready تحمل أحدث بيانات؛ الحالات العابرة تعود
                      // إليها فورًا لذا نعرض آخر ما خُزّن في الشاشة.
                      final readyData = state.maybeWhen(
                        ready: (profile, methods) => (
                          profile: profile,
                          methods: methods,
                        ),
                        orElse: () => null,
                      );

                      if (readyData != null) {
                        _authMethods = readyData.methods;

                        // الملف الشخصي يُحدَّث دائمًا بأحدث بيانات
                        // واصلة من الـ BLoC؛ تعبئة الحقول تبقى مرة
                        // واحدة فقط حتى لا تضيع تعديلات المستخدم.
                        _profile = readyData.profile;

                        if (!_hydrated) {
                          WidgetsBinding.instance.addPostFrameCallback((_) {
                            if (mounted && !_hydrated) {
                              setState(() => _hydrate(readyData.profile));
                            }
                          });
                        }
                      }

                      final profile = _profile;
                      final authMethods = _authMethods;

                      if (profile == null || authMethods == null) {
                        return const Center(
                          child: CircularProgressIndicator(),
                        );
                      }

                      return AccountEditView(
                        formKey: _formKey,
                        nameController: _nameController,
                        addressController: _addressController,
                        profile: profile,
                        authMethods: authMethods,
                        hasCoordinates: _latitude != null && _longitude != null,
                        isSaving: flags.saving,
                        isLocating: flags.locating,
                        isLinkingGoogle: flags.linking,
                        phoneLinked: phoneLinked,
                        phoneLinkReady: phoneLinkReady,
                        onSave: _submit,
                        onUseCurrentLocation: _useCurrentLocation,
                        onClearLocation: _clearLocation,
                        onLinkGoogle: _linkGoogle,
                      );
                    },
                  );
                },
              ),
      ),
    );
  }
}

class _LoadErrorView extends StatelessWidget {
  const _LoadErrorView({
    required this.message,
    required this.onRetry,
  });

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              message,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            const SizedBox(height: 16),
            FilledButton.tonal(
              onPressed: onRetry,
              child: const Text('إعادة المحاولة'),
            ),
          ],
        ),
      ),
    );
  }
}
