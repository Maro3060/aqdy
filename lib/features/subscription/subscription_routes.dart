import 'package:aqdy/core/router/app_routes.dart';
import 'package:aqdy/features/subscription/presentation/cubit/subscription_cubit.dart';
import 'package:aqdy/features/subscription/presentation/pages/subscription_page.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

/// The subscription screen inside the app shell. app.dart passes the cubit it
/// already provides; `subscriptionRoutes` does not reach for `getIt`.
List<RouteBase> subscriptionRoutes({
  required SubscriptionCubit subscriptionCubit,
  VoidCallback? onPlanChanged,
}) {
  return [
    GoRoute(
      path: AppRoutes.subscription,
      builder: (context, state) => PopScope(
        canPop: false,
        onPopInvokedWithResult: (didPop, result) {
          if (didPop) return;
          final scaffold = Scaffold.maybeOf(context);
          if (scaffold != null && scaffold.isDrawerOpen) {
            scaffold.closeDrawer();
            return;
          }
          if (context.canPop()) {
            context.pop();
          } else {
            context.go(AppRoutes.settings);
          }
        },
        child: BlocProvider.value(
          value: subscriptionCubit,
          child: SubscriptionPage(onPlanChanged: onPlanChanged),
        ),
      ),
    ),
  ];
}
