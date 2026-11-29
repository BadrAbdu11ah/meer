import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:meer_flutter/app_router.dart';
import 'package:meer_flutter/core/constant/app_route.dart';
import 'package:meer_flutter/core/id/injection.dart';
import 'package:meer_flutter/core/routes/app_navigator.dart';
import 'package:meer_flutter/core/routes/app_route_observer.dart';
import 'package:meer_flutter/core/services/app_service.dart';
import 'package:meer_flutter/core/services/notification_navigation_service.dart';
import 'package:meer_flutter/core/services/notification_registration_service.dart';
import 'package:meer_flutter/core/services/notification_service.dart';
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

ThemeData _buildTheme(Brightness brightness) {
  const brandRed = Color(0xFFD32F2F);

  final isDark = brightness == Brightness.dark;

  final colorScheme =
      ColorScheme.fromSeed(
        seedColor: brandRed,
        brightness: brightness,
      ).copyWith(
        // اللون الأساسي
        primary: brandRed,
        onPrimary: Colors.white,

        // الحاويات والأزرار الثانوية
        primaryContainer: const Color(0xFFB71C1C),
        onPrimaryContainer: Colors.white,

        secondary: brandRed,
        onSecondary: Colors.white,
        secondaryContainer: const Color(0xFFB71C1C),
        onSecondaryContainer: Colors.white,

        tertiary: brandRed,
        onTertiary: Colors.white,
        tertiaryContainer: const Color(0xFFB71C1C),
        onTertiaryContainer: Colors.white,

        // خلفيات محايدة بدل الدرجات الوردية
        surface: isDark ? const Color(0xFF121212) : const Color(0xFFF3F4F6),

        surfaceContainerLowest: isDark ? const Color(0xFF0A0A0A) : Colors.white,

        surfaceContainerLow: isDark
            ? const Color(0xFF1A1A1A)
            : const Color(0xFFF8F8F8),

        surfaceContainer: isDark
            ? const Color(0xFF222222)
            : const Color(0xFFF3F3F3),

        surfaceContainerHigh: isDark
            ? const Color(0xFF2A2A2A)
            : const Color(0xFFEEEEEE),

        surfaceContainerHighest: isDark
            ? const Color(0xFF333333)
            : const Color(0xFFE8E8E8),

        surfaceTint: Colors.transparent,
      );

  return ThemeData(
    useMaterial3: true,
    colorScheme: colorScheme,

    scaffoldBackgroundColor: colorScheme.surface,

    appBarTheme: AppBarTheme(
      backgroundColor: colorScheme.primary,
      foregroundColor: colorScheme.onPrimary,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      centerTitle: false,
      iconTheme: IconThemeData(
        color: colorScheme.onPrimary,
      ),
    ),
  );
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      navigatorKey: appNavigatorKey,
      debugShowCheckedModeBanner: false,
      title: 'مِيْر',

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

      theme: _buildTheme(Brightness.light),
      darkTheme: _buildTheme(Brightness.dark),
      themeMode: ThemeMode.system,

      navigatorObservers: [AppRouteObserver()],
      onGenerateRoute: AppRouter.onGenerateRoute,
      initialRoute: AppRoute.loginScreen,
    );
  }
}
