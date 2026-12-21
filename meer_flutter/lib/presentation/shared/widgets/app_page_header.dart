import 'package:flutter/material.dart';

class AppPageHeader extends StatelessWidget {
  const AppPageHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.showBackButton = false,
    this.onBack,
    this.leading,
    this.leadingSpacing = 8,
    this.actions = const [],
    this.actionsSpacing = 8.0,
    this.backgroundColor,
    this.contentPadding,
    this.useSafeArea = true,
    this.titleStyle,
    this.titleMaxLines = 1,
    this.subtitleMaxLines = 1,
    this.subtitleSpacing = 4,
  });

  final String title;
  final String? subtitle;
  final bool showBackButton;
  final VoidCallback? onBack;
  final Widget? leading;
  final double leadingSpacing;
  final List<Widget> actions;
  final double actionsSpacing;
  final Color? backgroundColor;
  final EdgeInsetsGeometry? contentPadding;
  final bool useSafeArea;
  final TextStyle? titleStyle;
  final int? titleMaxLines;
  final int? subtitleMaxLines;
  final double subtitleSpacing;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final foregroundColor = colors.onPrimary;
    final defaultTitleStyle = theme.textTheme.titleLarge?.copyWith(
      color: foregroundColor,
      fontWeight: FontWeight.bold,
    );
    final resolvedTitleStyle =
        (defaultTitleStyle?.merge(titleStyle) ?? titleStyle)?.copyWith(
          color: foregroundColor,
        );

    final content = Padding(
      padding: contentPadding ?? const EdgeInsets.fromLTRB(16, 12, 16, 18),
      child: Row(
        children: [
          if (showBackButton)
            BackButton(
              color: foregroundColor,
              onPressed: onBack,
            ),

          if (leading != null) ...[
            leading!,
            SizedBox(width: leadingSpacing),
          ],

          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  title,
                  maxLines: titleMaxLines,
                  overflow: titleMaxLines == null
                      ? null
                      : TextOverflow.ellipsis,
                  style: resolvedTitleStyle,
                ),
                if (subtitle != null) ...[
                  SizedBox(height: subtitleSpacing),
                  Text(
                    subtitle!,
                    maxLines: subtitleMaxLines,
                    overflow: subtitleMaxLines == null
                        ? null
                        : TextOverflow.ellipsis,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: foregroundColor.withValues(alpha: 0.8),
                    ),
                  ),
                ],
              ],
            ),
          ),

          if (actions.isNotEmpty) ...[
            SizedBox(width: actionsSpacing),
            IconTheme.merge(
              data: IconThemeData(color: foregroundColor),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: actions,
              ),
            ),
          ],
        ],
      ),
    );

    return Container(
      decoration: BoxDecoration(
        color: backgroundColor ?? colors.primary,
        borderRadius: const BorderRadius.only(
          bottomLeft: Radius.circular(20),
          bottomRight: Radius.circular(20),
        ),
      ),
      child: useSafeArea
          ? SafeArea(
              bottom: false,
              child: content,
            )
          : content,
    );
  }
}
