import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../bible/domain/entities/bible_verse.dart';
import '../../../bible/presentation/providers/bible_providers.dart';
import '../../domain/entities/service_item.dart';
import '../../domain/passage_reference.dart';

/// Resolves every citation written inside a sermon outline, keeping the
/// order they appear in and skipping the ones already resolved.
///
/// Runs when the notes are saved rather than on every keystroke: looking a
/// book up reads a file, and nobody should feel that while typing.
final noteCitationsProvider =
    Provider<Future<List<ServiceBlock>> Function(String, List<ServiceBlock>)>((ref) {
  return (String notes, List<ServiceBlock> known) async {
    final repository = ref.read(bibleRepositoryProvider);
    final resolved = <String, ServiceBlock>{};

    for (final match in findPassageReferences(notes)) {
      final reference = match.reference;
      final label = reference.label;
      if (resolved.containsKey(label)) continue;

      // Already looked up on a previous save — the text cannot have changed.
      final cached = known.where((block) => block.label == label).toList();
      if (cached.isNotEmpty) {
        resolved[label] = cached.first;
        continue;
      }

      final verses = await repository.getVerses(reference.book, chapter: reference.chapter);
      final selected = verses.where((verse) => reference.includes(verse.number)).toList();
      // A citation that points nowhere ("Juan 99:1") is left unresolved
      // rather than guessed at; the printed sheet then shows it as written.
      if (selected.isEmpty) continue;

      // Labelled exactly as the outline cites it, not as the lookup would
      // canonicalise it: the printed sheet matches verses to lines by this
      // label, and it also reads better under the line it belongs to.
      resolved[label] = ServiceBlock(label: label, text: _asText(selected));
    }

    return resolved.values.toList();
  };
});

/// Numbers the verses only when there is more than one.
///
/// A single verse projected with a stray "16" in front of it reads like a
/// typo; a passage of eight without numbers is impossible to follow along
/// in a printed Bible, which is what most of the congregation is holding.
String _asText(List<BibleVerse> verses) {
  if (verses.length == 1) return verses.first.text;
  return verses.map((verse) => '${verse.number}. ${verse.text}').join('\n\n');
}
