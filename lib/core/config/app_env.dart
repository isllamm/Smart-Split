/// Compile-time environment configuration injected via `--dart-define`.
///
/// Never place secret API keys (`GEMINI_API_KEY`, `SUPABASE_SERVICE_ROLE_KEY`)
/// in this file or any Flutter client configuration.
abstract final class AppEnv {
  /// Public Supabase project URL.
  static const String supabaseUrl = String.fromEnvironment('SUPABASE_URL');

  /// Public Supabase publishable/anon key.
  static const String supabasePublishableKey = String.fromEnvironment(
    'SUPABASE_PUBLISHABLE_KEY',
  );

  /// Enables deterministic local demo fixtures when running offline or without
  /// a configured Supabase backend.
  static const bool useDemoFixtures = bool.fromEnvironment(
    'USE_DEMO_FIXTURES',
    defaultValue: true,
  );
}
