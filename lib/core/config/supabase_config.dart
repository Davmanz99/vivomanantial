/// Where the app's account and sync backend lives.
///
/// Both values come in at build time through `--dart-define-from-file`
/// (see `env/supabase.example.json`) rather than being written here, so the
/// repository never carries them and a fork can point at its own project.
///
/// A build without them still runs: the app simply stays as it has always
/// been, everything on the device, with no option to sign in. That keeps
/// `flutter test` and a plain `flutter run` working with no setup at all.
class SupabaseConfig {
  const SupabaseConfig._();

  static const url = String.fromEnvironment('SUPABASE_URL');

  /// The project's public key (the "publishable" or legacy "anon" key).
  /// Safe to ship inside the app: what a user can read or write is decided
  /// by the row-level security policies on the database, not by this key.
  static const publishableKey = String.fromEnvironment('SUPABASE_PUBLISHABLE_KEY');

  static bool get isConfigured => url.isNotEmpty && publishableKey.isNotEmpty;

  /// Where the sign-in flow (Google, or the e-mailed magic link) sends the
  /// user back to the app on Android and Windows. Registered as an allowed
  /// redirect in the Supabase dashboard, in `AndroidManifest.xml`, and in
  /// `windows/runner/main.cpp`; all four must stay in step.
  static const authRedirectUri = 'vivomanantial://login';
}
