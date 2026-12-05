import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:meer_client/meer_client.dart';
import 'package:meer_flutter/presentation/conversation/bloc/conversations_bloc.dart';
import 'package:meer_flutter/presentation/conversation/view/widgets/conversation_empty_state.dart';
import 'package:meer_flutter/presentation/conversation/view/widgets/conversation_filters.dart';
import 'package:meer_flutter/presentation/conversation/view/widgets/conversation_inline_error.dart';
import 'package:meer_flutter/presentation/conversation/view/widgets/conversation_list_tile.dart';
import 'package:meer_flutter/presentation/conversation/view/widgets/conversation_pagination_footer.dart';

class ConversationsView extends StatefulWidget {
  const ConversationsView({
    super.key,
    required this.state,
    this.onConversationTap,
  });

  final ConversationsLoaded state;
  final ValueChanged<ConversationPresentation>? onConversationTap;

  @override
  State<ConversationsView> createState() => _ConversationsViewState();
}

class _ConversationsViewState extends State<ConversationsView> {
  static const _scrollViewKey = ValueKey('conversations-scroll-view');
  static const _loadMoreThreshold = 220.0;

  final _scrollController = ScrollController();
  var _filter = ConversationFilter.all;
  var _loadMoreRequested = false;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
  }

  @override
  void didUpdateWidget(covariant ConversationsView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!widget.state.isLoadingMore) {
      _loadMoreRequested = false;
    }
  }

  @override
  void dispose() {
    _scrollController
      ..removeListener(_onScroll)
      ..dispose();
    super.dispose();
  }

  void _onScroll() {
    if (!_scrollController.hasClients ||
        _scrollController.position.extentAfter >= _loadMoreThreshold ||
        _filteredConversations.isEmpty) {
      return;
    }
    _requestMore();
  }

  void _requestMore() {
    final state = widget.state;
    if (_loadMoreRequested ||
        !state.hasMore ||
        state.isLoadingMore ||
        state.isRefreshing) {
      return;
    }

    _loadMoreRequested = true;
    context.read<ConversationsBloc>().add(
      const ConversationsEvent.loadMoreRequested(),
    );
  }

  Future<void> _refresh() async {
    final bloc = context.read<ConversationsBloc>();
    final currentState = bloc.state;
    if (currentState is ConversationsLoaded &&
        (currentState.isLoadingMore || currentState.isRefreshing)) {
      return;
    }

    final finished = bloc.stream.firstWhere(
      (state) =>
          state is ConversationsError ||
          (state is ConversationsLoaded && !state.isRefreshing),
    );
    bloc.add(const ConversationsEvent.refreshRequested());
    await finished;
  }

  List<ConversationPresentation> get _filteredConversations {
    return widget.state.conversations.where(_matchesFilter).toList();
  }

  bool _matchesFilter(ConversationPresentation presentation) {
    return switch (_filter) {
      ConversationFilter.all => true,
      ConversationFilter.active => presentation.conversation.status == 'open',
      ConversationFilter.closed => presentation.conversation.status == 'closed',
    };
  }

  @override
  Widget build(BuildContext context) {
    final conversations = _filteredConversations;

    return Column(
      children: [
        ConversationFilters(
          selectedFilter: _filter,
          onSelected: (filter) => setState(() => _filter = filter),
        ),
        if (widget.state.error != null)
          ConversationInlineError(
            message: widget.state.error!,
            onRetry: () {
              context.read<ConversationsBloc>().add(
                const ConversationsEvent.refreshRequested(),
              );
            },
          ),
        Expanded(
          child: conversations.isEmpty
              ? _buildEmptyState()
              : _buildConversationList(conversations),
        ),
      ],
    );
  }

  Widget _buildConversationList(
    List<ConversationPresentation> conversations,
  ) {
    final state = widget.state;
    final showFooter = state.hasMore || state.isLoadingMore;

    return RefreshIndicator(
      onRefresh: _refresh,
      child: ListView.builder(
        key: _scrollViewKey,
        controller: _scrollController,
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
        itemCount: conversations.length + (showFooter ? 1 : 0),
        itemBuilder: (context, index) {
          if (index == conversations.length) {
            return ConversationPaginationFooter(
              isLoading: state.isLoadingMore,
              onLoadMore: _requestMore,
            );
          }

          final conversation = conversations[index];
          return Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: ConversationListTile(
              key: ValueKey(
                'conversation-tile-${conversation.conversation.orderId}',
              ),
              presentation: conversation,
              onTap: widget.onConversationTap == null
                  ? null
                  : () => widget.onConversationTap!(conversation),
            ),
          );
        },
      ),
    );
  }

  Widget _buildEmptyState() {
    final state = widget.state;
    final Widget content;

    if (_filter == ConversationFilter.all && !state.hasMore) {
      content = const ConversationEmptyState(
        icon: Icons.forum_outlined,
        message: 'لا توجد محادثات حتى الآن',
        detail: 'ستظهر محادثات طلباتك هنا.',
      );
    } else if (_filter == ConversationFilter.all) {
      content = ConversationEmptyState(
        icon: Icons.forum_outlined,
        message: 'جارٍ البحث عن محادثات',
        detail: 'حمّل الصفحة التالية للتحقق من بقية المحادثات.',
        action: ConversationPaginationFooter(
          isLoading: state.isLoadingMore,
          onLoadMore: _requestMore,
          emptyState: true,
        ),
      );
    } else if (state.hasMore) {
      content = ConversationEmptyState(
        icon: Icons.filter_alt_outlined,
        message: 'لا توجد محادثات مطابقة في الصفحات المحمّلة',
        detail: 'قد تظهر نتائج في الصفحات التالية.',
        action: ConversationPaginationFooter(
          isLoading: state.isLoadingMore,
          onLoadMore: _requestMore,
          emptyState: true,
        ),
      );
    } else {
      final filterLabel = _filter == ConversationFilter.active
          ? 'نشطة'
          : 'مغلقة';
      content = ConversationEmptyState(
        icon: Icons.filter_alt_off_outlined,
        message: 'لا توجد محادثات $filterLabel',
        detail: 'جرّب اختيار تصنيف آخر.',
      );
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        return RefreshIndicator(
          onRefresh: _refresh,
          child: ListView(
            key: _scrollViewKey,
            controller: _scrollController,
            physics: const AlwaysScrollableScrollPhysics(),
            children: [
              SizedBox(
                height: constraints.maxHeight,
                child: Center(child: content),
              ),
            ],
          ),
        );
      },
    );
  }
}
