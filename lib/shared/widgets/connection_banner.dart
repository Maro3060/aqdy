import 'dart:async';

import 'package:aqdy/core/l10n/generated/shared_l10n_extension.dart';
import 'package:aqdy/core/network/connection_cubit.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

/// Puts a "no internet" or "server unavailable" bar above [child], the whole
/// app, while the [ConnectionCubit] above it is not online.
class ConnectionBanner extends StatelessWidget {
  const ConnectionBanner({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<ConnectionCubit, ConnectionStatus>(
      builder: (context, status) {
        final l10n = context.sharedL10n;
        final online = status == ConnectionStatus.online;
        // The same tree in every state, so [child] is never rebuilt from zero.
        return Column(
          children: [
            if (online)
              const SizedBox.shrink()
            else
              _Bar(
                icon: status == ConnectionStatus.offline
                    ? Icons.wifi_off
                    : Icons.cloud_off_outlined,
                text: status == ConnectionStatus.offline
                    ? l10n.connectionOffline
                    : l10n.connectionServerDown,
                retryLabel: l10n.connectionRetry,
              ),
            Expanded(
              child: MediaQuery.removePadding(
                context: context,
                removeTop: !online,
                child: child,
              ),
            ),
          ],
        );
      },
    );
  }
}

class _Bar extends StatelessWidget {
  const _Bar({
    required this.icon,
    required this.text,
    required this.retryLabel,
  });

  final IconData icon;
  final String text;
  final String retryLabel;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = theme.colorScheme.onErrorContainer;
    return Material(
      color: theme.colorScheme.errorContainer,
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsetsDirectional.only(start: 16, end: 8),
          child: Row(
            children: [
              Icon(icon, size: 20, color: color),
              const SizedBox(width: 12),
              Expanded(
                child: Semantics(
                  liveRegion: true,
                  child: Text(
                    text,
                    style: theme.textTheme.bodyMedium?.copyWith(color: color),
                  ),
                ),
              ),
              TextButton(
                onPressed: () =>
                    unawaited(context.read<ConnectionCubit>().check()),
                style: TextButton.styleFrom(foregroundColor: color),
                child: Text(retryLabel),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
