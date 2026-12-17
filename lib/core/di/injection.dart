import 'package:get_it/get_it.dart';
import 'package:smart_split/core/l10n/locale_cubit.dart';
import 'package:smart_split/core/router/app_router.dart';
import 'package:smart_split/core/theme/theme_cubit.dart';
import 'package:smart_split/features/expenses/domain/strategies/split_strategy.dart';
import 'package:smart_split/features/settlement/domain/services/debt_simplifier.dart';

/// Global service locator instance.
final GetIt sl = GetIt.instance;

/// Registers Phase 1 singletons, domain services, strategies, and router.
Future<void> configureDependencies() async {
  if (sl.isRegistered<AppRouter>()) {
    return;
  }

  sl
    ..registerLazySingleton<ThemeCubit>(ThemeCubit.new)
    ..registerLazySingleton<LocaleCubit>(LocaleCubit.new)
    ..registerLazySingleton<DebtSimplifier>(DebtSimplifier.new)
    ..registerLazySingleton<EqualSplitStrategy>(EqualSplitStrategy.new)
    ..registerLazySingleton<ExactAmountSplitStrategy>(
      ExactAmountSplitStrategy.new,
    )
    ..registerLazySingleton<PercentageSplitStrategy>(
      PercentageSplitStrategy.new,
    )
    ..registerLazySingleton<ItemizedReceiptSplitStrategy>(
      ItemizedReceiptSplitStrategy.new,
    )
    ..registerLazySingleton<AppRouter>(AppRouter.new);
}
