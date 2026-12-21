import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:meer_client/meer_client.dart';
import 'package:meer_flutter/core/constant/city_info.dart';
import 'package:meer_flutter/presentation/home/bloc/home_bloc.dart';
import 'package:meer_flutter/presentation/shared/widgets/app_page_header.dart';

class HomeHeader extends StatelessWidget {
  const HomeHeader({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return BlocBuilder<HomeBloc, HomeState>(
      builder: (context, state) {
        final bloc = context.read<HomeBloc>();

        return AppPageHeader(
          title: 'مير',
          subtitle: 'سوق الأسر المنتجة',
          // هوية مير.
          leading: Container(
            width: 48,
            height: 48,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: colors.onPrimary,
              borderRadius: BorderRadius.circular(15),
            ),
            child: Image.asset(
              'assets/images/meer_logo.png',
              width: 32,
              height: 32,
              fit: BoxFit.contain,
              semanticLabel: 'شعار مير',
            ),
          ),
          leadingSpacing: 11,
          contentPadding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
          useSafeArea: false,
          titleStyle: const TextStyle(
            fontWeight: FontWeight.w800,
            height: 1.2,
          ),
          titleMaxLines: null,
          subtitleMaxLines: null,
          subtitleSpacing: 3,
          actionsSpacing: 0,
          // اختيار المدينة.
          actions: [
            PopupMenuButton<MeerCity>(
              tooltip: 'تغيير المدينة',
              initialValue: bloc.city,
              onSelected: (city) {
                bloc.add(HomeCityChanged(city));
              },
              itemBuilder: (_) => [
                for (final city in MeerCity.values)
                  PopupMenuItem(
                    value: city,
                    child: Text(city.label),
                  ),
              ],
              child: Container(
                constraints: const BoxConstraints(
                  minHeight: 44,
                  maxWidth: 150,
                ),
                padding: const EdgeInsets.symmetric(
                  horizontal: 11,
                  vertical: 9,
                ),
                decoration: BoxDecoration(
                  color: colors.surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(13),
                  border: Border.all(
                    color: colors.outlineVariant,
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.location_on_outlined,
                      size: 18,
                      color: colors.primary,
                    ),
                    const SizedBox(width: 5),
                    Flexible(
                      child: Text(
                        bloc.city.label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    const SizedBox(width: 3),
                    Icon(
                      Icons.keyboard_arrow_down,
                      size: 20,
                      color: colors.onSurfaceVariant,
                    ),
                  ],
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}
