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
import '../../domain/entities/lesson.dart';
import '../providers/lesson_providers.dart';
import '../../../../shared/widgets/scroll_away_header.dart';

class LessonListPage extends ConsumerStatefulWidget {
  const LessonListPage({super.key});

  @override
  ConsumerState<LessonListPage> createState() => _LessonListPageState();
}

class _LessonListPageState extends ConsumerState<LessonListPage> {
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

  bool _matches(Lesson lesson) {
    final matchesText = matchesQuery(lesson.title, _query) ||
        matchesQuery(lesson.reference, _query) ||
        matchesQuery(lesson.date, _query) ||
        matchesQuery(lesson.centralTruth ?? '', _query) ||
        lesson.points.any((point) => matchesQuery(point, _query));
    return matchesText && matchesMonthYear(lesson.date, _monthYear);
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
    final lessons = ref.watch(lessonListProvider);

    return Scaffold(
      appBar: AppBar(
        leading: const AppBackButton(fallbackLocation: '/'),
        title: const Text('Vivo Manantial'),
      ),
      body: Padding(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
        child: AsyncValueView(
          value: lessons,
          data: (context, lessons) {
            final split = splitPastMonths(lessons, (l) => l.date);
            final visible = _showArchive ? split.archived : split.current;
            final years = visible
                .map((l) => parseSpanishDate(l.date)?.year)
                .whereType<int>()
                .toSet()
                .toList()
              ..sort();
            final filtered = visible.where(_matches).toList();

            return ScrollAwayHeader(
              header: Column(
                children: [
                  PageHeader(
                    title: 'Temario',
                    subtitle: _showArchive
                        ? 'Busca entre ${visible.length} lecciones ya dictadas'
                        : 'Busca entre ${visible.length} lecciones de Dorcas',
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
                        final lesson = filtered[index];
                        return ContentRow(
                          tag: 'Temario',
                          title: lesson.title,
                          subtitle: '${lesson.date} · ${lesson.reference}',
                          onTap: () => context.push(
                            '/lessons/${Uri.encodeComponent(lesson.id)}',
                            extra: lesson,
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
