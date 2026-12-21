import 'package:flutter/material.dart';

/// Semantic colors for order statuses, shared by every order status badge.
///
/// Order-state colors are intentionally decoupled from the brand [ColorScheme]
/// so a status keeps the same meaning on every screen and in both
/// [Brightness.light] and [Brightness.dark] themes.
///
/// Use [OrderStatusColors.of] to read the active instance and
/// [OrderStatusColors.forStatus] to resolve a status string to a color.
class OrderStatusColors extends ThemeExtension<OrderStatusColors> {
  const OrderStatusColors({
    required this.pending,
    required this.preparing,
    required this.ready,
    required this.delivering,
    required this.completed,
    required this.cancelled,
    required this.unknown,
  });

  /// Order placed, awaiting family acceptance.
  final Color pending;

  /// Family is preparing the order.
  final Color preparing;

  /// Order is ready for pickup or dispatch.
  final Color ready;

  /// Order is out for delivery. Uses dedicated dark/light red shades with
  /// sufficient contrast instead of the brand primary.
  final Color delivering;

  /// Order fulfilled successfully.
  final Color completed;

  /// Order cancelled. Neutral grey so the brand red stays reserved for
  /// primary and destructive actions.
  final Color cancelled;

  /// Safe neutral fallback for unrecognized status values.
  final Color unknown;

  /// Resolves an order status string to its semantic color.
  Color forStatus(String status) {
    return switch (status) {
      'pending' => pending,
      'preparing' => preparing,
      'ready' => ready,
      'delivering' => delivering,
      'completed' => completed,
      'cancelled' => cancelled,
      _ => unknown,
    };
  }

  /// Returns the [OrderStatusColors] registered on the current theme. When no
  /// extension is registered, falls back to the variant matching the theme's
  /// brightness so badges stay readable in both modes.
  static OrderStatusColors of(BuildContext context) {
    final theme = Theme.of(context);
    return theme.extension<OrderStatusColors>() ??
        (theme.brightness == Brightness.dark
            ? OrderStatusColors.dark(theme.colorScheme)
            : OrderStatusColors.light(theme.colorScheme));
  }

  factory OrderStatusColors.light(ColorScheme colors) {
    return OrderStatusColors(
      // Darkened shades keep badge text readable (>= 4.5:1) on the light
      // card surface behind the 12% tinted badge background.
      pending: const Color(0xFF8A5A00),
      preparing: const Color(0xFF0D47A1),
      ready: const Color(0xFF00695C),
      delivering: const Color(0xFFB71C1C),
      completed: const Color(0xFF1B5E20),
      cancelled: const Color(0xFF616161),
      unknown: colors.onSurfaceVariant,
    );
  }

  factory OrderStatusColors.dark(ColorScheme colors) {
    return OrderStatusColors(
      pending: const Color(0xFFFFD54F),
      preparing: const Color(0xFF64B5F6),
      ready: const Color(0xFF4DB6AC),
      delivering: const Color(0xFFFF5252),
      completed: const Color(0xFF66BB6A),
      cancelled: const Color(0xFFBDBDBD),
      unknown: colors.onSurfaceVariant,
    );
  }

  @override
  OrderStatusColors copyWith({
    Color? pending,
    Color? preparing,
    Color? ready,
    Color? delivering,
    Color? completed,
    Color? cancelled,
    Color? unknown,
  }) {
    return OrderStatusColors(
      pending: pending ?? this.pending,
      preparing: preparing ?? this.preparing,
      ready: ready ?? this.ready,
      delivering: delivering ?? this.delivering,
      completed: completed ?? this.completed,
      cancelled: cancelled ?? this.cancelled,
      unknown: unknown ?? this.unknown,
    );
  }

  @override
  OrderStatusColors lerp(
    covariant OrderStatusColors? other,
    double t,
  ) {
    if (other == null) return this;
    return OrderStatusColors(
      pending: Color.lerp(pending, other.pending, t)!,
      preparing: Color.lerp(preparing, other.preparing, t)!,
      ready: Color.lerp(ready, other.ready, t)!,
      delivering: Color.lerp(delivering, other.delivering, t)!,
      completed: Color.lerp(completed, other.completed, t)!,
      cancelled: Color.lerp(cancelled, other.cancelled, t)!,
      unknown: Color.lerp(unknown, other.unknown, t)!,
    );
  }
}
