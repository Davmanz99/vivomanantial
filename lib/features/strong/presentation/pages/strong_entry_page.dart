import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../shared/widgets/app_back_button.dart';
import '../../../../shared/widgets/async_value_view.dart';
import '../../../../shared/widgets/content_row.dart';
import '../../../../shared/widgets/missing_content.dart';
import '../../../../shared/widgets/section_heading.dart';
import '../../domain/entities/strong_entry.dart';
import '../../domain/strong_code.dart';
import '../providers/strong_providers.dart';
import '../widgets/strong_definition_text.dart';
import '../widgets/strong_rows.dart';
import '../widgets/strong_source_note.dart';
import 'strong_dictionary_page.dart';

/// A single number of the dictionary: the word, how it sounds, what it means,
/// and how the Reina-Valera translates it.
class StrongEntryPage extends ConsumerWidget {
  const StrongEntryPage({required this.code, super.key});

  /// As it arrived in the route — a cross-reference inside a definition, a
  /// word tapped in a verse, or a link opened cold. Normalized here rather
  /// than trusted.
  final String code;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final canonical = normalizeStrongCode(code);
    if (canonical == null) {
      return MissingContent(
        title: '"$code" no es un número de Strong',
        message: 'Los números van precedidos de H para el hebreo y arameo, y '
            'de G para el griego: H430, G26.',
        fallbackLocation: StrongDictionaryPage.route,
      );
    }

    final entry = ref.watch(strongEntryProvider(canonical));

    return Scaffold(
      appBar: AppBar(
        leading: const AppBackButton(fallbackLocation: StrongDictionaryPage.route),
        title: const Text('Vivo Manantial'),
        actions: [
          IconButton(
            icon: const Icon(Icons.search),
            tooltip: 'Buscar en el diccionario',
            onPressed: () => context.push(StrongDictionaryPage.route),
          ),
        ],
      ),
      body: AsyncValueView(
        value: entry,
        data: (context, value) => value == null
            ? _Undefined(code: canonical)
            : _EntryBody(entry: value),
      ),
    );
  }
}

/// One number in the whole tagged Bible points at an entry the dictionary
/// doesn't carry. Saying so beats an empty screen.
class _Undefined extends StatelessWidget {
  const _Undefined({required this.code});

  final String code;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.help_outline, size: 48, color: colorScheme.outline),
            const SizedBox(height: 14),
            Text(
              'El diccionario no define $code',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleMedium,
            ),
          ],
        ),
      ),
    );
  }
}

class _EntryBody extends StatelessWidget {
  const _EntryBody({required this.entry});

  final StrongEntry entry;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final tint = strongTint(colorScheme, isHebrew: entry.isHebrew);
    final definition = entry.definition;
    final renderings = entry.renderingList;

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
          decoration: BoxDecoration(
            color: tint.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(AppTheme.radius),
          ),
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  CategoryTag(label: entry.code, color: tint),
                  const SizedBox(width: 8),
                  CategoryTag(label: entry.languageLabel, color: colorScheme.onSurfaceVariant),
                ],
              ),
              const SizedBox(height: 18),
              Text(
                entry.lemma,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 38,
                  height: 1.3,
                  fontFamilyFallback: AppTheme.scriptureFontFallback,
                  color: colorScheme.onSurface,
                ),
              ),
              if (entry.transliteration.isNotEmpty) ...[
                const SizedBox(height: 10),
                Text(
                  entry.transliteration,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 19,
                    fontWeight: FontWeight.w700,
                    color: tint,
                  ),
                ),
              ],
              if (entry.pronunciation.isNotEmpty) ...[
                const SizedBox(height: 4),
                Text(
                  entry.pronunciation,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 13.5,
                    fontStyle: FontStyle.italic,
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ],
          ),
        ),
        if (renderings.isNotEmpty) ...[
          const SizedBox(height: 26),
          const SectionHeading(title: 'Así lo traduce la Reina-Valera'),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final word in renderings)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                  decoration: BoxDecoration(
                    color: AppTheme.panelBackground(colorScheme),
                    borderRadius: BorderRadius.circular(AppTheme.radiusSmall),
                    border: Border.all(color: colorScheme.outlineVariant.withValues(alpha: 0.6)),
                  ),
                  child: Text(
                    word,
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w600,
                      color: colorScheme.onSurface,
                    ),
                  ),
                ),
            ],
          ),
        ],
        if (definition != null) ...[
          const SizedBox(height: 26),
          const SectionHeading(title: 'Definición'),
          const SizedBox(height: 10),
          StrongDefinitionText(
            definition,
            style: TextStyle(
              fontSize: 15.5,
              height: 1.65,
              color: colorScheme.onSurface,
            ),
          ),
        ],
        const SizedBox(height: 28),
        const StrongSourceNote(),
      ],
    );
  }
}
