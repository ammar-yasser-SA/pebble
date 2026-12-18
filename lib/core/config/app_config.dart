/// Runtime configuration loaded from `--dart-define` or `--dart-define-from-file=.env.json`.
/// Never hardcode Supabase project credentials in source files.
class AppConfig {
  const AppConfig._();

  static const String supabaseUrl = String.fromEnvironment('SUPABASE_URL');
  static const String _publishableKey =
      String.fromEnvironment('SUPABASE_PUBLISHABLE_KEY');
  static const String _anonKey = String.fromEnvironment('SUPABASE_ANON_KEY');

  static String get supabaseKey =>
      _publishableKey.trim().isNotEmpty ? _publishableKey : _anonKey;

  static bool get isSupabaseConfigured =>
      supabaseUrl.trim().isNotEmpty && supabaseKey.trim().isNotEmpty;
}
