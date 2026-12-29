import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:meer_client/meer_client.dart';
import 'package:meer_flutter/client.dart';
import 'package:meer_flutter/core/constant/app_route.dart';
import 'package:meer_flutter/core/id/injection.dart';
import 'package:meer_flutter/core/routes/chat_route_arguments.dart';
import 'package:meer_flutter/core/routes/main_screen_route_arguments.dart';
import 'package:meer_flutter/core/routes/order_details_route_arguments.dart';
import 'package:meer_flutter/core/routes/product_details_route_arguments.dart';
import 'package:meer_flutter/core/routes/verify_otp_route_arguments.dart';
import 'package:meer_flutter/presentation/account_edit/bloc/account_edit_bloc.dart';
import 'package:meer_flutter/presentation/account_edit/screen/account_edit_screen.dart';
import 'package:meer_flutter/presentation/auth/login/bloc/login_bloc.dart';
import 'package:meer_flutter/presentation/auth/login/screen/login_screen.dart';
import 'package:meer_flutter/presentation/auth/verify_otp/bloc/verify_otp_bloc.dart';
import 'package:meer_flutter/presentation/auth/verify_otp/screen/verify_otp_screen.dart';
import 'package:meer_flutter/presentation/cart/screen/cart_screen.dart';
import 'package:meer_flutter/presentation/chat/screen/chat_screen.dart';
import 'package:meer_flutter/presentation/checkout/bloc/checkout_bloc.dart';
import 'package:meer_flutter/presentation/checkout/screen/checkout_screen.dart';
import 'package:meer_flutter/presentation/conversation/screen/conversations_screen.dart';
import 'package:meer_flutter/presentation/main/bloc/main_bloc.dart';
import 'package:meer_flutter/presentation/main/screen/main_screen.dart';
import 'package:meer_flutter/presentation/order_details/bloc/order_details_bloc.dart';
import 'package:meer_flutter/presentation/order_details/screen/order_details_screen.dart';
import 'package:meer_flutter/presentation/product_details/bloc/product_details_bloc.dart';
import 'package:meer_flutter/presentation/product_details/screen/product_details_screen.dart';
import 'package:meer_flutter/presentation/product_form/bloc/product_form_bloc.dart';
import 'package:meer_flutter/presentation/product_form/screen/product_form_screen.dart';
import 'package:meer_flutter/presentation/seller_details/bloc/seller_details_bloc.dart';
import 'package:meer_flutter/presentation/seller_details/screen/seller_details_screen.dart';
import 'package:meer_flutter/presentation/seller_orders/bloc/seller_orders_bloc.dart';
import 'package:meer_flutter/presentation/seller_orders/screen/seller_orders_screen.dart';
import 'package:meer_flutter/presentation/seller_products/bloc/seller_products_bloc.dart';
import 'package:meer_flutter/presentation/seller_products/screen/seller_products_screen.dart';
import 'package:meer_flutter/presentation/seller_setup/bloc/seller_setup_bloc.dart';
import 'package:meer_flutter/presentation/seller_setup/screen/seller_setup_screen.dart';
import 'package:meer_flutter/presentation/shared/phone_link/bloc/phone_link_bloc.dart';
import 'package:meer_flutter/repository/image_repository.dart';
import 'package:meer_flutter/repository/product_repository.dart';
import 'package:serverpod_auth_idp_flutter/serverpod_auth_idp_flutter.dart';

class AppRouter {
  static Route<dynamic>? onGenerateRoute(RouteSettings settings) {
    String? finalRouteName = settings.name;

    // تطبيق منطق الـ Middleware عند الدخول للتطبيق

    if (finalRouteName == AppRoute.loginScreen && client.auth.isAuthenticated) {
      finalRouteName = AppRoute.mainScreen;
    } else if (finalRouteName == AppRoute.mainScreen &&
        !client.auth.isAuthenticated) {
      finalRouteName = AppRoute.loginScreen;
    }

    switch (finalRouteName) {
      case AppRoute.loginScreen:
        return MaterialPageRoute(
          builder: (_) => BlocProvider(
            create: (context) => sl<LoginBloc>(),
            child: const LoginScreen(),
          ),
        );
      case AppRoute.verifyOtpScreen:
        final arguments = settings.arguments;
        final phone = arguments is VerifyOtpRouteArguments
            ? arguments.phone
            : arguments as String;
        final codeSentAt = arguments is VerifyOtpRouteArguments
            ? arguments.codeSentAt
            : DateTime.now().toUtc();

        return MaterialPageRoute(
          builder: (_) => BlocProvider(
            create: (context) => sl<VerifyOtpBloc>(),
            child: VerifyOtpScreen(
              phone: phone,
              codeSentAt: codeSentAt,
            ),
          ),
        );
      case AppRoute.mainScreen:
        final rawArguments = settings.arguments;

        final MainScreenRouteArguments arguments;

        if (rawArguments is MainScreenRouteArguments) {
          arguments = rawArguments;
        } else if (rawArguments is int) {
          // دعم الاستدعاءات القديمة التي كانت تمرر رقم الطلب مباشرة.
          arguments = MainScreenRouteArguments(
            initialPage: 2,
            initialOrderId: rawArguments,
          );
        } else {
          arguments = const MainScreenRouteArguments();
        }

        return MaterialPageRoute(
          settings: settings,
          builder: (_) => BlocProvider(
            create: (_) => sl<MainBloc>(),
            child: MainScreen(
              initialPage: arguments.initialPage,
              initialOrderId: arguments.initialOrderId,
            ),
          ),
        );
      case AppRoute.sellerProductsScreen:
        return MaterialPageRoute(
          builder: (_) => BlocProvider(
            create: (_) =>
                sl<SellerProductsBloc>()
                  ..add(const SellerProductsEvent.started()),
            child: const SellerProductsScreen(),
          ),
        );
      case AppRoute.sellerSetupScreen:
        final argument = settings.arguments;

        final profileToEdit = argument is MeerUserProfile ? argument : null;

        final initialCity = argument is MeerCity ? argument : null;

        return MaterialPageRoute<bool?>(
          settings: settings,
          builder: (_) => MultiBlocProvider(
            providers: [
              BlocProvider(
                create: (_) => sl<SellerSetupBloc>(),
              ),
              BlocProvider(
                create: (_) =>
                    sl<PhoneLinkBloc>()..add(const PhoneLinkStarted()),
              ),
            ],
            child: SellerSetupScreen(
              initialProfile: profileToEdit,
              initialCity: initialCity,
            ),
          ),
        );
      case AppRoute.productFormScreen:
        final argument = settings.arguments;
        final productToEdit = argument is Product ? argument : null;

        return MaterialPageRoute<bool?>(
          settings: settings,
          builder: (_) => BlocProvider(
            create: (_) => ProductFormBloc(
              sl<ProductRepository>(),
              sl<ImageRepository>(),
              productToEdit: productToEdit,
            ),
            child: ProductFormScreen(
              productToEdit: productToEdit,
            ),
          ),
        );
      case AppRoute.sellerDetailsScreen:
        final sellerId = settings.arguments as int;

        return MaterialPageRoute(
          settings: settings,
          builder: (_) => BlocProvider(
            create: (_) => sl<SellerDetailsBloc>()
              ..add(
                SellerDetailsEvent.loadRequested(
                  sellerId: sellerId,
                ),
              ),
            child: SellerDetailsScreen(
              sellerId: sellerId,
            ),
          ),
        );

      case AppRoute.productDetailsScreen:
        final argument = settings.arguments;

        if (argument is! ProductDetailsRouteArguments) {
          return null;
        }

        return MaterialPageRoute(
          settings: settings,
          builder: (_) => BlocProvider(
            create: (_) => sl<ProductDetailsBloc>()
              ..add(
                ProductDetailsEvent.ownershipCheckRequested(
                  sellerId: argument.product.sellerId,
                ),
              ),
            child: ProductDetailsScreen(
              product: argument.product,
              sellerName: argument.sellerName,
            ),
          ),
        );

      case AppRoute.cartScreen:
        return MaterialPageRoute(
          settings: settings,
          builder: (_) => const CartScreen(),
        );
      case AppRoute.checkoutScreen:
        return MaterialPageRoute(
          settings: settings,
          builder: (_) => MultiBlocProvider(
            providers: [
              BlocProvider(
                create: (_) => sl<CheckoutBloc>(),
              ),
              BlocProvider(
                create: (_) =>
                    sl<PhoneLinkBloc>()..add(const PhoneLinkStarted()),
              ),
            ],
            child: const CheckoutScreen(),
          ),
        );
      case AppRoute.conversationsScreen:
        return MaterialPageRoute(
          settings: settings,
          builder: (_) => const ConversationsScreen(),
        );
      case AppRoute.chatScreen:
        final arguments = settings.arguments;
        if (arguments is! ChatRouteArguments ||
            arguments.orderId <= 0 ||
            arguments.currentUserProfileId <= 0) {
          return null;
        }

        return MaterialPageRoute(
          settings: settings,
          builder: (_) => ChatScreen(
            orderId: arguments.orderId,
            currentUserProfileId: arguments.currentUserProfileId,
          ),
        );
      case AppRoute.sellerOrdersScreen:
        final orderId = settings.arguments is int
            ? settings.arguments as int
            : null;

        return MaterialPageRoute(
          builder: (_) => BlocProvider(
            create: (_) => sl<SellerOrdersBloc>()
              ..add(
                const SellerOrdersEvent.loadRequested(),
              ),
            child: SellerOrdersScreen(
              initialOrderId: orderId,
            ),
          ),
        );
      case AppRoute.orderDetailsScreen:
        final argument = settings.arguments;

        if (argument is! OrderDetailsRouteArguments || argument.orderId <= 0) {
          return null;
        }

        return MaterialPageRoute(
          settings: settings,
          builder: (_) => BlocProvider(
            create: (_) => sl<OrderDetailsBloc>()
              ..add(
                OrderDetailsEvent.loadRequested(
                  orderId: argument.orderId,
                  isSellerView: argument.isSellerView,
                ),
              ),
            child: OrderDetailsScreen(
              orderId: argument.orderId,
              isSellerView: argument.isSellerView,
            ),
          ),
        );
      case AppRoute.accountEditScreen:
        return MaterialPageRoute<bool?>(
          settings: settings,
          builder: (_) => MultiBlocProvider(
            providers: [
              BlocProvider(
                create: (_) =>
                    sl<AccountEditBloc>()
                      ..add(const AccountEditEvent.started()),
              ),
              BlocProvider(
                create: (_) =>
                    sl<PhoneLinkBloc>()..add(const PhoneLinkStarted()),
              ),
            ],
            child: const AccountEditScreen(),
          ),
        );
      default:
        return null;
    }
  }
}
