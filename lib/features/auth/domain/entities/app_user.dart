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

  /// The first name to greet the reader by, or null when there is no
  /// believable one.
  ///
  /// Taken from the name Google gives ("David Manzor Villagra" → "David").
  /// Failing that, from the start of the e-mail address, up to the first
  /// dot, dash, underscore or digit ("ana.perez@…" → "Ana"). An address
  /// that runs a whole name together ("davidmanzorvillagra99@…") can't be
  /// split reliably, so past [_maxGuessedLength] letters it gives up rather
  /// than greet someone as "Davidmanzorvillagra".
  String? get firstName {
    final fromName = displayName?.trim().split(RegExp(r'\s+')).first ?? '';
    if (fromName.isNotEmpty) return _capitalize(fromName);

    final local = email?.split('@').first ?? '';
    final guess = local.split(RegExp(r'[._\-+0-9]+')).firstWhere(
          (part) => part.isNotEmpty,
          orElse: () => '',
        );
    if (guess.length < 2 || guess.length > _maxGuessedLength) return null;
    return _capitalize(guess.toLowerCase());
  }

  static const _maxGuessedLength = 12;

  /// Only the first letter is touched, so a name Google already spells
  /// with care ("McKenzie") stays as it is.
  static String _capitalize(String word) => word[0].toUpperCase() + word.substring(1);
}
