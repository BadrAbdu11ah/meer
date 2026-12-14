import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:meer_flutter/core/constant/app_route.dart';
import 'package:meer_flutter/presentation/seller_orders/bloc/seller_orders_bloc.dart';
import 'package:meer_flutter/presentation/seller_orders/view/seller_orders_view.dart';
import 'package:meer_flutter/presentation/shared/widgets/app_page_header.dart';

class SellerOrdersScreen extends StatefulWidget {
  const SellerOrdersScreen({
    super.key,
    this.initialOrderId,
  });

  final int? initialOrderId;

  @override
  State<SellerOrdersScreen> createState() => _SellerOrdersScreenState();
}

class _SellerOrdersScreenState extends State<SellerOrdersScreen>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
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

    context.read<SellerOrdersBloc>().add(
      const SellerOrdersEvent.resumed(),
    );
  }

  Future<void> _refreshOrders() async {
    final bloc = context.read<SellerOrdersBloc>();
    if (bloc.isClosed) return;

    final currentState = bloc.state;
    final alreadyRefreshing =
        currentState is SellerOrdersLoaded && currentState.isRefreshing;

    final completed = bloc.stream
        .firstWhere(
          (state) =>
              state is SellerOrdersError ||
              (state is SellerOrdersLoaded && !state.isRefreshing),
        )
        .then<void>((_) {}, onError: (_) {});

    if (!alreadyRefreshing) {
      bloc.add(const SellerOrdersEvent.refreshRequested());
    }

    await completed;
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<SellerOrdersBloc, SellerOrdersState>(
      listenWhen: (previous, current) {
        final previousMessage = switch (previous) {
          SellerOrdersLoaded(:final message) => message,
          _ => null,
        };

        final currentMessage = switch (current) {
          SellerOrdersLoaded(:final message) => message,
          _ => null,
        };

        return currentMessage != null && currentMessage != previousMessage;
      },
      listener: (context, state) {
        final message = switch (state) {
          SellerOrdersLoaded(:final message) => message,
          _ => null,
        };

        if (message == null) return;

        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(content: Text(message)),
          );

        context.read<SellerOrdersBloc>().add(
          const SellerOrdersEvent.messageCleared(),
        );
      },
      builder: (context, state) {
        return Scaffold(
          body: Column(
            children: [
              AppPageHeader(
                title: 'الطلبات الواردة',
                subtitle: 'إدارة طلبات عملائك',
                actions: [
                  IconButton(
                    key: const ValueKey('seller-orders-conversations'),
                    tooltip: 'المحادثات',
                    onPressed: () {
                      Navigator.of(context).pushNamed(
                        AppRoute.conversationsScreen,
                      );
                    },
                    icon: const Icon(Icons.chat_bubble_outline),
                  ),
                  IconButton(
                    tooltip: 'تحديث الطلبات',
                    onPressed: () {
                      context.read<SellerOrdersBloc>().add(
                        const SellerOrdersEvent.refreshRequested(),
                      );
                    },
                    icon: const Icon(Icons.refresh),
                  ),
                ],
              ),
              Expanded(
                child: state.when(
                  initial: () => const Center(
                    child: CircularProgressIndicator(),
                  ),
                  loading: () => const Center(
                    child: CircularProgressIndicator(),
                  ),
                  loaded: (orders, updatingIds, _, message) {
                    return SellerOrdersView(
                      orders: orders,
                      targetOrderId: widget.initialOrderId,
                      onRefreshRequested: _refreshOrders,
                    );
                  },
                  error: (message) => Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.error_outline, size: 48),
                          const SizedBox(height: 12),
                          Text(
                            message,
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 16),
                          FilledButton.icon(
                            onPressed: () {
                              context.read<SellerOrdersBloc>().add(
                                const SellerOrdersEvent.loadRequested(),
                              );
                            },
                            icon: const Icon(Icons.refresh),
                            label: const Text('إعادة المحاولة'),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
