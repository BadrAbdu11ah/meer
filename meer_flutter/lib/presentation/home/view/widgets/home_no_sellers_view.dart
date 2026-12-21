import 'package:flutter/material.dart';
import 'package:meer_flutter/core/theme/app_radius.dart';

class HomeNoSellersView extends StatelessWidget {
  final String cityName;
  final VoidCallback onActivateSeller;
  final VoidCallback onExploreCities;

  const HomeNoSellersView({
    super.key,
    required this.cityName,
    required this.onActivateSeller,
    required this.onExploreCities,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 440),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              Align(
                child: Container(
                  width: 84,
                  height: 84,
                  decoration: BoxDecoration(
                    color: colors.primaryContainer,
                    borderRadius: BorderRadius.circular(AppRadius.xxl),
                  ),
                  child: Icon(
                    Icons.storefront_outlined,
                    size: 42,
                    color: colors.onPrimaryContainer,
                  ),
                ),
              ),

              const SizedBox(height: 24),

              Text(
                'لم ينضم بائعون إلى مير في $cityName بعد!',
                textAlign: TextAlign.center,
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),

              const SizedBox(height: 12),

              Text(
                'كن أول بائع في منطقتك، وابدأ بعرض منتجاتك '
                'ليستفيد منها أهالي مدينتك.',
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyLarge?.copyWith(
                  color: colors.onSurfaceVariant,
                  height: 1.6,
                ),
              ),

              const SizedBox(height: 28),

              FilledButton.icon(
                onPressed: onActivateSeller,
                icon: const Icon(Icons.storefront_outlined),
                label: const Text('فعّل البيع في منطقتك'),
                style: FilledButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 15),
                ),
              ),

              const SizedBox(height: 12),

              OutlinedButton.icon(
                onPressed: onExploreCities,
                icon: const Icon(Icons.explore_outlined),
                label: const Text('استكشف المدن الأخرى'),
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 15),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
