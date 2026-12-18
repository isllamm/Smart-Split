import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:smart_split/app.dart';
import 'package:smart_split/core/config/app_env.dart';
import 'package:smart_split/core/di/injection.dart';
import 'package:smart_split/core/utils/app_bloc_observer.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  Bloc.observer = const AppBlocObserver();

  SupabaseClient? supabaseClient;
  if (AppEnv.supabaseUrl.isNotEmpty &&
      AppEnv.supabasePublishableKey.isNotEmpty) {
    await Supabase.initialize(
      url: AppEnv.supabaseUrl,
      publishableKey: AppEnv.supabasePublishableKey,
    );
    supabaseClient = Supabase.instance.client;
  }

  await configureDependencies(supabaseClient: supabaseClient);
  runApp(const SmartSplitApp());
}
