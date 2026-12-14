import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:meer_flutter/core/constant/app_route.dart';
import 'package:meer_flutter/presentation/customer_orders/bloc/customer_orders_bloc.dart';
import 'package:meer_flutter/presentation/customer_orders/view/customer_orders_view.dart';
import 'package:meer_flutter/presentation/shared/widgets/app_page_header.dart';

class CustomerOrdersScreen extends StatelessWidget {
  const CustomerOrdersScreen({
    super.key,
    this.initialOrderId,
  });

  final int? initialOrderId;

  Future<void> _refreshOrders(BuildContext context) async {
    final bloc = context.read<CustomerOrdersBloc>();
    if (bloc.isClosed) return;

    final currentState = bloc.state;
    final alreadyRefreshing =
        currentState is CustomerOrdersLoaded && currentState.isRefreshing;

    final completed = bloc.stream
        .firstWhere(
          (state) =>
              state is CustomerOrdersError ||
              (state is CustomerOrdersLoaded && !state.isRefreshing),
        )
        .then<void>((_) {}, onError: (_) {});

    if (!alreadyRefreshing) {
      bloc.add(const CustomerOrdersEvent.refreshRequested());
    }

    await completed;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Column(
        children: [
          AppPageHeader(
            title: '\u0637\u0644\u0628\u0627\u062a\u064a',
            subtitle:
                '\u062a\u0627\u0628\u0639 \u0637\u0644\u0628\u0627\u062a\u0643 \u0648\u062d\u0627\u0644\u0627\u062a\u0647\u0627',
            actions: [
              IconButton(
                key: const ValueKey('customer-orders-conversations'),
                tooltip:
                    '\u0627\u0644\u0645\u062d\u0627\u062f\u062b\u0627\u062a',
                onPressed: () {
                  Navigator.of(context).pushNamed(
                    AppRoute.conversationsScreen,
                  );
                },
                icon: const Icon(Icons.chat_bubble_outline),
              ),
              IconButton(
                tooltip:
                    '\u062a\u062d\u062f\u064a\u062b \u0627\u0644\u0637\u0644\u0628\u0627\u062a',
                onPressed: () {
                  context.read<CustomerOrdersBloc>().add(
                    const CustomerOrdersEvent.refreshRequested(),
                  );
                },
                icon: const Icon(Icons.refresh),
              ),
            ],
          ),
          Expanded(
            child: BlocConsumer<CustomerOrdersBloc, CustomerOrdersState>(
              listenWhen: (previous, current) {
                final previousMessage = switch (previous) {
                  CustomerOrdersLoaded(:final message) => message,
                  _ => null,
                };

                final currentMessage = switch (current) {
                  CustomerOrdersLoaded(:final message) => message,
                  _ => null,
                };

                return currentMessage != null &&
                    currentMessage != previousMessage;
              },
              listener: (context, state) {
                final message = switch (state) {
                  CustomerOrdersLoaded(:final message) => message,
                  _ => null,
                };

                if (message == null) return;

                ScaffoldMessenger.of(context)
                  ..hideCurrentSnackBar()
                  ..showSnackBar(
                    SnackBar(content: Text(message)),
                  );

                context.read<CustomerOrdersBloc>().add(
                  const CustomerOrdersEvent.messageCleared(),
                );
              },
              builder: (context, state) {
                return state.when(
                  initial: () => const Center(
                    child: CircularProgressIndicator(),
                  ),
                  loading: () => const Center(
                    child: CircularProgressIndicator(),
                  ),
                  loaded: (orders, _, _, _) {
                    return CustomerOrdersView(
                      orders: orders,
                      targetOrderId: initialOrderId,
                      onRefreshRequested: () => _refreshOrders(context),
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
                              context.read<CustomerOrdersBloc>().add(
                                const CustomerOrdersEvent.loadRequested(),
                              );
                            },
                            icon: const Icon(Icons.refresh),
                            label: const Text(
                              '\u0625\u0639\u0627\u062f\u0629 \u0627\u0644\u0645\u062d\u0627\u0648\u0644\u0629',
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
