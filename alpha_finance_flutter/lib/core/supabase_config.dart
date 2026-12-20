/// Public client-side Supabase configuration.
///
/// SECURITY: ONLY the project URL and publishable key belong in client apps.
/// NEVER embed privileged server-role keys, secret keys, JWT secrets, or DB passwords here!
/// All row-level access is enforced server-side by Postgres RLS policies.
class SupabaseConfig {
  static const String url = String.fromEnvironment(
    'SUPABASE_URL',
    defaultValue: 'https://phkypkrxgvfgdiouwjxt.supabase.co',
  );

  static const String publishableKey = String.fromEnvironment(
    'SUPABASE_PUBLISHABLE_KEY',
    defaultValue: 'sb_publishable_gTTkPTLi80CcUhwM1DidBA_3WyCCzvu',
  );

  /// Deep-link redirect URI registered in Supabase Auth → URL Configuration
  /// and in AndroidManifest.xml for OAuth providers (e.g. Google Sign-In).
  static const String oauthRedirectUrl = 'com.alphafinance.alphafinance://login-callback';
}
