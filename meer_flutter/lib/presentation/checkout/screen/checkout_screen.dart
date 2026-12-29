import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:meer_flutter/presentation/cart/bloc/cart_bloc.dart';
import 'package:meer_flutter/presentation/checkout/bloc/checkout_bloc.dart';
import 'package:meer_flutter/presentation/checkout/screen/widgets/checkout_empty_cart_view.dart';
import 'package:meer_flutter/presentation/checkout/screen/widgets/checkout_failure_view.dart';
import 'package:meer_flutter/presentation/checkout/screen/widgets/checkout_loading_view.dart';
import 'package:meer_flutter/presentation/checkout/screen/widgets/checkout_submit_bar.dart';
import 'package:meer_flutter/presentation/checkout/screen/widgets/checkout_success_view.dart';
import 'package:meer_flutter/presentation/checkout/view/checkout_view.dart';
import 'package:meer_flutter/presentation/shared/phone_link/bloc/phone_link_bloc.dart';
import 'package:meer_flutter/presentation/shared/widgets/app_page_header.dart';

class CheckoutScreen extends StatefulWidget {
  const CheckoutScreen({super.key});

  @override
  State<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends State<CheckoutScreen> {
  final _formKey = GlobalKey<FormState>();
  final _addressController = TextEditingController();

  CheckoutReady? _lastReadyState;

  @override
  void initState() {
    super.initState();

    final cartItems = context.read<CartBloc>().state.items;

    if (cartItems.isNotEmpty) {
      final sellerId = cartItems.first.product.sellerId;

      context.read<CheckoutBloc>().add(
        CheckoutEvent.started(sellerId: sellerId),
      );
    }

    // BlocListener لا يُستدعى للحالة الابتدائية، لذا نزامن
    // حالة PhoneLinkBloc الحالية فور فتح الشاشة.
    _syncPhoneLinkStatus();
  }

  @override
  void dispose() {
    _addressController.dispose();
    super.dispose();
  }

  /// يمرر الحالة الحالية لـ PhoneLinkBloc إلى CheckoutBloc.
  ///
  /// ready=false يعني أن LinkedAuthMethods لم تُحمّل بعد أو فشل
  /// تحميلها، وبالتالي حالة التوثيق غير مؤكدة.
  void _syncPhoneLinkStatus() {
    final phoneLinkState = context.read<PhoneLinkBloc>().state;

    context.read<CheckoutBloc>().add(
      CheckoutEvent.phoneLinkStatusChanged(
        ready: phoneLinkState.methods != null,
        phoneLinked: phoneLinkState.isPhoneLinked,
      ),
    );
  }

  // --------------------------------------------------
  // Checkout actions
  // --------------------------------------------------

  void _submitOrder() {
    final currentState = context.read<CheckoutBloc>().state;

    final readyState = currentState is CheckoutReady
        ? currentState
        : _lastReadyState;

    if (readyState == null) return;

    if (!(_formKey.currentState?.validate() ?? false)) {
      return;
    }

    final cartItems = context.read<CartBloc>().state.items;

    if (cartItems.isEmpty) return;

    final isDelivery = readyState.fulfillmentMethod == 'delivery';

    context.read<CheckoutBloc>().add(
      CheckoutEvent.submitted(
        items: cartItems,
        deliveryAddress: isDelivery ? _addressController.text.trim() : null,
        latitude: isDelivery ? readyState.latitude : null,
        longitude: isDelivery ? readyState.longitude : null,
      ),
    );
  }

  void _changeFulfillmentMethod(String method) {
    context.read<CheckoutBloc>().add(
      CheckoutEvent.fulfillmentMethodChanged(method: method),
    );
  }

  void _onAddressChanged(String address) {
    context.read<CheckoutBloc>().add(
      CheckoutEvent.addressChanged(address: address),
    );
  }

  void _requestCurrentLocation() {
    context.read<CheckoutBloc>().add(
      const CheckoutEvent.locationRequested(),
    );
  }

  // --------------------------------------------------
  // Bloc listener
  // --------------------------------------------------

  void _onCheckoutStateChanged(
    BuildContext context,
    CheckoutState state,
  ) {
    if (state is CheckoutReady) {
      _lastReadyState = state;

      // إذا وصلت مزامنة الهاتف قبل جاهزية Checkout (أو فشلت
      // لأنها لم تكن ready بعد)، أعد إرسال الحالة الحالية الآن.
      // CheckoutBloc يتجاهل القيم المكررة فلاเกิด حلقة.
      _syncPhoneLinkStatus();

      if (state.address != null && _addressController.text.isEmpty) {
        _addressController.text = state.address!;
      }

      final message = state.errorMessage;

      if (message != null) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(
              content: Text(message),
              backgroundColor: Theme.of(context).colorScheme.error,
            ),
          );
      }
    }

    if (state is CheckoutSuccess) {
      context.read<CartBloc>().add(
        const CartEvent.cleared(),
      );
    }
  }

  // --------------------------------------------------
  // Build
  // --------------------------------------------------

  @override
  Widget build(BuildContext context) {
    return BlocListener<PhoneLinkBloc, PhoneLinkState>(
      // كل تغيير في PhoneLinkBloc (ربط ناجح، دمج، فشل تحميل)
      // يُزامَن فورًا مع CheckoutBloc.
      listener: (context, phoneLinkState) => _syncPhoneLinkStatus(),
      child: BlocConsumer<CheckoutBloc, CheckoutState>(
        listener: _onCheckoutStateChanged,
        builder: (context, state) {
          if (state is CheckoutSuccess) {
            return CheckoutSuccessView(
              order: state.order,
              onBack: () => Navigator.of(context).pop(),
            );
          }

          return BlocBuilder<CartBloc, CartState>(
            builder: (context, cartState) {
              if (cartState.isEmpty) {
                return const CheckoutEmptyCartView();
              }

              if (state is CheckoutInitial) {
                return const CheckoutLoadingView();
              }

              if (state is CheckoutFailure) {
                return CheckoutFailureView(
                  message: state.message,
                  onBack: () => Navigator.of(context).pop(),
                );
              }

              final readyState = state is CheckoutReady
                  ? state
                  : _lastReadyState;

              if (readyState == null) {
                return const CheckoutLoadingView();
              }

              final isSubmitting = state is CheckoutSubmitting;
              final isLocating = state is CheckoutLocating;

              return Scaffold(
                body: Column(
                  children: [
                    AppPageHeader(
                      title: 'إتمام الطلب',
                      subtitle: 'راجع التفاصيل وأكمل طلبك',
                      showBackButton: Navigator.of(context).canPop(),
                      onBack: () {
                        Navigator.of(context).maybePop();
                      },
                    ),
                    Expanded(
                      child: CheckoutView(
                        items: cartState.items,
                        sellerName: cartState.items.first.sellerName,
                        addressController: _addressController,
                        formKey: _formKey,
                        fulfillmentMethod: readyState.fulfillmentMethod,
                        sellerOffersDelivery: readyState.sellerOffersDelivery,
                        sellerDeliveryFee: readyState.sellerDeliveryFee,
                        onFulfillmentMethodChanged: _changeFulfillmentMethod,
                        hasLocation:
                            readyState.latitude != null &&
                            readyState.longitude != null,
                        isLocating: isLocating,
                        onUseCurrentLocation: _requestCurrentLocation,
                        onAddressChanged: _onAddressChanged,
                        isSubmitting: isSubmitting,
                      ),
                    ),
                  ],
                ),
                bottomNavigationBar: CheckoutSubmitBar(
                  isSubmitting: isSubmitting,
                  // التأكيد ممنوع حتى تؤكد PhoneLinkBloc أن الهاتف
                  // مرتبط فعلًا؛ الحماية نفسها مكررة داخل CheckoutBloc.
                  isEnabled:
                      readyState.phoneLinkReady && readyState.isPhoneLinked,
                  onSubmit: _submitOrder,
                ),
              );
            },
          );
        },
      ),
    );
  }
}
