import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:smart_split/core/constants/route_names.dart';
import 'package:smart_split/core/constants/sync_constants.dart';
import 'package:smart_split/core/di/injection.dart';
import 'package:smart_split/features/analytics/presentation/cubit/analytics_cubit.dart';
import 'package:smart_split/features/analytics/presentation/pages/analytics_page.dart';
import 'package:smart_split/features/auth/presentation/pages/login_page.dart';
import 'package:smart_split/features/groups/domain/entities/group.dart';
import 'package:smart_split/features/groups/domain/usecases/watch_group_by_id_use_case.dart';
import 'package:smart_split/features/groups/presentation/bloc/group_detail_bloc.dart';
import 'package:smart_split/features/groups/presentation/bloc/group_detail_event.dart';
import 'package:smart_split/features/groups/presentation/bloc/groups_list_bloc.dart';
import 'package:smart_split/features/groups/presentation/bloc/groups_list_event.dart';
import 'package:smart_split/features/groups/presentation/cubit/group_filter_cubit.dart';
import 'package:smart_split/features/groups/presentation/cubit/join_group_cubit.dart';
import 'package:smart_split/features/groups/presentation/pages/group_detail_page.dart';
import 'package:smart_split/features/groups/presentation/pages/groups_dashboard_page.dart';
import 'package:smart_split/features/groups/presentation/pages/join_group_page.dart';
import 'package:smart_split/features/receipt_scanner/presentation/bloc/receipt_scanner_bloc.dart';
import 'package:smart_split/features/receipt_scanner/presentation/bloc/split_canvas_bloc.dart';
import 'package:smart_split/features/receipt_scanner/presentation/bloc/split_canvas_event.dart';
import 'package:smart_split/features/receipt_scanner/presentation/pages/receipt_scanner_page.dart';
import 'package:smart_split/features/receipt_scanner/presentation/pages/split_canvas_page.dart';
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
      redirect: (context, state) {
        final uri = state.uri;
        if (uri.scheme == SyncConstants.deepLinkScheme &&
            uri.host == SyncConstants.deepLinkJoinHost &&
            uri.pathSegments.isNotEmpty) {
          return '/join/${uri.pathSegments.first}';
        }
        return null;
      },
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
          builder: (context, state) {
            final groupId = state.pathParameters['groupId'] ?? '';
            if (state.extra case final Group group) {
              return BlocProvider<ReceiptScannerBloc>(
                create: (_) => sl<ReceiptScannerBloc>(),
                child: ReceiptScannerPage(
                  groupId: group.id,
                  defaultCurrency: group.currency,
                  group: group,
                ),
              );
            }
            return _GroupScopedScannerLoader(groupId: groupId);
          },
        ),
        GoRoute(
          path: RouteNames.splitCanvas,
          builder: (context, state) {
            final groupId = state.pathParameters['groupId'] ?? '';
            final extra = state.extra;
            if (extra is! SplitCanvasRouteArgs) {
              return _RoutePlaceholderPage(routeLabel: state.uri.toString());
            }
            if (extra.group case final Group group) {
              return BlocProvider<SplitCanvasBloc>(
                create: (_) => sl<SplitCanvasBloc>()
                  ..add(
                    SplitCanvasInitialized(
                      group: group,
                      receipt: extra.receipt,
                      receiptImagePath: extra.imagePath,
                    ),
                  ),
                child: const SplitCanvasPage(),
              );
            }
            return _GroupScopedSplitCanvasLoader(groupId: groupId, args: extra);
          },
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
          builder: (context, state) {
            final groupId = state.pathParameters['groupId'] ?? '';
            return BlocProvider<AnalyticsCubit>(
              create: (_) => sl<AnalyticsCubit>()..watchGroup(groupId),
              child: AnalyticsPage(groupId: groupId),
            );
          },
        ),
        GoRoute(
          path: RouteNames.auth,
          builder: (context, state) => const LoginPage(),
        ),
        GoRoute(
          path: RouteNames.joinGroup,
          builder: (context, state) {
            final inviteCode = state.pathParameters['inviteCode'] ?? '';
            return BlocProvider<JoinGroupCubit>(
              create: (_) => sl<JoinGroupCubit>(),
              child: JoinGroupPage(inviteCode: inviteCode),
            );
          },
        ),
      ],
    );
  }

  /// Configured [GoRouter] instance consumed by `MaterialApp.router`.
  late final GoRouter router;
}

class _GroupScopedScannerLoader extends StatefulWidget {
  const new({required this.groupId});

  final String groupId;

  @override
  State<_GroupScopedScannerLoader> createState() =>
      _GroupScopedScannerLoaderState();
}

class _GroupScopedScannerLoaderState extends State<_GroupScopedScannerLoader> {
  late final Stream<Group?> _groupStream;

  @override
  void initState() {
    super.initState();
    _groupStream = sl<WatchGroupByIdUseCase>()(widget.groupId);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return StreamBuilder<Group?>(
      stream: _groupStream,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting &&
            !snapshot.hasData) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }
        final group = snapshot.data;
        if (group == null) {
          return Scaffold(
            appBar: AppBar(title: Text(l10n.receiptScannerTitle)),
            body: Center(child: Text(l10n.groupNotFound)),
          );
        }
        return BlocProvider<ReceiptScannerBloc>(
          key: ValueKey(group.id),
          create: (_) => sl<ReceiptScannerBloc>(),
          child: ReceiptScannerPage(
            groupId: group.id,
            defaultCurrency: group.currency,
            group: group,
          ),
        );
      },
    );
  }
}

class _GroupScopedSplitCanvasLoader extends StatefulWidget {
  const new({required this.groupId, required this.args});

  final String groupId;
  final SplitCanvasRouteArgs args;

  @override
  State<_GroupScopedSplitCanvasLoader> createState() =>
      _GroupScopedSplitCanvasLoaderState();
}

class _GroupScopedSplitCanvasLoaderState
    extends State<_GroupScopedSplitCanvasLoader> {
  late final Stream<Group?> _groupStream;

  @override
  void initState() {
    super.initState();
    _groupStream = sl<WatchGroupByIdUseCase>()(widget.groupId);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return StreamBuilder<Group?>(
      stream: _groupStream,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting &&
            !snapshot.hasData) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }
        final group = snapshot.data;
        if (group == null) {
          return Scaffold(
            appBar: AppBar(title: Text(l10n.splitCanvasTitle)),
            body: Center(child: Text(l10n.groupNotFound)),
          );
        }
        return BlocProvider<SplitCanvasBloc>(
          key: ValueKey(group.id),
          create: (_) => sl<SplitCanvasBloc>()
            ..add(
              SplitCanvasInitialized(
                group: group,
                receipt: widget.args.receipt,
                receiptImagePath: widget.args.imagePath,
              ),
            ),
          child: const SplitCanvasPage(),
        );
      },
    );
  }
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
