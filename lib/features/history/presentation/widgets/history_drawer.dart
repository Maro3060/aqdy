import 'dart:async';

import 'package:aqdy/core/l10n/generated/shared_l10n_extension.dart';
import 'package:aqdy/core/theme/app_risk_colors.dart';
import 'package:aqdy/features/history/domain/entities/history_filter.dart';
import 'package:aqdy/features/history/domain/entities/history_item.dart';
import 'package:aqdy/features/history/l10n/generated/history_l10n.dart';
import 'package:aqdy/features/history/l10n/generated/history_l10n_extension.dart';
import 'package:aqdy/features/history/presentation/cubit/history_cubit.dart';
import 'package:aqdy/features/history/presentation/cubit/history_state.dart';
import 'package:aqdy/shared/widgets/app_filter_chip.dart';
import 'package:aqdy/shared/widgets/app_text_field.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

/// The history part of the drawer: search, filters and the saved analyses.
///
/// The shared [AppDrawer] owns the "Recent analyses" heading and the profile
/// footer; this section only fills the history slot. It reads a
/// [HistoryCubit] from the widget tree and loads the first page itself.
class HistoryDrawerSection extends StatefulWidget {
  const HistoryDrawerSection({
    super.key,
    required this.onOpenChat,
    this.onChatDeleted,
    this.now,
  });

  /// Called after the drawer closes, with the selected chat id.
  final ValueChanged<String> onOpenChat;

  /// Called after a chat is successfully deleted.
  final ValueChanged<String>? onChatDeleted;

  /// Fixed clock for tests; the device clock when null.
  final DateTime? now;

  @override
  State<HistoryDrawerSection> createState() => _HistoryDrawerSectionState();
}

class _HistoryDrawerSectionState extends State<HistoryDrawerSection> {
  late final TextEditingController _searchController;

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController(
      text: context.read<HistoryCubit>().state.filter.query,
    );
    unawaited(context.read<HistoryCubit>().ensureLoaded());
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.historyL10n;

    return BlocConsumer<HistoryCubit, HistoryState>(
      listenWhen: (previous, current) =>
          current.deleteError != null &&
          previous.deleteError != current.deleteError,
      listener: (context, state) {
        ScaffoldMessenger.maybeOf(context)
            ?.showSnackBar(SnackBar(content: Text(l10n.deleteError)));
        context.read<HistoryCubit>().clearDeleteError();
      },
      builder: (context, state) {
        final cubit = context.read<HistoryCubit>();
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(16, 4, 16, 8),
              child: AppTextField(
                controller: _searchController,
                hintText: l10n.searchHint,
                leadingIcon: Icons.search,
                textInputAction: TextInputAction.search,
                onChanged: cubit.setQuery,
                radius: 12,
              ),
            ),
            _FilterChips(
              filter: state.filter,
              onRisk: (risk) => unawaited(cubit.toggleRisk(risk)),
              onType: () => _openTypeSheet(context),
              onDate: () {
                if (state.filter.hasDateRange) {
                  unawaited(cubit.clearDateRange());
                } else {
                  unawaited(_pickDateRange(context));
                }
              },
            ),
            const SizedBox(height: 4),
            Expanded(
              child: _HistoryList(
                state: state,
                now: widget.now,
                onOpenChat: widget.onOpenChat,
                onChatDeleted: widget.onChatDeleted,
              ),
            ),
          ],
        );
      },
    );
  }

  Future<void> _openTypeSheet(BuildContext context) async {
    final cubit = context.read<HistoryCubit>();
    final l10n = context.historyL10n;
    final theme = Theme.of(context);
    final selected = {...cubit.state.filter.types};

    final result = await showModalBottomSheet<Set<HistoryContractType>>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (sheetContext) => StatefulBuilder(
        builder: (context, setSheetState) {
          return ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.sizeOf(context).height * 0.7,
            ),
            child: Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(16, 16, 16, 12),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    l10n.contractTypeTitle,
                    style: theme.textTheme.titleMedium,
                  ),
                  const SizedBox(height: 4),
                  Flexible(
                    child: ListView(
                      shrinkWrap: true,
                      children: [
                        for (final type in HistoryContractType.values)
                          CheckboxListTile(
                            value: selected.contains(type),
                            onChanged: (value) {
                              setSheetState(() {
                                if (value ?? false) {
                                  selected.add(type);
                                } else {
                                  selected.remove(type);
                                }
                              });
                            },
                            title: Text(_typeLabel(l10n, type)),
                            controlAffinity: ListTileControlAffinity.leading,
                            contentPadding: EdgeInsets.zero,
                            dense: true,
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      TextButton(
                        onPressed: () => setSheetState(selected.clear),
                        child: Text(l10n.clear),
                      ),
                      const Spacer(),
                      TextButton(
                        onPressed: () => Navigator.of(sheetContext).pop(),
                        child: Text(l10n.cancel),
                      ),
                      const SizedBox(width: 8),
                      FilledButton(
                        onPressed: () =>
                            Navigator.of(sheetContext).pop({...selected}),
                        child: Text(l10n.apply),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );

    if (result != null && mounted) {
      await cubit.setTypes(result);
    }
  }

  Future<void> _pickDateRange(BuildContext context) async {
    final cubit = context.read<HistoryCubit>();
    final filter = cubit.state.filter;
    final now = widget.now ?? DateTime.now();
    final range = await showDateRangePicker(
      context: context,
      currentDate: now,
      firstDate: DateTime(2000),
      lastDate: DateTime(now.year + 5, 12, 31),
      initialDateRange: filter.hasDateRange
          ? DateTimeRange(start: filter.from!, end: filter.to!)
          : null,
    );
    if (range != null && mounted) {
      await cubit.setDateRange(range.start, range.end);
    }
  }
}

class _FilterChips extends StatelessWidget {
  const _FilterChips({
    required this.filter,
    required this.onRisk,
    required this.onType,
    required this.onDate,
  });

  final HistoryFilter filter;
  final ValueChanged<HistoryRisk> onRisk;
  final VoidCallback onType;
  final VoidCallback onDate;

  @override
  Widget build(BuildContext context) {
    final l10n = context.historyL10n;
    final chips = <Widget>[
      for (final risk in HistoryRisk.values)
        AppFilterChip(
          label: _riskLabel(l10n, risk),
          selected: filter.risks.contains(risk),
          onSelected: (_) => onRisk(risk),
        ),
      AppFilterChip(
        label: l10n.filterType,
        selected: filter.types.isNotEmpty,
        onSelected: (_) => onType(),
      ),
      AppFilterChip(
        label: l10n.filterDate,
        selected: filter.hasDateRange,
        onSelected: (_) => onDate(),
      ),
    ];

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsetsDirectional.fromSTEB(16, 0, 16, 4),
      child: Row(
        children: [
          for (var i = 0; i < chips.length; i++) ...[
            if (i > 0) const SizedBox(width: 8),
            chips[i],
          ],
        ],
      ),
    );
  }
}

class _HistoryList extends StatelessWidget {
  const _HistoryList({
    required this.state,
    required this.now,
    required this.onOpenChat,
    this.onChatDeleted,
  });

  final HistoryState state;
  final DateTime? now;
  final ValueChanged<String> onOpenChat;
  final ValueChanged<String>? onChatDeleted;

  @override
  Widget build(BuildContext context) {
    final l10n = context.historyL10n;

    if (state.isLoading && state.items.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }

    if (state.loadError != null && state.items.isEmpty) {
      return _MessageState(
        icon: Icons.cloud_off_outlined,
        message: l10n.loadError,
        actionLabel: l10n.retry,
        onAction: () => unawaited(context.read<HistoryCubit>().reload()),
      );
    }

    if (state.items.isEmpty) {
      return _MessageState(
        icon: state.hasActiveFilters
            ? Icons.search_off_outlined
            : Icons.history_outlined,
        message: state.hasActiveFilters ? l10n.emptySearch : l10n.emptyHistory,
      );
    }

    final cubit = context.read<HistoryCubit>();
    final clock = now ?? DateTime.now();
    final hasFooter =
        state.hasMore || state.isLoadingMore || state.loadMoreError != null;

    return ListView.builder(
      padding: const EdgeInsetsDirectional.only(bottom: 8),
      itemCount: state.items.length + (hasFooter ? 1 : 0),
      itemBuilder: (context, index) {
        if (index >= state.items.length) {
          return _ListFooter(
            state: state,
            onLoadMore: () => unawaited(cubit.loadMore()),
          );
        }
        final item = state.items[index];
        return _HistoryTile(
          key: ValueKey(item.chatId),
          item: item,
          clock: clock,
          onOpenChat: onOpenChat,
          onChatDeleted: onChatDeleted,
        );
      },
    );
  }
}

class _HistoryTile extends StatelessWidget {
  const _HistoryTile({
    super.key,
    required this.item,
    required this.clock,
    required this.onOpenChat,
    this.onChatDeleted,
  });

  final HistoryItem item;
  final DateTime clock;
  final ValueChanged<String> onOpenChat;
  final ValueChanged<String>? onChatDeleted;

  @override
  Widget build(BuildContext context) {
    final l10n = context.historyL10n;

    return Dismissible(
      key: ValueKey('dismiss-${item.chatId}'),
      direction: DismissDirection.endToStart,
      background: const _DeleteSwipeBackground(),
      secondaryBackground: const _DeleteSwipeBackground(),
      confirmDismiss: (_) => _confirmAndDelete(context),
      child: InkWell(
        onTap: () {
          Navigator.of(context).maybePop();
          onOpenChat(item.chatId);
        },
        onLongPress: () => unawaited(_confirmAndDelete(context)),
        child: Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(16, 10, 16, 10),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                _typeIcon(item.contractType),
                size: 20,
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.title ?? l10n.untitledAnalysis,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.titleSmall,
                    ),
                    const SizedBox(height: 3),
                    Text(
                      _relativeTime(context, clock, item.updatedAt),
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 5),
                    _RiskLine(item: item),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<bool> _confirmAndDelete(BuildContext context) async {
    final l10n = context.historyL10n;
    final colors = Theme.of(context).colorScheme;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l10n.confirmDeleteTitle),
        content: Text(l10n.confirmDeleteMessage),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(l10n.cancel),
          ),
          TextButton(
            style: TextButton.styleFrom(foregroundColor: colors.error),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(l10n.delete),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return false;

    final deleted = await context.read<HistoryCubit>().deleteChat(item.chatId);
    if (deleted) onChatDeleted?.call(item.chatId);
    // The cubit removes the row on success; let Dismissible snap back so the
    // list update owns the removal and a failed delete leaves the row in place.
    return false;
  }
}

class _RiskLine extends StatelessWidget {
  const _RiskLine({required this.item});

  final HistoryItem item;

  @override
  Widget build(BuildContext context) {
    final l10n = context.historyL10n;
    final colors = Theme.of(context).colorScheme;
    final riskColors =
        Theme.of(context).extension<AppRiskColors>() ?? AppRiskColors.light;
    final risk = item.riskLevel;
    final color = risk == null
        ? colors.outline
        : riskColors.forRisk(risk.name).foreground;
    final label = switch (risk) {
      HistoryRisk.safe => l10n.riskSafe,
      HistoryRisk.caution => l10n.riskCaution,
      HistoryRisk.danger => l10n.riskDanger,
      null => l10n.noResultYet,
    };

    return Row(
      children: [
        Container(
          key: ValueKey('history-risk-dot-${item.chatId}'),
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 6),
        Flexible(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: risk == null ? colors.onSurfaceVariant : color,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }
}

class _ListFooter extends StatelessWidget {
  const _ListFooter({required this.state, required this.onLoadMore});

  final HistoryState state;
  final VoidCallback onLoadMore;

  @override
  Widget build(BuildContext context) {
    if (state.loadMoreError != null) {
      return Center(
        child: TextButton(
          onPressed: onLoadMore,
          child: Text(context.historyL10n.retry),
        ),
      );
    }

    if (!state.isLoadingMore && state.hasMore) {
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

class _MessageState extends StatelessWidget {
  const _MessageState({
    required this.icon,
    required this.message,
    this.actionLabel,
    this.onAction,
  });

  final IconData icon;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;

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
            Icon(icon, color: colors.onSurfaceVariant),
            const SizedBox(height: 8),
            Text(
              message,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: colors.onSurfaceVariant,
              ),
            ),
            if (actionLabel != null && onAction != null) ...[
              const SizedBox(height: 8),
              TextButton(onPressed: onAction, child: Text(actionLabel!)),
            ],
          ],
        ),
      ),
    );
  }
}

class _DeleteSwipeBackground extends StatelessWidget {
  const _DeleteSwipeBackground();

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return ColoredBox(
      color: colors.errorContainer,
      child: Align(
        alignment: AlignmentDirectional.centerEnd,
        child: Padding(
          padding: const EdgeInsetsDirectional.only(end: 24),
          child: Icon(Icons.delete_outline, color: colors.onErrorContainer),
        ),
      ),
    );
  }
}

String _relativeTime(BuildContext context, DateTime now, DateTime time) {
  final elapsed = now.difference(time);
  final l10n = context.sharedL10n;
  if (elapsed.isNegative || elapsed.inMinutes < 1) return l10n.timeJustNow;
  if (elapsed.inHours < 1) return l10n.timeMinutesAgo(elapsed.inMinutes);
  if (elapsed.inDays < 1) return l10n.timeHoursAgo(elapsed.inHours);
  if (elapsed.inDays < 7) return l10n.timeDaysAgo(elapsed.inDays);
  return DateFormat.yMMMd(Localizations.localeOf(context).languageCode)
      .format(time.toLocal());
}

String _riskLabel(HistoryL10n l10n, HistoryRisk risk) => switch (risk) {
  HistoryRisk.safe => l10n.riskSafe,
  HistoryRisk.caution => l10n.riskCaution,
  HistoryRisk.danger => l10n.riskDanger,
};

String _typeLabel(HistoryL10n l10n, HistoryContractType type) => switch (type) {
  HistoryContractType.employment => l10n.contractEmployment,
  HistoryContractType.rental => l10n.contractRental,
  HistoryContractType.sale => l10n.contractSale,
  HistoryContractType.service => l10n.contractService,
  HistoryContractType.loan => l10n.contractLoan,
  HistoryContractType.partnership => l10n.contractPartnership,
  HistoryContractType.nda => l10n.contractNda,
  HistoryContractType.other => l10n.contractOther,
};

IconData _typeIcon(HistoryContractType? type) => switch (type) {
  HistoryContractType.employment => Icons.work_outline,
  HistoryContractType.rental => Icons.home_outlined,
  HistoryContractType.sale => Icons.sell_outlined,
  HistoryContractType.service => Icons.handyman_outlined,
  HistoryContractType.loan => Icons.account_balance_outlined,
  HistoryContractType.partnership => Icons.groups_outlined,
  HistoryContractType.nda => Icons.lock_outline,
  HistoryContractType.other => Icons.description_outlined,
  null => Icons.description_outlined,
};
