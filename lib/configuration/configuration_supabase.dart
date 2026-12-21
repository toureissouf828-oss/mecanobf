/// Configuration de connexion à Supabase.
///
/// Les valeurs ne sont pas écrites directement dans le code source.
/// Elles sont fournies avec --dart-define ou --dart-define-from-file.
class ConfigurationSupabase {
  const ConfigurationSupabase._();

  static const String url = String.fromEnvironment(
    'SUPABASE_URL',
    defaultValue: '',
  );

  static const String clePublique = String.fromEnvironment(
    'SUPABASE_PUBLISHABLE_KEY',
    defaultValue: '',
  );

  static bool get estConfiguree {
    return url.isNotEmpty && clePublique.isNotEmpty;
  }
}
