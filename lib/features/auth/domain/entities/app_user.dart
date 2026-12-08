/// Whoever is signed in, as much of them as the app needs to show.
///
/// Deliberately not the backend's own user type: the rest of the app only
/// ever sees this, so nothing outside `features/auth/data` depends on which
/// service holds the accounts.
class AppUser {
  const AppUser({
    required this.id,
    this.email,
    this.displayName,
  });

  /// Stable for the life of the account; what the synced data is filed under.
  final String id;

  final String? email;

  /// The name Google gives, when signing in that way. Absent for an account
  /// made from an e-mailed link, which only ever knows the address.
  final String? displayName;

  /// What to call the reader on screen: their name when there is one,
  /// otherwise the address they signed in with.
  String get label {
    final name = displayName?.trim();
    if (name != null && name.isNotEmpty) return name;
    return email ?? 'Tu cuenta';
  }
}
