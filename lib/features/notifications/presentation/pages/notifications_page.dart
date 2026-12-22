import 'dart:async';

import 'package:aqdy/features/notifications/domain/entities/notification_item.dart';
import 'package:aqdy/features/notifications/domain/notifications_failure.dart';
import 'package:aqdy/features/notifications/l10n/generated/notifications_l10n_extension.dart';
import 'package:aqdy/features/notifications/presentation/cubit/notifications_cubit.dart';
import 'package:aqdy/features/notifications/presentation/cubit/notifications_state.dart';
import 'package:aqdy/features/notifications/presentation/widgets/notification_item.dart';
import 'package:aqdy/features/notifications/presentation/widgets/notifications_error_text.dart';
import 'package:aqdy/shared/widgets/app_filter_chip.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

/// Notifications screen shell: feed list, mark read, mark all read, client-side
/// type filter chips and cursor pagination.
///
/// The shell header owns the screen title. The cubit and repository are
/// injected by the composition root via `getIt`. Chat navigation happens
/// through [onOpenChat] (never by importing chat feature code).
class NotificationsPage extends StatelessWidget {
  const NotificationsPage({super.key, required this.onOpenChat, this.now});

  /// Called when a notification is tapped: marks it read and opens the chat.
  final void Function(String chatId) onOpenChat;

  /// Fixed clock for tests; the device clock when null.
  final DateTime? now;

  @override
  Widget build(BuildContext context) {
    return _NotificationsView(onOpenChat: onOpenChat, now: now);
  }
}

/// The view that reads the cubit and builds the UI.
class _NotificationsView extends StatelessWidget {
  const _NotificationsView({required this.onOpenChat, this.now});

  final void Function(String chatId) onOpenChat;
  final DateTime? now;

  @override
  Widget build(BuildContext context) {
    final l10n = context.notificationsL10n;

    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      body: BlocConsumer<NotificationsCubit, NotificationsState>(
        listenWhen: (previous, current) =>
            current is NotificationsError &&
            current.page != null &&
            (previous is! NotificationsError ||
                previous.error != current.error ||
                previous.page != current.page),
        listener: (context, state) {
          if (state is NotificationsError && state.page != null) {
            ScaffoldMessenger.maybeOf(context)?.showSnackBar(
              SnackBar(
                content: Text(notificationsErrorText(l10n, state.error)),
              ),
            );
          }
        },
        builder: (context, state) {
          final cubit = context.read<NotificationsCubit>();
          return _buildBody(context, cubit, state);
        },
      ),
    );
  }

  Widget _buildBody(
    BuildContext context,
    NotificationsCubit cubit,
    NotificationsState state,
  ) {
    final l10n = context.notificationsL10n;

    if (state is NotificationsInitial) {
      WidgetsBinding.instance.addPostFrameCallback((_) => cubit.load());
      return const Center(child: CircularProgressIndicator());
    }

    if (state is NotificationsLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (state is NotificationsError && state.page == null) {
      return _FailureView(
        message: notificationsErrorText(l10n, state.error),
        onRetry: cubit.refresh,
      );
    }

    final NotificationPage? page = switch (state) {
      NotificationsFeedState(:final page) => page,
      NotificationsError(:final page) => page,
      _ => null,
    };
    if (page == null) {
      return const Center(child: CircularProgressIndicator());
    }
    final filter = switch (state) {
      NotificationsFeedState(:final filter) => filter,
      NotificationsError(:final filter) => filter,
      _ => NotificationFilter.all,
    };
    final loadingMore = state is NotificationsFeedState && state.loadingMore;
    final loadMoreError = state is NotificationsFeedState
        ? state.loadMoreError
        : null;
    final canMarkAll =
        page.unreadCount > 0 &&
        (state is NotificationsLoaded ||
            state is NotificationsReadSaved ||
            state is NotificationsError);

    return _FeedView(
      page: page,
      filter: filter,
      loadingMore: loadingMore,
      loadMoreError: loadMoreError,
      canMarkAll: canMarkAll,
      onMarkAllRead: () => unawaited(cubit.markAllRead()),
      onSelectFilter: (next) => unawaited(cubit.setFilter(next)),
      onRefresh: cubit.refresh,
      onLoadMore: () => unawaited(cubit.loadMore()),
      onItemTap: (item) {
        unawaited(cubit.markRead(item.notificationId));
        onOpenChat(item.chatId);
      },
      now: now,
    );
  }
}

class _FeedView extends StatelessWidget {
  const _FeedView({
    required this.page,
    required this.filter,
    required this.loadingMore,
    required this.loadMoreError,
    required this.canMarkAll,
    required this.onMarkAllRead,
    required this.onSelectFilter,
    required this.onRefresh,
    required this.onLoadMore,
    required this.onItemTap,
    required this.now,
  });

  final NotificationPage page;
  final NotificationFilter filter;
  final bool loadingMore;
  final NotificationsErrorKind? loadMoreError;
  final bool canMarkAll;
  final VoidCallback onMarkAllRead;
  final ValueChanged<NotificationFilter> onSelectFilter;
  final Future<void> Function() onRefresh;
  final VoidCallback onLoadMore;
  final ValueChanged<NotificationItem> onItemTap;
  final DateTime? now;

  @override
  Widget build(BuildContext context) {
    final l10n = context.notificationsL10n;
    final clock = now ?? DateTime.now();
    final today = <NotificationItem>[];
    final earlier = <NotificationItem>[];
    for (final item in page.items) {
      if (_isSameLocalDay(item.createdAt.toLocal(), clock.toLocal())) {
        today.add(item);
      } else {
        earlier.add(item);
      }
    }
    final hasMore = page.nextCursor != null;
    final hasFooter = hasMore || loadingMore || loadMoreError != null;

    final rows = <_FeedRow>[
      const _ActionsRow(),
      const _ChipsRow(),
      if (page.items.isEmpty) const _EmptyRow(),
      if (today.isNotEmpty) _GroupRow(l10n.groupToday),
      for (final item in today) _ItemRow(item),
      if (earlier.isNotEmpty) _GroupRow(l10n.groupEarlier),
      for (final item in earlier) _ItemRow(item),
      if (hasFooter) const _FooterRow(),
    ];

    return RefreshIndicator(
      onRefresh: onRefresh,
      child: ListView.builder(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsetsDirectional.only(bottom: 16),
        itemCount: rows.length,
        itemBuilder: (context, index) {
          final row = rows[index];
          return switch (row) {
            _ActionsRow() => Align(
              alignment: AlignmentDirectional.centerEnd,
              child: Padding(
                padding: const EdgeInsetsDirectional.fromSTEB(16, 8, 16, 0),
                child: TextButton(
                  onPressed: canMarkAll ? onMarkAllRead : null,
                  child: Text(l10n.markAllRead),
                ),
              ),
            ),
            _ChipsRow() => _FilterChips(
              currentFilter: filter,
              onSelected: onSelectFilter,
            ),
            _EmptyRow() => const _EmptyView(),
            _GroupRow(:final label) => _GroupHeader(label: label),
            _ItemRow(:final item) => NotificationItemCard(
              item: item,
              now: clock,
              onTap: () => onItemTap(item),
            ),
            _FooterRow() => _ListFooter(
              loadingMore: loadingMore,
              loadMoreError: loadMoreError,
              hasMore: hasMore,
              onLoadMore: onLoadMore,
            ),
          };
        },
      ),
    );
  }

  static bool _isSameLocalDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;
}

sealed class _FeedRow {
  const _FeedRow();
}

final class _ActionsRow extends _FeedRow {
  const _ActionsRow();
}

final class _ChipsRow extends _FeedRow {
  const _ChipsRow();
}

final class _EmptyRow extends _FeedRow {
  const _EmptyRow();
}

final class _GroupRow extends _FeedRow {
  const _GroupRow(this.label);

  final String label;
}

final class _ItemRow extends _FeedRow {
  const _ItemRow(this.item);

  final NotificationItem item;
}

final class _FooterRow extends _FeedRow {
  const _FooterRow();
}

class _GroupHeader extends StatelessWidget {
  const _GroupHeader({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(20, 16, 20, 6),
      child: Text(
        label,
        style: theme.textTheme.labelSmall?.copyWith(
          color: theme.colorScheme.onSurfaceVariant,
          fontWeight: FontWeight.w600,
          letterSpacing: 0.6,
        ),
      ),
    );
  }
}

class _EmptyView extends StatelessWidget {
  const _EmptyView();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final l10n = context.notificationsL10n;
    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(24, 48, 24, 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.notifications_none,
            size: 48,
            color: colors.onSurfaceVariant,
          ),
          const SizedBox(height: 16),
          Text(
            l10n.emptyNotifications,
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: colors.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

class _ListFooter extends StatelessWidget {
  const _ListFooter({
    required this.loadingMore,
    required this.loadMoreError,
    required this.hasMore,
    required this.onLoadMore,
  });

  final bool loadingMore;
  final NotificationsErrorKind? loadMoreError;
  final bool hasMore;
  final VoidCallback onLoadMore;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final l10n = context.notificationsL10n;

    if (loadMoreError != null) {
      return Padding(
        padding: const EdgeInsetsDirectional.symmetric(vertical: 12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              notificationsErrorText(l10n, loadMoreError!),
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(color: colors.error),
            ),
            const SizedBox(height: 4),
            TextButton(onPressed: onLoadMore, child: Text(l10n.retry)),
          ],
        ),
      );
    }

    if (!loadingMore && hasMore) {
      WidgetsBinding.instance.addPostFrameCallback((_) => onLoadMore());
    }

    return const Padding(
      padding: EdgeInsetsDirectional.symmetric(vertical: 12),
      child: Center(
        child: SizedBox(
          width: 20,
          height: 20,
          child: CircularProgressIndicator(strokeWidth: 2),
        ),
      ),
    );
  }
}

/// Client-side filter chips: All / Analyses / Reminders.
class _FilterChips extends StatelessWidget {
  const _FilterChips({required this.currentFilter, required this.onSelected});

  final NotificationFilter currentFilter;
  final ValueChanged<NotificationFilter> onSelected;

  @override
  Widget build(BuildContext context) {
    final l10n = context.notificationsL10n;
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsetsDirectional.fromSTEB(16, 8, 16, 4),
      child: Row(
        children: [
          _chip(l10n.filterAll, NotificationFilter.all),
          const SizedBox(width: 8),
          _chip(l10n.filterAnalyses, NotificationFilter.analyses),
          const SizedBox(width: 8),
          _chip(l10n.filterReminders, NotificationFilter.reminders),
        ],
      ),
    );
  }

  Widget _chip(String label, NotificationFilter filter) {
    return AppFilterChip(
      label: label,
      selected: currentFilter == filter,
      onSelected: (_) => onSelected(filter),
    );
  }
}

class _FailureView extends StatelessWidget {
  const _FailureView({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final l10n = context.notificationsL10n;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.cloud_off_outlined,
              size: 48,
              color: colors.onSurfaceVariant,
            ),
            const SizedBox(height: 16),
            Text(
              message,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyLarge?.copyWith(
                color: colors.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 16),
            FilledButton(onPressed: onRetry, child: Text(l10n.retry)),
          ],
        ),
      ),
    );
  }
}
