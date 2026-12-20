import 'package:aqdy/features/notifications/domain/entities/notification_item.dart';
import 'package:aqdy/features/notifications/presentation/cubit/notifications_cubit.dart';
import 'package:aqdy/features/notifications/presentation/cubit/notifications_state.dart';
import 'package:aqdy/features/notifications/presentation/widgets/notification_item.dart';
import 'package:aqdy/shared/widgets/app_filter_chip.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Notifications screen shell: feed list, mark read, mark all read, client-side
/// type filter chips.
///
/// The cubit and repository are injected by the composition root via `getIt`.
/// Chat navigation happens through [onOpenChat] (never by importing chat
/// feature code).
class NotificationsPage extends StatelessWidget {
  const NotificationsPage({
    super.key,
    required this.onOpenChat,
  });

  /// Called when a notification is tapped: marks it read and opens the chat.
  final void Function(String chatId) onOpenChat;

  @override
  Widget build(BuildContext context) {
    return BlocProvider.value(
      value: context.read<NotificationsCubit>(),
      child: _NotificationsView(onOpenChat: onOpenChat),
    );
  }
}

/// The view that reads the cubit and builds the UI.
class _NotificationsView extends StatelessWidget {
  const _NotificationsView({required this.onOpenChat});

  final void Function(String chatId) onOpenChat;

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<NotificationsCubit, NotificationsState>(
      builder: (context, state) {
        final cubit = context.read<NotificationsCubit>();

        return Scaffold(
          appBar: AppBar(
            title: const Text('Notifications'),
            centerTitle: false,
            actions: [
              if (state is! NotificationsLoading)
                TextButton(
                  onPressed: state is NotificationsLoaded &&
                          state.unreadCount > 0
                      ? cubit.markAllRead
                      : null,
                  child: const Text('Mark all read'),
                ),
            ],
          ),
          body: _buildBody(context, cubit, state),
        );
      },
    );
  }

  Widget _buildBody(
      BuildContext context, NotificationsCubit cubit, NotificationsState state) {
    if (state is NotificationsLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (state is NotificationsError) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.error_outline, size: 48),
            const SizedBox(height: 16),
            Text(state.message),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: cubit.refresh,
              child: const Text('Try again'),
            ),
          ],
        ),
      );
    }

    if (state is NotificationsInitial) {
      WidgetsBinding.instance.addPostFrameCallback((_) => cubit.load());
      return const Center(child: CircularProgressIndicator());
    }

    NotificationFilter filter;
    List<NotificationItem> items;
    switch (state) {
      case NotificationsLoaded():
        filter = state.filter;
        items = state.page.items;
        break;
      case NotificationsReadSaved():
        filter = NotificationFilter.all;
        items = state.page.items;
        break;
      default:
        throw Exception('Unexpected state: ${state.runtimeType}');
    }

    if (items.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.notifications_none, size: 48),
            const SizedBox(height: 16),
            const Text('No notifications'),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: cubit.refresh,
      child: ListView.builder(
        itemCount: items.length + 1,
        itemBuilder: (context, index) {
          if (index == 0) {
            return _FilterChips(cubit: cubit, currentFilter: filter);
          }
          final item = items[index - 1];
          return NotificationItemCard(
            item: item,
            onTap: () {
              cubit.markRead(item.notificationId);
              onOpenChat(item.chatId);
            },
          );
        },
      ),
    );
  }
}

/// Client-side filter chips: All / Analyses / Reminders.
class _FilterChips extends StatelessWidget {
  const _FilterChips({
    required this.cubit,
    required this.currentFilter,
  });

  final NotificationsCubit cubit;
  final NotificationFilter currentFilter;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(16, 12, 16, 8),
      child: Row(
        children: [
          _chip(context, 'All', NotificationFilter.all,
              currentFilter == NotificationFilter.all),
          const SizedBox(width: 8),
          _chip(context, 'Analyses', NotificationFilter.analyses,
              currentFilter == NotificationFilter.analyses),
          const SizedBox(width: 8),
          _chip(context, 'Reminders', NotificationFilter.reminders,
              currentFilter == NotificationFilter.reminders),
        ],
      ),
    );
  }

  Widget _chip(BuildContext context, String label, NotificationFilter filter,
      bool selected) {
    return AppFilterChip(
      label: label,
      selected: selected,
      onSelected: (_) => cubit.setFilter(filter),
    );
  }
}
