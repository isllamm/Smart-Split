import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:smart_split/core/constants/route_names.dart';
import 'package:smart_split/core/di/injection.dart';
import 'package:smart_split/features/groups/presentation/bloc/group_detail_bloc.dart';
import 'package:smart_split/features/groups/presentation/bloc/group_detail_event.dart';
import 'package:smart_split/features/groups/presentation/bloc/groups_list_bloc.dart';
import 'package:smart_split/features/groups/presentation/bloc/groups_list_event.dart';
import 'package:smart_split/features/groups/presentation/cubit/group_filter_cubit.dart';
import 'package:smart_split/features/groups/presentation/pages/group_detail_page.dart';
import 'package:smart_split/features/groups/presentation/pages/groups_dashboard_page.dart';
import 'package:smart_split/features/settlement/presentation/bloc/settlement_bloc.dart';
import 'package:smart_split/features/settlement/presentation/bloc/settlement_event.dart';
import 'package:smart_split/features/settlement/presentation/pages/settlement_page.dart';
import 'package:smart_split/l10n/generated/app_localizations.dart';

/// Declarative [GoRouter] configuration supporting deep links and screen-scoped
/// BLoC providers.
final class AppRouter {
  /// Creates an [AppRouter].
  new() {
    router = GoRouter(
      initialLocation: RouteNames.groups,
      routes: [
        GoRoute(
          path: RouteNames.groups,
          builder: (context, state) => BlocProvider<GroupsListBloc>(
            create: (_) =>
                sl<GroupsListBloc>()..add(const GroupsWatchStarted()),
            child: const GroupsDashboardPage(),
          ),
        ),
        GoRoute(
          path: RouteNames.groupDetail,
          builder: (context, state) {
            final groupId = state.pathParameters['groupId'] ?? '';
            return MultiBlocProvider(
              providers: [
                BlocProvider<GroupDetailBloc>(
                  create: (_) =>
                      sl<GroupDetailBloc>()..add(GroupDetailStarted(groupId)),
                ),
                BlocProvider<GroupFilterCubit>(
                  create: (_) => sl<GroupFilterCubit>(),
                ),
              ],
              child: GroupDetailPage(groupId: groupId),
            );
          },
        ),
        GoRoute(
          path: RouteNames.receiptScan,
          builder: (context, state) =>
              _RoutePlaceholderPage(routeLabel: state.uri.toString()),
        ),
        GoRoute(
          path: RouteNames.splitCanvas,
          builder: (context, state) =>
              _RoutePlaceholderPage(routeLabel: state.uri.toString()),
        ),
        GoRoute(
          path: RouteNames.settlement,
          builder: (context, state) {
            final groupId = state.pathParameters['groupId'] ?? '';
            return BlocProvider<SettlementBloc>(
              create: (_) =>
                  sl<SettlementBloc>()..add(SettlementWatchStarted(groupId)),
              child: SettlementPage(groupId: groupId),
            );
          },
        ),
        GoRoute(
          path: RouteNames.analytics,
          builder: (context, state) =>
              _RoutePlaceholderPage(routeLabel: state.uri.toString()),
        ),
        GoRoute(
          path: RouteNames.auth,
          builder: (context, state) =>
              _RoutePlaceholderPage(routeLabel: state.uri.toString()),
        ),
        GoRoute(
          path: RouteNames.joinGroup,
          builder: (context, state) =>
              _RoutePlaceholderPage(routeLabel: state.uri.toString()),
        ),
      ],
    );
  }

  /// Configured [GoRouter] instance consumed by `MaterialApp.router`.
  late final GoRouter router;
}

class _RoutePlaceholderPage extends StatelessWidget {
  const new({required this.routeLabel});

  final String routeLabel;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.appTitle)),
      body: Center(
        child: Padding(
          padding: const EdgeInsetsDirectional.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                l10n.routePlaceholderTitle,
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 8),
              Text(routeLabel),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: () => context.go(RouteNames.groups),
                child: Text(l10n.backToDashboard),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
