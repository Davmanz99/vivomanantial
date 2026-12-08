import 'main.dart';

/// Entry point for a tablet set up for someone with low vision: the same
/// app, starting at 3x — everything three times its normal size.
///
///     flutter build apk -t lib/main_letra_grande.dart
Future<void> main() => bootstrap(forceLargePrint: true);
