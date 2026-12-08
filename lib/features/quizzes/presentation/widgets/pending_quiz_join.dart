import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../auth/presentation/providers/auth_providers.dart';
import '../../../settings/presentation/providers/settings_providers.dart';
import '../pages/join_quiz_page.dart';
import '../providers/quiz_providers.dart';

/// Takes a reader who scanned a game's QR before signing in back to that
/// game once they have.
///
/// Signing in with Google on the web reloads the page at the start of the
/// app, and the e-mailed link opens a new one, so the code can't simply ride
/// along in the route. The join page leaves it in preferences instead, and
/// this, around the home, picks it up as soon as someone is signed in.
class PendingQuizJoin extends ConsumerStatefulWidget {
  const PendingQuizJoin({required this.child, super.key});

  final Widget child;

  @override
  ConsumerState<PendingQuizJoin> createState() => _PendingQuizJoinState();
}

class _PendingQuizJoinState extends ConsumerState<PendingQuizJoin> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _resume());
  }

  void _resume() {
    if (!mounted || ref.read(authUserProvider) == null) return;
    final prefs = ref.read(sharedPreferencesProvider);
    final code = prefs.getString(pendingQuizCodeKey);
    if (code == null || code.isEmpty) return;
    prefs.remove(pendingQuizCodeKey);
    context.push(quizJoinRoute(code));
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(authUserProvider.select((user) => user?.id), (previous, next) {
      if (next != null) WidgetsBinding.instance.addPostFrameCallback((_) => _resume());
    });
    return widget.child;
  }
}
