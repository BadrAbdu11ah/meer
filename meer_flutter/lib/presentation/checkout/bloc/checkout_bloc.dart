import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:meer_client/meer_client.dart';
import 'package:meer_flutter/core/services/location_service.dart';
import 'package:meer_flutter/presentation/cart/models/cart_item.dart';
import 'package:meer_flutter/repository/auth_repository.dart';
import 'package:meer_flutter/repository/order_repository.dart';
import 'package:meer_flutter/repository/seller_repository.dart';

part 'checkout_event.dart';
part 'checkout_state.dart';
part 'checkout_setup_handlers.dart';
part 'checkout_phone_handlers.dart';
part 'checkout_submission_handlers.dart';
part 'checkout_bloc.freezed.dart';

class CheckoutBloc extends Bloc<CheckoutEvent, CheckoutState> {
  CheckoutBloc(
    this._orderRepository,
    this._sellerRepository,
    this._locationService,
    this._authRepository, {
    DateTime Function()? now,
  }) : _now = now ?? DateTime.now,
       super(const CheckoutState.initial()) {
    on<CheckoutStarted>(
      (event, emit) => _onStarted(event, emit),
    );
    on<CheckoutLocationRequested>(
      (event, emit) => _onLocationRequested(event, emit),
    );
    on<CheckoutFulfillmentMethodChanged>(
      (event, emit) => _onFulfillmentMethodChanged(event, emit),
    );
    on<CheckoutPhoneCodeRequested>(
      (event, emit) => _onPhoneCodeRequested(event, emit),
    );
    on<CheckoutPhoneVerificationSubmitted>(
      (event, emit) => _onPhoneVerificationSubmitted(event, emit),
    );
    on<CheckoutAddressChanged>(
      (event, emit) => _onAddressChanged(event, emit),
    );
    on<CheckoutSubmitted>(
      (event, emit) => _onSubmitted(event, emit),
    );
  }

  final OrderRepository _orderRepository;
  final SellerRepository _sellerRepository;
  final LocationService _locationService;
  final AuthRepository _authRepository;
  final DateTime Function() _now;

  void _reportUnexpectedError(
    Object error,
    StackTrace stackTrace,
  ) {
    addError(error, stackTrace);
  }
}
