import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/verse_search.dart';
import 'bible_providers.dart';

/// How long the built index survives leaving the search screen.
///
/// Building it reads all 66 books, so throwing it away the moment a result is
/// opened would charge that wait again on the way back — which is exactly the
/// path someone takes while checking whether the verse they found is the one
/// they meant. Long enough to cover that, short enough that an index nobody
/// is using doesn't sit in memory for the rest of the session.
const _indexLifetime = Duration(minutes: 10);

/// The whole Bible, folded for word search.
final verseSearchIndexProvider = FutureProvider.autoDispose<VerseSearchIndex>((ref) async {
  final link = ref.keepAlive();
  final timer = Timer(_indexLifetime, link.close);
  ref.onDispose(timer.cancel);

  return ref.watch(bibleRepositoryProvider).buildSearchIndex();
});
