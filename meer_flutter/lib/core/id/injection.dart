import 'package:get_it/get_it.dart';
import 'package:meer_flutter/client.dart';
import 'package:meer_flutter/core/services/app_service.dart';
import 'package:meer_flutter/core/services/auth_state_cleanup_service.dart';
import 'package:meer_flutter/core/services/current_user_profile_store.dart';
import 'package:meer_flutter/core/services/notification_navigation_service.dart';
import 'package:meer_flutter/core/services/notification_registration_service.dart';
import 'package:meer_flutter/core/services/notification_service.dart';
import 'package:meer_flutter/core/services/location_service.dart';
import 'package:meer_flutter/presentation/account/bloc/account_bloc.dart';
import 'package:meer_flutter/presentation/account_edit/bloc/account_edit_bloc.dart';
import 'package:meer_flutter/presentation/auth/login/bloc/login_bloc.dart';
import 'package:meer_flutter/presentation/auth/verify_otp/bloc/verify_otp_bloc.dart';
import 'package:meer_flutter/presentation/cart/bloc/cart_bloc.dart';
import 'package:meer_flutter/presentation/chat/bloc/chat_bloc.dart';
import 'package:meer_flutter/presentation/conversation/bloc/conversations_bloc.dart';
import 'package:meer_flutter/presentation/checkout/bloc/checkout_bloc.dart';
import 'package:meer_flutter/presentation/customer_orders/bloc/customer_orders_bloc.dart';
import 'package:meer_flutter/presentation/favorites/bloc/favorites_bloc.dart';
import 'package:meer_flutter/presentation/home/bloc/home_bloc.dart';
import 'package:meer_flutter/presentation/main/bloc/main_bloc.dart';
import 'package:meer_flutter/presentation/order_details/bloc/order_details_bloc.dart';
import 'package:meer_flutter/presentation/product_details/bloc/product_details_bloc.dart';
import 'package:meer_flutter/presentation/product_form/bloc/product_form_bloc.dart';
import 'package:meer_flutter/presentation/search/bloc/search_bloc.dart';
import 'package:meer_flutter/presentation/seller_details/bloc/seller_details_bloc.dart';
import 'package:meer_flutter/presentation/seller_orders/bloc/seller_orders_bloc.dart';
import 'package:meer_flutter/presentation/seller_products/bloc/seller_products_bloc.dart';
import 'package:meer_flutter/presentation/seller_setup/bloc/seller_setup_bloc.dart';
import 'package:meer_flutter/presentation/shared/phone_link/bloc/phone_link_bloc.dart';
import 'package:meer_flutter/repository/auth_repository.dart';
import 'package:meer_flutter/repository/cart_repository.dart';
import 'package:meer_flutter/repository/chat_repository.dart';
import 'package:meer_flutter/repository/favorites_repository.dart';
import 'package:meer_flutter/repository/image_repository.dart';
import 'package:meer_flutter/repository/local/city_local_repository.dart';
import 'package:meer_flutter/repository/notification_repository.dart';
import 'package:meer_flutter/repository/order_repository.dart';
import 'package:meer_flutter/repository/product_repository.dart';
import 'package:meer_flutter/repository/search_repository.dart';
import 'package:meer_flutter/repository/seller_repository.dart';
import 'package:serverpod_auth_idp_flutter/serverpod_auth_idp_flutter.dart';

final sl = GetIt.instance; // sl تعني Service Locator

Future<void> initGetIt() async {
  // 1. Services (الأدوات الأساسية)
  sl.registerLazySingleton(() => AppService());
  sl.registerLazySingleton<NotificationService>(
    () => NotificationService(),
    dispose: (service) => service.dispose(),
  );
  sl.registerLazySingleton<NotificationNavigationService>(
    () => NotificationNavigationService(
      notificationService: sl<NotificationService>(),
      profileStore: sl<CurrentUserProfileStore>(),
      isAuthenticated: () => client.auth.isAuthenticated,
      authInfoListenable: client.auth.authInfoListenable,
    ),
    dispose: (service) => service.dispose(),
  );
  // 2. Repositories
  sl.registerLazySingleton(() => AuthRepository());
  sl.registerLazySingleton(
    () => NotificationRepository(),
  );
  sl.registerLazySingleton(
    () => ProductRepository(),
  );
  sl.registerLazySingleton(() => CityLocalRepository());
  sl.registerLazySingleton(() => ImageRepository());
  sl.registerLazySingleton(() => LocationService());
  sl.registerLazySingleton(
    () => SearchRepository(sl<CityLocalRepository>()),
  );
  sl.registerLazySingleton(
    () => SellerRepository(),
  );
  sl.registerLazySingleton<CurrentUserProfileStore>(
    () => CurrentUserProfileStore(
      sl<SellerRepository>(),
      client.auth.authInfoListenable,
      () => client.auth.isAuthenticated,
      authenticatedUserId: () => client.auth.authInfo?.authUserId.toString(),
    ),
    dispose: (store) => store.dispose(),
  );
  sl.registerLazySingleton(
    () => OrderRepository(),
  );
  sl.registerLazySingleton(() => CartRepository());
  sl.registerLazySingleton(() => ChatRepository());
  sl.registerLazySingleton(
    () => FavoritesRepository(),
  );

  // // Notification Registration Service
  sl.registerLazySingleton<NotificationRegistrationService>(
    () => NotificationRegistrationService(
      notificationService: sl<NotificationService>(),
      notificationRepository: sl<NotificationRepository>(),
      preferences: AppService().sharedPreferences,
      isAuthenticated: () => client.auth.isAuthenticated,
      authInfoListenable: client.auth.authInfoListenable,
      authenticatedUserId: () => client.auth.authInfo?.authUserId.toString(),
    ),
    dispose: (service) => service.dispose(),
  );

  // 3. Blocs

  // // Auth Blocs
  sl.registerFactory(
    () => LoginBloc(
      sl<AuthRepository>(),
      sl<CurrentUserProfileStore>(),
    ),
  );
  sl.registerFactory(
    () => VerifyOtpBloc(
      sl<AuthRepository>(),
      sl<CurrentUserProfileStore>(),
    ),
  );

  // // Main BloC
  sl.registerFactory(() => MainBloc());

  // // Home BLoC
  sl.registerFactory(
    () => HomeBloc(
      sl<ProductRepository>(),
      sl<CityLocalRepository>(),
      sl<LocationService>(),
      sl<SellerRepository>(),
      sl<CurrentUserProfileStore>(),
    ),
  );

  // // Search BloC
  sl.registerFactory(
    () => SearchBloc(sl<SearchRepository>()),
  );

  // // Seller Products BloC
  sl.registerFactory(
    () => SellerProductsBloc(sl<ProductRepository>()),
  );

  // // Seller Setup BloC
  sl.registerFactory(
    () => SellerSetupBloc(
      sl<SellerRepository>(),
      sl<LocationService>(),
    ),
  );

  // // Product Details Bloc
  sl.registerFactory(
    () => ProductDetailsBloc(
      sl<SellerRepository>(),
    ),
  );

  // // Product Form BloC
  sl.registerFactory<ProductFormBloc>(
    () => ProductFormBloc(
      sl<ProductRepository>(),
      sl<ImageRepository>(),
    ),
  );

  // // Seller Details BloC
  sl.registerFactory(
    () => SellerDetailsBloc(
      sl<SellerRepository>(),
      sl<ProductRepository>(),
    ),
  );

  // // Cart Bloc
  sl.registerLazySingleton<CartBloc>(
    () => CartBloc(
      sl<CartRepository>(),
    ),
  );

  // // Checkout BloC
  sl.registerFactory(
    () => CheckoutBloc(
      sl<OrderRepository>(),
      sl<SellerRepository>(),
      sl<LocationService>(),
    ),
  );

  // // Customer Orders BloC
  sl.registerFactory(
    () => CustomerOrdersBloc(
      sl<OrderRepository>(),
    ),
  );

  sl.registerFactory(
    () => ConversationsBloc(
      sl<ChatRepository>(),
    ),
  );
  sl.registerFactory(
    () => ChatBloc(
      sl<ChatRepository>(),
    ),
  );

  // // Seller Orders BloC
  sl.registerFactory(
    () => SellerOrdersBloc(
      sl<OrderRepository>(),
    ),
  );

  // // Order Details Bloc
  sl.registerFactory(
    () => OrderDetailsBloc(
      sl<OrderRepository>(),
    ),
  );

  // // Account BloC
  sl.registerFactory(
    () => AccountBloc(
      sl<CurrentUserProfileStore>(),
    ),
  );

  // Account Edit BloC
  sl.registerFactory(
    () => AccountEditBloc(
      sl<SellerRepository>(),
      sl<AuthRepository>(),
      sl<LocationService>(),
      sl<CurrentUserProfileStore>(),
    ),
  );

  // Shared Phone Link BLoC
  sl.registerFactory(
    () => PhoneLinkBloc(
      sl<AuthRepository>(),
      sl<CurrentUserProfileStore>(),
    ),
  );

  // // Favorites Bloc
  sl.registerLazySingleton<FavoritesBloc>(
    () => FavoritesBloc(
      sl<FavoritesRepository>(),
    ),
  );

  // // Auth State Cleanup
  sl.registerLazySingleton<AuthStateCleanupService>(
    () => AuthStateCleanupService(
      authInfoListenable: client.auth.authInfoListenable,
      isAuthenticated: () => client.auth.isAuthenticated,
      authenticatedUserId: () => client.auth.authInfo?.authUserId.toString(),
      cartBloc: sl<CartBloc>(),
      favoritesBloc: sl<FavoritesBloc>(),
      profileStore: sl<CurrentUserProfileStore>(),
      onIdentitySwitch: () =>
          sl<NotificationNavigationService>().clearPendingNotification(),
    ),
    dispose: (service) => service.dispose(),
  );
}
