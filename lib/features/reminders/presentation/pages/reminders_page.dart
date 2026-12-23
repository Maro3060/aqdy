import 'dart:async';

import 'package:aqdy/core/services/notifications/push_service.dart';
import 'package:aqdy/core/theme/app_brand_colors.dart';
import 'package:aqdy/features/reminders/domain/entities/reminder.dart';
import 'package:aqdy/features/reminders/domain/reminders_failure.dart';
import 'package:aqdy/features/reminders/l10n/generated/reminders_l10n_extension.dart';
import 'package:aqdy/features/reminders/presentation/cubit/reminder_form_cubit.dart';
import 'package:aqdy/features/reminders/presentation/cubit/reminders_cubit.dart';
import 'package:aqdy/features/reminders/presentation/widgets/delete_reminder_dialog.dart';
import 'package:aqdy/features/reminders/presentation/widgets/reminder_card.dart';
import 'package:aqdy/features/reminders/presentation/widgets/reminder_form_sheet.dart';
import 'package:aqdy/features/reminders/presentation/widgets/reminder_messages.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

/// Creates the form cubit for the create ([Reminder]? null) or edit modal.
typedef ReminderFormCubitBuilder = ReminderFormCubit Function(
  Reminder? initial,
);

/// The Remind me screen: Upcoming / Past tabs, paged reminder cards, the
/// create/edit modal and the delete confirmation.
///
/// Needs a [RemindersCubit] above it (provided by the route). Renders inside
/// the app shell, so it adds no header of its own.
class RemindersPage extends StatefulWidget {
  const RemindersPage({
    super.key,
    required this.onOpenContract,
    required this.formCubitBuilder,
    this.clock,
    this.foregroundMessages,
  });

  /// Called with the chat id when a card's linked-contract box is tapped.
  final ValueChanged<String> onOpenContract;

  /// Builds the create/edit modal's cubit; a fresh cubit per opening.
  final ReminderFormCubitBuilder formCubitBuilder;

  /// Reference time for status pills; defaults to [DateTime.now].
  final DateTime Function()? clock;

  /// Foreground FCM payloads; a `reminder_due` push refreshes the list.
  final Stream<PushMessageData>? foregroundMessages;

  @override
  State<RemindersPage> createState() => _RemindersPageState();
}

class _RemindersPageState extends State<RemindersPage>
    with WidgetsBindingObserver {
  static const _tickInterval = Duration(minutes: 1);

  final _scrollController = ScrollController();
  Timer? _ticker;
  StreamSubscription<PushMessageData>? _foregroundSubscription;

  DateTime _now() => (widget.clock ?? DateTime.now)();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _ticker = Timer.periodic(_tickInterval, _onTick);
    _foregroundSubscription = widget.foregroundMessages?.listen(
      _onForegroundMessage,
      onError: (Object _, StackTrace _) {},
    );
    _scrollController.addListener(_onScroll);
    context.read<RemindersCubit>().load();
    unawaited(context.read<RemindersCubit>().resyncScheduledReminders());
  }

  @override
  void didUpdateWidget(covariant RemindersPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.foregroundMessages != widget.foregroundMessages) {
      unawaited(_foregroundSubscription?.cancel());
      _foregroundSubscription = widget.foregroundMessages?.listen(
        _onForegroundMessage,
        onError: (Object _, StackTrace _) {},
      );
    }
  }

  @override
  void dispose() {
    _ticker?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    unawaited(_foregroundSubscription?.cancel());
    _scrollController
      ..removeListener(_onScroll)
      ..dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed || !mounted) return;
    final cubit = context.read<RemindersCubit>();
    setState(() {});
    unawaited(cubit.refreshSilently());
  }

  void _onForegroundMessage(PushMessageData message) {
    if (!mounted || message.data['type'] != 'reminder_due') return;
    setState(() {});
    unawaited(context.read<RemindersCubit>().refreshSilently());
  }

  void _onTick(Timer timer) {
    if (!mounted) return;
    final cubit = context.read<RemindersCubit>();
    final state = cubit.state;
    final now = _now();
    setState(() {});
    final shouldRefresh =
        state is RemindersLoaded &&
        state.status == cubit.status &&
        !state.loadingMore &&
        (state.status == ReminderStatus.past ||
            state.items.any(
              (reminder) =>
                  !reminder.sent &&
                  !reminder.remindAt.toUtc().isAfter(now.toUtc()),
            ));
    if (shouldRefresh) {
      unawaited(cubit.refreshSilently());
    }
  }

  void _onScroll() {
    if (!_scrollController.hasClients) return;
    final position = _scrollController.position;
    if (!position.hasContentDimensions || !position.hasViewportDimension) {
      return;
    }
    if (position.pixels < position.maxScrollExtent - 240) return;
    final cubit = context.read<RemindersCubit>();
    final state = cubit.state;
    if (state is RemindersLoaded &&
        state.status == cubit.status &&
        state.nextCursor != null &&
        !state.loadingMore &&
        state.loadMoreError == null) {
      cubit.loadMore();
    }
  }

  Future<void> _openForm({Reminder? reminder}) async {
    final cubit = context.read<RemindersCubit>();
    final formCubit = widget.formCubitBuilder(reminder);
    bool saved;
    try {
      saved = await showReminderFormSheet(context, cubit: formCubit);
    } finally {
      await formCubit.close();
    }
    if (!mounted || !saved) return;
    if (reminder == null && cubit.status != ReminderStatus.upcoming) {
      await cubit.selectStatus(ReminderStatus.upcoming);
    } else {
      await cubit.refresh();
    }
  }

  Future<void> _delete(Reminder reminder) async {
    final l10n = context.remindersL10n;
    final confirmed = await showDeleteReminderDialog(context);
    if (!mounted || !confirmed) return;
    final error = await context.read<RemindersCubit>().deleteReminder(
      reminder.reminderId,
    );
    if (!mounted || error == null) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(reminderErrorText(l10n, error))));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.remindersL10n;

    return BlocBuilder<RemindersCubit, RemindersState>(
      builder: (context, state) {
        final cubit = context.read<RemindersCubit>();
        final status = switch (state) {
          RemindersInitial() => cubit.status,
          RemindersLoading(:final status) => status,
          RemindersLoaded(:final status) => status,
          RemindersLoadFailure(:final status) => status,
        };

        return Scaffold(
          backgroundColor: Theme.of(context).colorScheme.surface,
          body: Column(
            children: [
              _RemindersTabs(
                selected: status,
                onSelected: (next) {
                  if (next != status) cubit.selectStatus(next);
                },
              ),
              Expanded(
                child: switch (state) {
                  RemindersInitial() ||
                  RemindersLoading() => _LoadingView(label: l10n.loadingLabel),
                  RemindersLoadFailure(:final error) => _FailureView(
                    error: error,
                    onRetry: cubit.load,
                  ),
                  RemindersLoaded() => _buildLoaded(context, state),
                },
              ),
            ],
          ),
          floatingActionButtonLocation: FloatingActionButtonLocation.endFloat,
          floatingActionButton: _CreateReminderButton(
            label: l10n.createReminderButton,
            onPressed: _openForm,
          ),
        );
      },
    );
  }

  Widget _buildLoaded(BuildContext context, RemindersLoaded state) {
    final l10n = context.remindersL10n;
    final cubit = context.read<RemindersCubit>();

    if (state.items.isEmpty) {
      return _EmptyView(
        message: state.status == ReminderStatus.upcoming
            ? l10n.emptyUpcoming
            : l10n.emptyPast,
      );
    }

    final showFooter = state.loadingMore || state.loadMoreError != null;
    return ListView.separated(
      controller: _scrollController,
      padding: const EdgeInsetsDirectional.fromSTEB(16, 8, 16, 112),
      itemCount: state.items.length + (showFooter ? 1 : 0),
      separatorBuilder: (_, _) => const SizedBox(height: 12),
      itemBuilder: (context, index) {
        if (index == state.items.length) {
          return _LoadMoreFooter(
            error: state.loadMoreError,
            onRetry: cubit.loadMore,
          );
        }
        final reminder = state.items[index];
        return ReminderCard(
          key: ValueKey(reminder.reminderId),
          reminder: reminder,
          now: _now(),
          onOpenContract: widget.onOpenContract,
          onEdit: () => _openForm(reminder: reminder),
          onDelete: () => _delete(reminder),
        );
      },
    );
  }
}

class _RemindersTabs extends StatelessWidget {
  const _RemindersTabs({required this.selected, required this.onSelected});

  final ReminderStatus selected;
  final ValueChanged<ReminderStatus> onSelected;

  @override
  Widget build(BuildContext context) {
    final l10n = context.remindersL10n;
    final colors = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(16, 12, 16, 8),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: colors.surfaceContainerHigh,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Padding(
          padding: const EdgeInsets.all(4),
          child: Row(
            children: [
              Expanded(
                child: _TabButton(
                  label: l10n.upcomingTab,
                  selected: selected == ReminderStatus.upcoming,
                  onTap: () => onSelected(ReminderStatus.upcoming),
                ),
              ),
              const SizedBox(width: 4),
              Expanded(
                child: _TabButton(
                  label: l10n.pastTab,
                  selected: selected == ReminderStatus.past,
                  onTap: () => onSelected(ReminderStatus.past),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TabButton extends StatelessWidget {
  const _TabButton({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Semantics(
      button: true,
      selected: selected,
      child: Material(
        color: selected ? colors.primaryContainer : Colors.transparent,
        borderRadius: BorderRadius.circular(12),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsetsDirectional.symmetric(vertical: 12),
            child: Text(
              label,
              textAlign: TextAlign.center,
              style: theme.textTheme.labelLarge?.copyWith(
                color: selected
                    ? colors.onPrimaryContainer
                    : colors.onSurfaceVariant,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _LoadingView extends StatelessWidget {
  const _LoadingView({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Center(child: CircularProgressIndicator(semanticsLabel: label));
  }
}

class _EmptyView extends StatelessWidget {
  const _EmptyView({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.notifications_none_rounded,
              size: 40,
              color: colors.onSurfaceVariant,
            ),
            const SizedBox(height: 12),
            Text(
              message,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyLarge?.copyWith(
                color: colors.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FailureView extends StatelessWidget {
  const _FailureView({required this.error, required this.onRetry});

  final RemindersError error;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final l10n = context.remindersL10n;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.error_outline, size: 40, color: colors.error),
            const SizedBox(height: 12),
            Text(
              reminderErrorText(l10n, error),
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyLarge,
            ),
            const SizedBox(height: 16),
            FilledButton(onPressed: onRetry, child: Text(l10n.retryButton)),
          ],
        ),
      ),
    );
  }
}

class _LoadMoreFooter extends StatelessWidget {
  const _LoadMoreFooter({required this.error, required this.onRetry});

  final RemindersError? error;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final l10n = context.remindersL10n;
    if (error == null) {
      return const Padding(
        padding: EdgeInsets.all(16),
        child: Center(child: CircularProgressIndicator()),
      );
    }
    return Padding(
      padding: const EdgeInsetsDirectional.only(top: 4, bottom: 8),
      child: Column(
        children: [
          Text(
            reminderErrorText(l10n, error!),
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyMedium?.copyWith(color: colors.error),
          ),
          const SizedBox(height: 4),
          TextButton(onPressed: onRetry, child: Text(l10n.retryButton)),
        ],
      ),
    );
  }
}

class _CreateReminderButton extends StatelessWidget {
  const _CreateReminderButton({required this.label, required this.onPressed});

  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final brand = theme.extension<AppBrandColors>() ?? AppBrandColors.brand;
    final isRtl = Directionality.of(context) == TextDirection.rtl;
    final paintDirection = isRtl ? TextDirection.rtl : TextDirection.ltr;
    final source = brand.gradient;
    final gradient = LinearGradient(
      begin: source.begin.resolve(paintDirection),
      end: source.end.resolve(paintDirection),
      colors: source.colors,
      stops: source.stops,
      tileMode: source.tileMode,
      transform: source.transform,
    );

    return Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      child: Material(
        color: Colors.transparent,
        elevation: 4,
        shadowColor: colors.shadow,
        borderRadius: BorderRadius.circular(28),
        clipBehavior: Clip.antiAlias,
        child: Ink(
          decoration: BoxDecoration(gradient: gradient),
          child: InkWell(
            key: const Key('create-reminder-fab'),
            onTap: onPressed,
            child: Padding(
              padding: const EdgeInsetsDirectional.symmetric(
                horizontal: 20,
                vertical: 14,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.add, size: 20, color: brand.onGradient),
                  const SizedBox(width: 8),
                  Text(
                    label,
                    style: theme.textTheme.titleSmall?.copyWith(
                      color: brand.onGradient,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
