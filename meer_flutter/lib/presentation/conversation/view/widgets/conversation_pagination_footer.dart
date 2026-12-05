import 'package:flutter/material.dart';

class ConversationPaginationFooter extends StatelessWidget {
  const ConversationPaginationFooter({
    super.key,
    required this.isLoading,
    required this.onLoadMore,
    this.emptyState = false,
  });

  final bool isLoading;
  final VoidCallback onLoadMore;
  final bool emptyState;

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return Padding(
        padding: EdgeInsets.symmetric(vertical: emptyState ? 0 : 16),
        child: const Row(
          key: ValueKey('conversations-pagination-spinner'),
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
            SizedBox(width: 10),
            Text('جارٍ تحميل المزيد'),
          ],
        ),
      );
    }

    final button = emptyState
        ? FilledButton.tonalIcon(
            key: const ValueKey('conversations-load-more'),
            onPressed: onLoadMore,
            icon: const Icon(Icons.expand_more),
            label: const Text('تحميل المزيد'),
          )
        : TextButton.icon(
            key: const ValueKey('conversations-load-more'),
            onPressed: onLoadMore,
            icon: const Icon(Icons.expand_more),
            label: const Text('تحميل المزيد'),
          );

    return Padding(
      padding: EdgeInsets.symmetric(vertical: emptyState ? 0 : 8),
      child: Center(child: button),
    );
  }
}
