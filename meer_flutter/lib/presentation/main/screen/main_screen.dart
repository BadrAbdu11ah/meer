import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:meer_flutter/core/constant/app_route.dart';

import 'package:meer_flutter/core/id/injection.dart';
import 'package:meer_flutter/core/services/notification_registration_service.dart';
import 'package:meer_flutter/core/theme/app_radius.dart';
import 'package:meer_flutter/presentation/account/bloc/account_bloc.dart';
import 'package:meer_flutter/presentation/account/screen/account_screen.dart';
import 'package:meer_flutter/presentation/cart/bloc/cart_bloc.dart';
import 'package:meer_flutter/presentation/customer_orders/bloc/customer_orders_bloc.dart';
import 'package:meer_flutter/presentation/customer_orders/screen/customer_orders_screen.dart';
import 'package:meer_flutter/presentation/favorites/bloc/favorites_bloc.dart';
import 'package:meer_flutter/presentation/favorites/screen/favorites_screen.dart';
import 'package:meer_flutter/presentation/home/bloc/home_bloc.dart';
import 'package:meer_flutter/presentation/home/screen/home_screen.dart';
import 'package:meer_flutter/presentation/main/bloc/main_bloc.dart';
import 'package:meer_flutter/presentation/main/logic/select_main_tab.dart';
import 'package:meer_flutter/presentation/main/view/main_bottom_app_bar.dart';

class MainScreen extends StatefulWidget {
  const MainScreen({
    super.key,
    this.initialPage,
    this.initialOrderId,
  });

  final int? initialPage;
  final int? initialOrderId;

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> with WidgetsBindingObserver {
  HomeBloc? _homeBloc;
  // الاحتفاظ بعناصر الصفحات التي أُنشئت بالفعل.
  final Map<int, Widget> _pageCache = {};

  CustomerOrdersBloc? _customerOrdersBloc;

  DateTime? _lastBackPressedAt;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);

    final pageToOpen =
        widget.initialPage ?? (widget.initialOrderId != null ? 2 : null);

    if (pageToOpen != null) {
      selectMainTab(context, page: pageToOpen);
    }

    context.read<CartBloc>().add(
      const CartEvent.loadRequested(),
    );

    context.read<FavoritesBloc>().add(
      const FavoritesEvent.loadRequested(),
    );

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;

      unawaited(
        sl<NotificationRegistrationService>().handleAfterLogin(),
      );
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed || !mounted) return;
    final isCurrentRoute = ModalRoute.of(context)?.isCurrent ?? true;
    if (!isCurrentRoute) return;
    if (context.read<MainBloc>().state.currentPage != 2) return;

    _customerOrdersBloc?.add(const CustomerOrdersEvent.resumed());
  }

  /// يفتح تبويب الرئيسية من خارج شريط التنقل السفلي،
  /// مع نفس سلوك شريط التنقل: تحديث منتجات الرئيسية ثم التبديل للصفحة 0.
  void _handleExploreProducts() {
    selectMainTab(context, page: 0, homeBloc: _homeBloc);
  }

  void _handleBackPressed(bool didPop) {
    if (didPop) return;

    final now = DateTime.now();

    final shouldExit =
        _lastBackPressedAt != null &&
        now.difference(_lastBackPressedAt!) <= const Duration(seconds: 2);

    if (shouldExit) {
      SystemNavigator.pop();
      return;
    }

    _lastBackPressedAt = now;

    Fluttertoast.showToast(
      msg: 'إذا تريد الخروج اضغط زر الرجوع مرة أخرى',
      toastLength: Toast.LENGTH_SHORT,
      gravity: ToastGravity.BOTTOM,
      timeInSecForIosWeb: 2,
    );
  }

  // إنشاء الصفحة عند أول زيارة فقط.
  Widget _createPage(int index) {
    switch (index) {
      case 0:
        return BlocProvider<HomeBloc>(
          key: const ValueKey('main-home-page'),
          create: (_) {
            final bloc = sl<HomeBloc>();
            _homeBloc = bloc;

            bloc.add(const HomeStarted());

            return bloc;
          },
          child: const HomeScreen(),
        );

      case 1:
        return const FavoritesScreen(
          key: ValueKey('favorites-page'),
        );

      case 2:
        return BlocProvider<CustomerOrdersBloc>(
          key: const ValueKey('customer-orders-page'),
          create: (_) {
            final bloc = sl<CustomerOrdersBloc>();
            _customerOrdersBloc = bloc;

            bloc.add(
              const CustomerOrdersEvent.loadRequested(),
            );

            return bloc;
          },
          child: CustomerOrdersScreen(
            initialOrderId: widget.initialOrderId,
            onExploreProducts: _handleExploreProducts,
          ),
        );

      case 3:
        return BlocProvider<AccountBloc>(
          key: const ValueKey('account-page'),
          create: (_) => sl<AccountBloc>()
            ..add(
              const AccountEvent.loadRequested(),
            ),
          child: const AccountScreen(),
        );

      default:
        return const SizedBox.shrink();
    }
  }

  // إنشاء العناصر التي زارها المستخدم فقط.
  List<Widget> _buildPages(Set<int> visitedPages) {
    return List<Widget>.generate(
      MainBloc.pageCount,
      (index) {
        if (!visitedPages.contains(index)) {
          return SizedBox.shrink(
            key: ValueKey('unvisited-page-$index'),
          );
        }

        // استخدام عنصر الصفحة نفسه بعد أول إنشائه.
        return _pageCache.putIfAbsent(
          index,
          () => _createPage(index),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return BlocConsumer<MainBloc, MainState>(
      listenWhen: (previous, current) =>
          previous.currentPage != current.currentPage,
      listener: (context, state) {
        if (state.currentPage == 2) {
          _customerOrdersBloc?.add(const CustomerOrdersEvent.activated());
        } else {
          _customerOrdersBloc?.add(const CustomerOrdersEvent.deactivated());
        }
      },
      builder: (context, state) {
        return PopScope<Object?>(
          canPop: false,
          onPopInvokedWithResult: (didPop, result) {
            _handleBackPressed(didPop);
          },
          child: Scaffold(
            extendBody: true,
            floatingActionButton: BlocBuilder<CartBloc, CartState>(
              builder: (context, cartState) {
                return FloatingActionButton(
                  tooltip: 'السلة',
                  backgroundColor: Colors.white,
                  foregroundColor: colors.primary,
                  onPressed: () {
                    Navigator.of(context).pushNamed(AppRoute.cartScreen);
                  },
                  shape: const CircleBorder(),
                  child: Stack(
                    clipBehavior: Clip.none,
                    alignment: Alignment.center,
                    children: [
                      const Icon(Icons.shopping_cart_outlined),

                      if (cartState.totalItems > 0)
                        PositionedDirectional(
                          top: -10,
                          end: -12,
                          child: Container(
                            constraints: const BoxConstraints(
                              minWidth: 21,
                              minHeight: 21,
                            ),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 5,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: colors.primary,
                              borderRadius: BorderRadius.circular(AppRadius.xl),
                            ),
                            child: Text(
                              cartState.totalItems > 99
                                  ? '99+'
                                  : '${cartState.totalItems}',
                              textAlign: TextAlign.center,
                              style: Theme.of(context).textTheme.bodyMedium
                                  ?.copyWith(
                                    color: colors.onPrimary,
                                    fontSize: 11,
                                    fontWeight: FontWeight.bold,
                                  ),
                            ),
                          ),
                        ),
                    ],
                  ),
                );
              },
            ),
            floatingActionButtonLocation:
                FloatingActionButtonLocation.centerDocked,
            bottomNavigationBar: MainBottomAppBar(
              currentPage: state.currentPage,
              onTap: (index) {
                selectMainTab(context, page: index, homeBloc: _homeBloc);
              },
            ),
            body: IndexedStack(
              index: state.currentPage,
              children: _buildPages(state.visitedPages),
            ),
          ),
        );
      },
    );
  }
}
