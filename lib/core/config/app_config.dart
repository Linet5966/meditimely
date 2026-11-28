/// Environment configuration loaded via `--dart-define` at build/run time.
class AppConfig {
  const AppConfig._();

  static const String appName = 'Timely Meditimely';
  static const String discreetAppName = 'Daily Routine';

  static const String clerkPublishableKey = String.fromEnvironment(
    'CLERK_PUBLISHABLE_KEY',
    defaultValue: 'pk_test_REPLACE_WITH_YOUR_CLERK_PUBLISHABLE_KEY',
  );

  static const String supabaseUrl = String.fromEnvironment(
    'SUPABASE_URL',
    defaultValue: 'https://your-project.supabase.co',
  );

  static const String supabaseAnonKey = String.fromEnvironment(
    'SUPABASE_ANON_KEY',
    defaultValue: 'REPLACE_WITH_YOUR_SUPABASE_ANON_KEY',
  );

  static const String n8nBaseUrl = String.fromEnvironment(
    'N8N_BASE_URL',
    defaultValue: 'https://n8n.yourdomain.com/webhook',
  );

  static bool get isClerkConfigured =>
      !clerkPublishableKey.contains('REPLACE_WITH');

  static bool get isSupabaseConfigured =>
      !supabaseUrl.contains('your-project.supabase.co') &&
      !supabaseAnonKey.contains('REPLACE_WITH');
}
