class SupabaseConfig {
  SupabaseConfig._();

  static const String url = String.fromEnvironment(
    'SUPABASE_URL',
    defaultValue: 'https://yzkrkjorqsiisdobtxqh.supabase.co',
  );

  static const String anonKey = String.fromEnvironment(
    'SUPABASE_ANON_KEY',
    defaultValue:
        'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6Inl6a3Jram9ycXNpaXNkb2J0eHFoIiwicm9sZSI6ImFub24iLCJpYXQiOjE3OTcxODcyNDEsImV4cCI6MjExMjc2MzI0MX0.LnzpgsQYIyzjQezmQzbvOuUwphUVdCyYQ_m9MCK-dMM',
  );

  static const String profilesTable = 'sensitivity_profiles';
  static const String settingsTable = 'guard_settings';
  static const String incidentsTable = 'security_incidents';
}
