import 'package:flutter/material.dart';

enum ConversationFilter { all, active, closed }

class ConversationFilters extends StatelessWidget {
  const ConversationFilters({
    super.key,
    required this.selectedFilter,
    required this.onSelected,
  });

  final ConversationFilter selectedFilter;
  final ValueChanged<ConversationFilter> onSelected;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return SizedBox(
      height: 58,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: Row(
          children: [
            _filterChip(
              filter: ConversationFilter.all,
              label: 'الكل',
              key: const ValueKey('conversations-filter-all'),
              colors: colors,
              textTheme: theme.textTheme,
            ),
            const SizedBox(width: 8),
            _filterChip(
              filter: ConversationFilter.active,
              label: 'نشطة',
              key: const ValueKey('conversations-filter-active'),
              colors: colors,
              textTheme: theme.textTheme,
            ),
            const SizedBox(width: 8),
            _filterChip(
              filter: ConversationFilter.closed,
              label: 'مغلقة',
              key: const ValueKey('conversations-filter-closed'),
              colors: colors,
              textTheme: theme.textTheme,
            ),
          ],
        ),
      ),
    );
  }

  Widget _filterChip({
    required ConversationFilter filter,
    required String label,
    required Key key,
    required ColorScheme colors,
    required TextTheme textTheme,
  }) {
    return ChoiceChip(
      key: key,
      label: Text(label),
      selected: selectedFilter == filter,
      onSelected: (_) => onSelected(filter),
      selectedColor: colors.primaryContainer,
      labelStyle: textTheme.labelLarge?.copyWith(
        color: selectedFilter == filter
            ? colors.onPrimaryContainer
            : colors.onSurface,
        fontWeight: FontWeight.w600,
      ),
      showCheckmark: false,
    );
  }
}
