import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../shared/widgets/content_row.dart';
import '../../domain/entities/strong_index_entry.dart';
import '../../domain/entities/tagged_verse.dart';
import '../../domain/strong_code.dart';
import '../providers/strong_providers.dart';

/// Hebrew and Greek get their own tint, the same way the book lists tint the
/// two testaments — it tells you which language you are looking at before you
/// have read a single character.
Color strongTint(ColorScheme colorScheme, {required bool isHebrew}) {
  return isHebrew ? colorScheme.tertiary : colorScheme.secondary;
}

/// The original word, shown in its own alphabet in a tinted tile.
///
/// Wider than [NumberTile] and sized to the text: Greek verbs run long, and
/// a square would either clip "μεθιστάνω" or waste half its width on "אָב".
class LemmaTile extends StatelessWidget {
  const LemmaTile({required this.lemma, required this.isHebrew, super.key});

  final String lemma;
  final bool isHebrew;

  @override
  Widget build(BuildContext context) {
    final tint = strongTint(Theme.of(context).colorScheme, isHebrew: isHebrew);

    return Container(
      width: 76,
      height: 44,
      alignment: Alignment.center,
      padding: const EdgeInsets.symmetric(horizontal: 6),
      decoration: BoxDecoration(
        color: tint.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(AppTheme.radiusSmall),
      ),
      child: Text(
        lemma,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        textAlign: TextAlign.center,
        style: TextStyle(
          fontSize: 17,
          height: 1.2,
          fontFamilyFallback: AppTheme.scriptureFontFallback,
          color: tint,
        ),
      ),
    );
  }
}

/// One tagged phrase of a verse: the Spanish it renders, the word behind it,
/// and what that word means.
///
/// Each row resolves its own entry instead of the page loading them in one
/// batch — they all sit in the same one or two dictionary shards, so the
/// second lookup onwards is already in memory.
class StrongWordRow extends ConsumerWidget {
  const StrongWordRow({required this.word, this.onTap, super.key});

  final StrongWord word;

  /// What a tap does instead of opening the entry on a page of its own.
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final code = word.code!;
    final entry = ref.watch(strongEntryProvider(code)).valueOrNull;
    final isHebrew = code.startsWith('H');

    final subtitle = entry == null
        ? 'Sin definición para este número'
        : [
            if (entry.transliteration.isNotEmpty) entry.transliteration,
            if (entry.renderings != null) entry.renderings!,
          ].join(' · ');

    return ContentRow(
      leading: LemmaTile(lemma: entry?.lemma ?? '?', isHebrew: isHebrew),
      tag: code,
      tagColor: strongTint(Theme.of(context).colorScheme, isHebrew: isHebrew),
      title: word.text.trim(),
      subtitle: subtitle,
      onTap: onTap ?? () => context.push(strongEntryRoute(code)),
    );
  }
}

/// A search result from the dictionary index.
class StrongIndexRow extends StatelessWidget {
  const StrongIndexRow({required this.entry, super.key});

  final StrongIndexEntry entry;

  @override
  Widget build(BuildContext context) {
    return ContentRow(
      leading: LemmaTile(lemma: entry.lemma, isHebrew: entry.isHebrew),
      tag: entry.code,
      tagColor: strongTint(Theme.of(context).colorScheme, isHebrew: entry.isHebrew),
      title: entry.transliteration.isEmpty ? entry.code : entry.transliteration,
      subtitle: entry.gloss,
      onTap: () => context.push(strongEntryRoute(entry.code)),
    );
  }
}
