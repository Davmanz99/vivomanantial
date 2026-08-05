import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/text_normalizer.dart';
import '../../../../shared/widgets/app_back_button.dart';
import '../../../../shared/widgets/async_value_view.dart';
import '../../../../shared/widgets/empty_search_results.dart';
import '../../../../shared/widgets/page_header.dart';
import '../../../../shared/widgets/search_field.dart';
import '../../domain/entities/strong_index_entry.dart';
import '../../domain/strong_code.dart';
import '../providers/strong_providers.dart';
import '../widgets/strong_rows.dart';
import '../widgets/strong_source_note.dart';

/// How many results a query shows. Searching "amor" matches several hundred
/// entries; past the first few dozen the list stops being an answer and
/// starts being a scroll, and building them all costs a visible pause.
const _resultLimit = 60;

/// The dictionary on its own, searchable by number or by Spanish word.
///
/// The verse screen answers "what is behind this phrase?"; this answers the
/// other direction — "where does 'misericordia' come from?" — which is how
/// most people actually use a concordance.
class StrongDictionaryPage extends ConsumerStatefulWidget {
  const StrongDictionaryPage({super.key});

  static const route = '/strong';

  @override
  ConsumerState<StrongDictionaryPage> createState() => _StrongDictionaryPageState();
}

class _StrongDictionaryPageState extends ConsumerState<StrongDictionaryPage> {
  final _searchController = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  /// Matches a number typed in any of the ways people write them — "H430",
  /// "h 430" — but not a bare "430", which is ambiguous between the Hebrew
  /// and Greek entry and is better served by the word search.
  List<StrongIndexEntry> _search(List<StrongIndexEntry> entries, String query) {
    final code = normalizeStrongCode(query);
    if (code != null) {
      return entries.where((entry) => entry.code == code).toList();
    }

    final results = <StrongIndexEntry>[];
    for (final entry in entries) {
      if (matchesQuery(entry.gloss, query) ||
          matchesQuery(entry.transliteration, query) ||
          entry.lemma.contains(query)) {
        results.add(entry);
        if (results.length == _resultLimit) break;
      }
    }
    return results;
  }

  @override
  Widget build(BuildContext context) {
    final index = ref.watch(strongIndexProvider);
    final query = _query.trim();

    return Scaffold(
      appBar: AppBar(
        leading: const AppBackButton(fallbackLocation: '/bible'),
        title: const Text('Vivo Manantial'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
            child: Column(
              children: [
                const PageHeader(
                  title: 'Diccionario Strong',
                  subtitle: '14.197 palabras del hebreo, arameo y griego',
                ),
                const SizedBox(height: 20),
                SearchField(
                  controller: _searchController,
                  hintText: 'Buscar palabra o número (amor, H430)...',
                  onChanged: (value) => setState(() => _query = value),
                ),
                const SizedBox(height: 16),
              ],
            ),
          ),
          Expanded(
            child: AsyncValueView(
              value: index,
              data: (context, entries) {
                if (query.isEmpty) return const _DictionaryIntro();

                final results = _search(entries, query);
                if (results.isEmpty) return EmptySearchResults(query: query);

                return ListView.separated(
                  padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
                  itemCount: results.length + 1,
                  separatorBuilder: (context, index) => const SizedBox(height: 10),
                  itemBuilder: (context, index) {
                    if (index == results.length) {
                      return Padding(
                        padding: const EdgeInsets.only(top: 8),
                        child: Text(
                          results.length == _resultLimit
                              ? 'Se muestran los primeros $_resultLimit resultados. '
                                  'Afina la búsqueda para ver otros.'
                              : '${results.length} '
                                  '${results.length == 1 ? 'resultado' : 'resultados'}',
                          style: TextStyle(
                            fontSize: 12.5,
                            color: Theme.of(context).colorScheme.onSurfaceVariant,
                          ),
                        ),
                      );
                    }
                    return StrongIndexRow(entry: results[index]);
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

/// What the screen shows before anything is typed: what the numbers are, and
/// the way in that most readers will actually use.
class _DictionaryIntro extends StatelessWidget {
  const _DictionaryIntro();

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
      children: [
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: AppTheme.panelBackground(colorScheme),
            borderRadius: BorderRadius.circular(AppTheme.radius),
            border: Border.all(color: colorScheme.outlineVariant.withValues(alpha: 0.5)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(Icons.translate, size: 20, color: colorScheme.primary),
                  const SizedBox(width: 10),
                  Text(
                    'Qué son los números de Strong',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: colorScheme.onSurface,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                'Cada palabra del hebreo, arameo y griego de la Biblia tiene un '
                'número: H para el Antiguo Testamento, G para el Nuevo. Buscando '
                'ese número llegas a la palabra original detrás de la traducción.',
                style: TextStyle(fontSize: 13.5, height: 1.55, color: colorScheme.onSurfaceVariant),
              ),
              const SizedBox(height: 14),
              Text(
                'Desde cualquier versículo de la Biblia, toca el versículo y elige '
                '"Números de Strong" para ver sus palabras originales.',
                style: TextStyle(fontSize: 13.5, height: 1.55, color: colorScheme.onSurfaceVariant),
              ),
            ],
          ),
        ),
        const SizedBox(height: 22),
        Text(
          'PARA EMPEZAR',
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w800,
            letterSpacing: 1.2,
            color: colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 12),
        for (final example in _examples) ...[
          _ExampleRow(code: example.$1, label: example.$2),
          const SizedBox(height: 10),
        ],
        const SizedBox(height: 12),
        const StrongSourceNote(),
      ],
    );
  }
}

/// A handful of words worth opening first — one per idea most people come to
/// a concordance looking for.
const _examples = [
  ('H430', 'Elohim — "Dios"'),
  ('H2617', 'Jésed — "misericordia"'),
  ('H7965', 'Shalom — "paz"'),
  ('G26', 'Agápe — "amor"'),
  ('G3056', 'Lógos — "palabra, verbo"'),
  ('G5485', 'Járis — "gracia"'),
];

class _ExampleRow extends StatelessWidget {
  const _ExampleRow({required this.code, required this.label});

  final String code;
  final String label;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final tint = strongTint(colorScheme, isHebrew: code.startsWith('H'));

    return Material(
      color: AppTheme.panelBackground(colorScheme),
      borderRadius: BorderRadius.circular(AppTheme.radiusSmall),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppTheme.radiusSmall),
        onTap: () => context.push(strongEntryRoute(code)),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            children: [
              SizedBox(
                width: 52,
                child: Text(
                  code,
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: tint),
                ),
              ),
              Expanded(
                child: Text(
                  label,
                  style: TextStyle(fontSize: 14, color: colorScheme.onSurface),
                ),
              ),
              Icon(Icons.chevron_right, size: 20, color: colorScheme.onSurfaceVariant),
            ],
          ),
        ),
      ),
    );
  }
}
