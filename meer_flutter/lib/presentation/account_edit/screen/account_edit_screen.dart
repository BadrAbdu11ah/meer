import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:meer_client/meer_client.dart';
import 'package:meer_flutter/presentation/account_edit/bloc/account_edit_bloc.dart';
import 'package:meer_flutter/presentation/account_edit/view/account_edit_view.dart';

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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('تعديل معلومات الحساب')),
      body: BlocConsumer<AccountEditBloc, AccountEditState>(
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
            googleLinkCancelled: () =>
                _showSnackBar('تم إلغاء اختيار حساب Google.'),
            googleLinkError: _showSnackBar,
          );
        },
        builder: (context, state) {
          final flags = state.maybeWhen(
            saving: () => (saving: true, locating: false, linking: false),
            saveError: (_) => (saving: true, locating: false, linking: false),

            locating: () => (saving: false, locating: true, linking: false),
            locationFound: (_, _) => (
              saving: false,
              locating: true,
              linking: false,
            ),
            locationError: (_) =>
                (saving: false, locating: true, linking: false),

            linkingGoogle: () =>
                (saving: false, locating: false, linking: true),
            googleLinked: (_) =>
                (saving: false, locating: false, linking: true),
            googleLinkCancelled: () => (
              saving: false,
              locating: false,
              linking: true,
            ),
            googleLinkError: (_) =>
                (saving: false, locating: false, linking: true),

            orElse: () => (saving: false, locating: false, linking: false),
          );

          return state.maybeWhen(
            loading: () => const Center(child: CircularProgressIndicator()),
            loadError: (message) => _LoadErrorView(
              message: message,
              onRetry: () => context.read<AccountEditBloc>().add(
                const AccountEditEvent.started(),
              ),
            ),
            orElse: () {
              // حالة ready تحمل أحدث بيانات؛ الحالات العابرة تعود
              // إليها فورًا لذا نعرض آخر ما خُزِّن في الشاشة.
              final readyData = state.maybeWhen(
                ready: (profile, methods) =>
                    (profile: profile, methods: methods),
                orElse: () => null,
              );

              if (readyData != null) {
                _authMethods = readyData.methods;

                if (!_hydrated) {
                  final profile = readyData.profile;
                  WidgetsBinding.instance.addPostFrameCallback((_) {
                    if (mounted && !_hydrated) {
                      setState(() => _hydrate(profile));
                    }
                  });
                }
              }

              final profile = _profile;
              final authMethods = _authMethods;

              if (profile == null || authMethods == null) {
                return const Center(child: CircularProgressIndicator());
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
                onSave: _submit,
                onUseCurrentLocation: _useCurrentLocation,
                onClearLocation: _clearLocation,
                onLinkGoogle: _linkGoogle,
              );
            },
          );
        },
      ),
    );
  }
}

class _LoadErrorView extends StatelessWidget {
  const _LoadErrorView({required this.message, required this.onRetry});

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
