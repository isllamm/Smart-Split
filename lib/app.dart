import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart'
    show GlobalWidgetsLocalizations;
import 'package:material_ui/material_ui.dart';
import 'package:smart_split/core/di/injection.dart';
import 'package:smart_split/core/l10n/locale_cubit.dart';
import 'package:smart_split/core/router/app_router.dart';
import 'package:smart_split/core/theme/app_theme.dart';
import 'package:smart_split/core/theme/theme_cubit.dart';
import 'package:smart_split/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:smart_split/features/auth/presentation/bloc/auth_event.dart';
import 'package:smart_split/features/sync/presentation/bloc/sync_bloc.dart';
import 'package:smart_split/features/sync/presentation/bloc/sync_event.dart';
import 'package:smart_split/l10n/generated/app_localizations.dart';

/// Root Material 3 application widget wired with [ThemeCubit], [LocaleCubit],
/// localization delegates, and [AppRouter].
class SmartSplitApp extends StatelessWidget {
  /// Creates a [SmartSplitApp].
  const new({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider<ThemeCubit>.value(value: sl<ThemeCubit>()),
        BlocProvider<LocaleCubit>.value(value: sl<LocaleCubit>()),
        BlocProvider<AuthBloc>(
          create: (_) => sl<AuthBloc>()..add(const AuthStarted()),
        ),
        BlocProvider<SyncBloc>(
          create: (_) => sl<SyncBloc>()..add(const SyncStarted()),
        ),
      ],
      child: BlocBuilder<ThemeCubit, ThemeMode>(
        builder: (context, themeMode) {
          return BlocBuilder<LocaleCubit, Locale>(
            builder: (context, locale) {
              return MaterialApp.router(
                debugShowCheckedModeBanner: false,
                onGenerateTitle: (ctx) => AppLocalizations.of(ctx).appTitle,
                theme: AppTheme.light(),
                darkTheme: AppTheme.dark(),
                themeMode: themeMode,
                locale: locale,
                supportedLocales: LocaleCubit.supportedLocales,
                localizationsDelegates: const [
                  AppLocalizations.delegate,
                  GlobalMaterialLocalizations.delegate,
                  GlobalWidgetsLocalizations.delegate,
                  GlobalCupertinoLocalizations.delegate,
                ],
                routerConfig: sl<AppRouter>().router,
              );
            },
          );
        },
      ),
    );
  }
}
