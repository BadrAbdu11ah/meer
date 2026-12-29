import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:meer_client/meer_client.dart';
import 'package:meer_flutter/core/constant/app_route.dart';
import 'package:meer_flutter/presentation/seller_setup/bloc/seller_setup_bloc.dart';
import 'package:meer_flutter/presentation/seller_setup/view/seller_setup_view.dart';
import 'package:meer_flutter/presentation/shared/phone_link/bloc/phone_link_bloc.dart';

class SellerSetupScreen extends StatefulWidget {
  const SellerSetupScreen({
    super.key,
    this.initialProfile,
    this.initialCity,
  });

  /// عند تمريره تعمل الشاشة في وضع تعديل بيانات الأسرة الحالية.
  final MeerUserProfile? initialProfile;
  final MeerCity? initialCity;

  bool get isEditing => initialProfile != null;

  @override
  State<SellerSetupScreen> createState() => _SellerSetupScreenState();
}

class _SellerSetupScreenState extends State<SellerSetupScreen> {
  final _formKey = GlobalKey<FormState>();

  final _storeNameController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _addressController = TextEditingController();
  final _districtController = TextEditingController();
  MeerCity _city = MeerCity.madinah;
  final _latitudeController = TextEditingController();
  final _longitudeController = TextEditingController();
  bool _offersDelivery = false;

  final _deliveryFeeController = TextEditingController(text: '0');

  @override
  void initState() {
    super.initState();

    final profile = widget.initialProfile;

    _city = profile?.storeCity ?? widget.initialCity ?? MeerCity.madinah;

    if (profile != null) {
      _storeNameController.text = profile.storeName ?? '';
      _descriptionController.text = profile.storeDescription ?? '';
      _addressController.text = profile.storeAddress ?? '';
      _districtController.text = profile.storeDistrict ?? '';
      _latitudeController.text = profile.storeLatitude?.toString() ?? '';
      _longitudeController.text = profile.storeLongitude?.toString() ?? '';
      _offersDelivery = profile.offersDelivery;
      _deliveryFeeController.text = profile.deliveryFee.toString();
    }

    // BlocListener لا يُستدعى للحالة الابتدائية، لذا نزامن
    // حالة PhoneLinkBloc الحالية فور فتح الشاشة.
    _syncPhoneLinkStatus();
  }

  /// يمرر الحالة الحالية لـ PhoneLinkBloc إلى SellerSetupBloc.
  ///
  /// ready=false يعني أن LinkedAuthMethods لم تُحمّل بعد أو فشل
  /// تحميلها، وبالتالي حالة التوثيق غير مؤكدة وتمنع التفعيل.
  void _syncPhoneLinkStatus() {
    final phoneLinkState = context.read<PhoneLinkBloc>().state;

    context.read<SellerSetupBloc>().add(
      SellerSetupEvent.phoneLinkStatusChanged(
        ready: phoneLinkState.methods != null,
        phoneLinked: phoneLinkState.isPhoneLinked,
      ),
    );
  }

  @override
  void dispose() {
    _storeNameController.dispose();
    _descriptionController.dispose();
    _addressController.dispose();
    _districtController.dispose();
    _latitudeController.dispose();
    _longitudeController.dispose();
    _deliveryFeeController.dispose();
    super.dispose();
  }

  void _submit() {
    if (!(_formKey.currentState?.validate() ?? false)) {
      return;
    }

    FocusScope.of(context).unfocus();

    context.read<SellerSetupBloc>().add(
      SellerSetupEvent.submitted(
        storeName: _storeNameController.text.trim(),
        storeDescription: _descriptionController.text.trim().isEmpty
            ? null
            : _descriptionController.text.trim(),
        storeAddress: _addressController.text.trim(),
        city: _city,
        district: _districtController.text.trim().isEmpty
            ? null
            : _districtController.text.trim(),
        latitude: double.parse(_latitudeController.text.trim()),
        longitude: double.parse(_longitudeController.text.trim()),
        offersDelivery: _offersDelivery,
        deliveryFee: _offersDelivery
            ? double.parse(_deliveryFeeController.text.trim())
            : 0,
        isEditing: widget.isEditing,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.isEditing ? 'تعديل بيانات الأسرة' : 'إعداد المتجر',
          style: Theme.of(context).textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      body: BlocListener<PhoneLinkBloc, PhoneLinkState>(
        // كل تغيير في PhoneLinkBloc (ربط ناجح، دمج، فشل تحميل)
        // يُزامَن فورًا مع SellerSetupBloc.
        listener: (context, phoneLinkState) => _syncPhoneLinkStatus(),
        child: BlocConsumer<SellerSetupBloc, SellerSetupState>(
          listener: (context, state) {
            state.whenOrNull(
              locationFound: (latitude, longitude) {
                _latitudeController.text = latitude.toStringAsFixed(6);
                _longitudeController.text = longitude.toStringAsFixed(6);
              },
              failure: (message) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(message),
                    backgroundColor: colors.error,
                  ),
                );
              },
              success: (profile) {
                if (widget.isEditing) {
                  // وضع التعديل: نرجع لشاشة الحساب.
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('تم حفظ بيانات الأسرة.'),
                    ),
                  );
                  Navigator.pop(context, true);
                  return;
                }

                Navigator.pushReplacementNamed(
                  context,
                  AppRoute.sellerProductsScreen,
                );
              },
            );
          },
          builder: (context, state) {
            final isSubmitting = state.maybeWhen(
              submitting: () => true,
              orElse: () => false,
            );

            final isLocating = state.maybeWhen(
              locating: () => true,
              orElse: () => false,
            );

            // التفعيل الأول يتطلب هاتفًا مرتبطًا بهوية مصادقة
            // موثقة؛ methods == null يعني أن الحالة غير مؤكدة.
            // في وضع التعديل لا تشترط البوابة لأن الخادم يقبل
            // الحفظ بصيغة profile.phone.
            final phoneLinkState = context.watch<PhoneLinkBloc>().state;
            final isPhoneLinked =
                widget.isEditing ||
                (phoneLinkState.methods != null &&
                    phoneLinkState.isPhoneLinked);

            return SellerSetupView(
              formKey: _formKey,
              storeNameController: _storeNameController,
              descriptionController: _descriptionController,
              addressController: _addressController,
              districtController: _districtController,
              city: _city,
              onCityChanged: (city) => setState(() => _city = city),
              latitudeController: _latitudeController,
              longitudeController: _longitudeController,
              offersDelivery: _offersDelivery,
              deliveryFeeController: _deliveryFeeController,
              onOffersDeliveryChanged: (value) {
                setState(() => _offersDelivery = value);
              },
              isSubmitting: isSubmitting,
              isEditing: widget.isEditing,
              isLocating: isLocating,
              phoneRequirementMet: isPhoneLinked,
              onUseCurrentLocation: () {
                context.read<SellerSetupBloc>().add(
                  const SellerSetupEvent.locationRequested(),
                );
              },
              onSubmit: _submit,
            );
          },
        ),
      ),
    );
  }
}
