import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/utils/date_utils.dart';
import '../../../../core/utils/text_normalizer.dart';
import '../../../../shared/widgets/app_back_button.dart';
import '../../../../shared/widgets/archive_toggle_button.dart';
import '../../../../shared/widgets/async_value_view.dart';
import '../../../../shared/widgets/content_row.dart';
import '../../../../shared/widgets/empty_search_results.dart';
import '../../../../shared/widgets/month_year_filter_button.dart';
import '../../../../shared/widgets/page_header.dart';
import '../../../../shared/widgets/search_field.dart';
import '../../domain/entities/expositor_class.dart';
import '../providers/expositor_providers.dart';
import '../../../../shared/widgets/scroll_away_header.dart';

class ExpositorListPage extends ConsumerStatefulWidget {
  const ExpositorListPage({super.key});

  @override
  ConsumerState<ExpositorListPage> createState() => _ExpositorListPageState();
}

class _ExpositorListPageState extends ConsumerState<ExpositorListPage> {
  final _searchController = TextEditingController();
  String _query = '';
  MonthYear? _monthYear;
  bool _showArchive = false;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  /// The month filter names a year that only exists on one side of the split,
  /// so it is dropped when crossing over — keeping it would land the reader on
  /// an empty list and read as if the archive had nothing in it.
  void _setArchive(bool value) => setState(() {
        _showArchive = value;
        _monthYear = null;
      });

  bool _matches(ExpositorClass expositorClass) {
    final matchesText = matchesQuery(expositorClass.title, _query) ||
        matchesQuery(expositorClass.date, _query) ||
        matchesQuery(expositorClass.classReading, _query) ||
        matchesQuery(expositorClass.goldenText, _query) ||
        matchesQuery(expositorClass.centralTruth, _query) ||
        expositorClass.points.any((point) => matchesQuery(point, _query));
    return matchesText && matchesMonthYear(expositorClass.date, _monthYear);
  }

  String _emptyResultsDescription() {
    final parts = [
      if (_query.isNotEmpty) _query,
      if (_monthYear != null) _monthYear!.label,
    ];
    return parts.join(' · ');
  }

  @override
  Widget build(BuildContext context) {
    final classes = ref.watch(expositorListProvider);
    final tint = Theme.of(context).colorScheme.tertiary;

    return Scaffold(
      appBar: AppBar(
        leading: const AppBackButton(fallbackLocation: '/'),
        title: const Text('Vivo Manantial'),
      ),
      body: Padding(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
        child: AsyncValueView(
          value: classes,
          data: (context, classes) {
            final split = splitPastMonths(classes, (c) => c.date);
            final visible = _showArchive ? split.archived : split.current;
            final years = visible
                .map((c) => parseSpanishDate(c.date)?.year)
                .whereType<int>()
                .toSet()
                .toList()
              ..sort();
            final filtered = visible.where(_matches).toList();

            return ScrollAwayHeader(
              header: Column(
                children: [
                  PageHeader(
                    title: 'Expositor',
                    subtitle: _showArchive
                        ? 'Busca entre ${visible.length} clases ya dictadas'
                        : 'Busca entre ${visible.length} clases de escuela dominical',
                  ),
                  const SizedBox(height: 20),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: SearchField(
                          controller: _searchController,
                          hintText: 'Buscar por título, cita o punto...',
                          onChanged: (value) => setState(() => _query = value),
                        ),
                      ),
                      const SizedBox(width: 8),
                      MonthYearFilterButton(
                        availableYears: years,
                        selected: _monthYear,
                        onChanged: (value) => setState(() => _monthYear = value),
                      ),
                      const SizedBox(width: 8),
                      ArchiveToggleButton(
                        showingArchive: _showArchive,
                        archivedCount: split.archived.length,
                        onChanged: _setArchive,
                      ),
                    ],
                  ),
                  if (_showArchive || _monthYear != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: Wrap(
                          spacing: 8,
                          children: [
                            if (_showArchive)
                              InputChip(
                                avatar: const Icon(Icons.history, size: 18),
                                label: const Text('Clases pasadas'),
                                onDeleted: () => _setArchive(false),
                              ),
                            if (_monthYear != null)
                              InputChip(
                                avatar: const Icon(Icons.calendar_month, size: 18),
                                label: Text(_monthYear!.label),
                                onDeleted: () => setState(() => _monthYear = null),
                              ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
              body: filtered.isEmpty
                  ? EmptySearchResults(query: _emptyResultsDescription())
                  : ListView.separated(
                      padding: const EdgeInsets.fromLTRB(0, 16, 0, 28),
                      itemCount: filtered.length,
                      separatorBuilder: (context, index) => const SizedBox(height: 10),
                      itemBuilder: (context, index) {
                        final expositorClass = filtered[index];
                        return ContentRow(
                          tag: 'Expositor',
                          tagColor: tint,
                          title: expositorClass.title,
                          subtitle: '${expositorClass.date} · ${expositorClass.classReading}',
                          onTap: () => context.push(
                            '/expositor/${Uri.encodeComponent(expositorClass.id)}',
                            extra: expositorClass,
                          ),
                        );
                      },
                    ),
            );
          },
        ),
      ),
    );
  }
}
