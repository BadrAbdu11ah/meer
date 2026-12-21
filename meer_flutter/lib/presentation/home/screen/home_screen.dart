import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:meer_client/meer_client.dart';
import 'package:meer_flutter/core/constant/app_route.dart';
import 'package:meer_flutter/core/constant/city_info.dart';
import 'package:meer_flutter/presentation/home/bloc/home_bloc.dart';
import 'package:meer_flutter/presentation/home/screen/widgets/home_header.dart';
import 'package:meer_flutter/presentation/home/view/home_view.dart';
import 'package:meer_flutter/presentation/home/view/widgets/home_error.dart';
import 'package:meer_flutter/presentation/home/view/widgets/home_no_sellers_view.dart';
import 'package:meer_flutter/presentation/shared/widgets/skeletons/product_card_skeleton.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  Future<void> _activateSeller() async {
    final city = context.read<HomeBloc>().city;

    await Navigator.of(context).pushNamed(
      AppRoute.sellerSetupScreen,
      arguments: city,
    );

    if (!mounted) return;

    context.read<HomeBloc>().add(
      const HomeProductsRequested(),
    );
  }

  Future<void> _exploreOtherCities() async {
    final bloc = context.read<HomeBloc>();
    final currentCity = bloc.city;

    final otherCities = MeerCity.values
        .where((city) => city != currentCity)
        .toList();

    final selectedCity = await showModalBottomSheet<MeerCity>(
      context: context,
      builder: (sheetContext) {
        return SafeArea(
          child: ListView(
            shrinkWrap: true,
            padding: const EdgeInsets.symmetric(
              vertical: 16,
            ),
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 8,
                ),
                child: Text(
                  'استكشف المدن الأخرى',
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),

              for (final city in otherCities)
                ListTile(
                  leading: const Icon(
                    Icons.location_city_outlined,
                  ),
                  title: Text(city.label),
                  onTap: () {
                    Navigator.of(sheetContext).pop(city);
                  },
                ),
            ],
          ),
        );
      },
    );

    if (!mounted || selectedCity == null) return;

    bloc.add(HomeCityChanged(selectedCity));
  }

  /// تحديث المنتجات بالسحب إلى الأسفل.
  Future<void> refreshProducts() async {
    final bloc = context.read<HomeBloc>();

    final completed = bloc.stream.firstWhere(
      (state) => state.maybeWhen(
        productsLoaded: (_, _, _, _) => true,
        noSellers: () => true,
        error: (_) => true,
        orElse: () => false,
      ),
    );

    bloc.add(const HomeProductsRequested());

    await completed;
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final theme = Theme.of(context);

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            const HomeHeader(),

            Expanded(
              child: BlocConsumer<HomeBloc, HomeState>(
                listener: (context, state) {
                  state.whenOrNull(
                    error: (message) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            message,
                            style: Theme.of(context).textTheme.bodyMedium
                                ?.copyWith(
                                  color: colors.onErrorContainer,
                                ),
                          ),
                          backgroundColor: colors.errorContainer,
                          duration: const Duration(seconds: 4),
                        ),
                      );
                    },
                  );
                },
                builder: (context, state) {
                  return state.maybeWhen(
                    productsLoaded: (products, hasMore, isLoadingMore, error) {
                      return HomeView(
                        refreshProducts: refreshProducts,
                        currentSellerId: context
                            .read<HomeBloc>()
                            .currentProfileId,
                        theme: theme,
                        colors: colors,
                        products: products,
                        hasMore: hasMore,
                        isLoadingMore: isLoadingMore,
                        error: error,
                        onLoadMore: () {
                          context.read<HomeBloc>().add(
                            const HomeEvent.loadMoreRequested(),
                          );
                        },
                      );
                    },
                    noSellers: () {
                      final city = context.read<HomeBloc>().city;

                      return HomeNoSellersView(
                        cityName: city.label,
                        onActivateSeller: _activateSeller,
                        onExploreCities: _exploreOtherCities,
                      );
                    },
                    error: (message) {
                      return HomeError(
                        colors: colors,
                        message: message,
                      );
                    },
                    orElse: () => ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.all(16),
                      children: const [ProductGridSkeleton()],
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
