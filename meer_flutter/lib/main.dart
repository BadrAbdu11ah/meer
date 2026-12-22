import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:meer_flutter/app_router.dart';
import 'package:meer_flutter/core/constant/app_route.dart';
import 'package:meer_flutter/core/id/injection.dart';
import 'package:meer_flutter/core/routes/app_navigator.dart';
import 'package:meer_flutter/core/routes/app_route_observer.dart';
import 'package:meer_flutter/core/services/app_service.dart';
import 'package:meer_flutter/core/services/auth_state_cleanup_service.dart';
import 'package:meer_flutter/core/services/notification_navigation_service.dart';
import 'package:meer_flutter/core/services/notification_registration_service.dart';
import 'package:meer_flutter/core/services/notification_service.dart';
import 'package:meer_flutter/core/theme/app_theme.dart';
import 'package:meer_flutter/presentation/cart/bloc/cart_bloc.dart';
import 'package:meer_flutter/presentation/favorites/bloc/favorites_bloc.dart';
import 'package:meer_flutter/presentation/search/bloc/search_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'client.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await initialService();
  await initializeClient();
  await initGetIt();

  sl<AuthStateCleanupService>().initialize();

  await sl<NotificationService>().initialize();

  await sl<NotificationRegistrationService>().initialize();

  runApp(
    MultiBlocProvider(
      providers: [
        // BlocProvider(
        //   create: (context) =>
        //       LocalizationBloc()
        //         ..add(LocalizationEvent.loadSavedLocalization()),
        // ),
        BlocProvider(
          create: (_) => sl<CartBloc>(),
        ),
        BlocProvider(create: (context) => sl<SearchBloc>()),
        BlocProvider(
          create: (_) => sl<FavoritesBloc>(),
        ),
      ],
      child: const MyApp(),
    ),
  );

  await sl<NotificationNavigationService>().initialize();
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      navigatorKey: appNavigatorKey,
      debugShowCheckedModeBanner: false,
      title: 'مير',

      // اللغة الافتراضية
      locale: const Locale('ar'),

      // اللغات المدعومة
      supportedLocales: const [
        Locale('ar'),
        // Locale('en'), // أضفها إذا أردت دعم الإنجليزية مستقبلاً
      ],

      // دعم الترجمة في Flutter
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],

      theme: AppTheme.build(Brightness.light),
      darkTheme: AppTheme.build(Brightness.dark),
      themeMode: ThemeMode.system,

      navigatorObservers: [AppRouteObserver()],
      onGenerateRoute: AppRouter.onGenerateRoute,
      initialRoute: AppRoute.loginScreen,
    );
  }
}
