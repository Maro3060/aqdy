import 'package:aqdy/core/di/injection.dart';
import 'package:aqdy/features/history/presentation/cubit/history_cubit.dart';
import 'package:aqdy/features/history/presentation/widgets/history_drawer.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

/// The drawer history section wired to DI.
///
/// The composition root passes this to `AppShell(history: ...)`; see the
/// shared-code proposal in `docs/tasks/feature/history/h2-drawer.md`.
class HistoryDrawer extends StatelessWidget {
  const HistoryDrawer({
    super.key,
    required this.onOpenChat,
    this.onChatDeleted,
  });

  /// Called after the drawer closes, with the selected chat id.
  final ValueChanged<String> onOpenChat;

  /// Called after a chat is successfully deleted.
  final ValueChanged<String>? onChatDeleted;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => getIt<HistoryCubit>(),
      child: HistoryDrawerSection(
        onOpenChat: onOpenChat,
        onChatDeleted: onChatDeleted,
      ),
    );
  }
}
