/// Build-time OAuth configuration injected via `--dart-define-from-file`.
///
/// Contains only environment key names (no secret values), so this file is safe
/// to track in version control. Missing keys default to an empty string so
/// platform-specific secrets (such as [windowsClientSecret]) are omitted from
/// Android and Web builds.
class OAuthConfig {
  const OAuthConfig._();

  static const String windowsClientId = String.fromEnvironment(
    'WINDOWS_CLIENT_ID',
  );

  static const String windowsClientSecret = String.fromEnvironment(
    'WINDOWS_CLIENT_SECRET',
  );

  static const String webClientId = String.fromEnvironment(
    'WEB_CLIENT_ID',
  );
}
