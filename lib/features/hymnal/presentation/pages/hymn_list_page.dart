import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../shared/widgets/async_value_view.dart';
import '../../../../shared/widgets/content_row.dart';
import '../../../../shared/widgets/empty_search_results.dart';
import '../../../../shared/widgets/icon_tile.dart';
import '../../../../shared/widgets/page_header.dart';
import '../../../../shared/widgets/scroll_away_header.dart';
import '../../../../shared/widgets/search_field.dart';
import '../../domain/hymn_search.dart';
import '../providers/hymn_providers.dart';

/// The hymnal index. One search box takes a number ("125"), a title
/// ("santo") or any half-remembered phrase of the lyrics ("rio de paz"), and
/// each lyrics match shows the line it came from.
class HymnListPage extends ConsumerStatefulWidget {
  const HymnListPage({super.key});

  @override
  ConsumerState<HymnListPage> createState() => _HymnListPageState();
}

class _HymnListPageState extends ConsumerState<HymnListPage> {
  final _searchController = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final search = ref.watch(hymnSearchProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Vivo Manantial'),
      ),
      body: Padding(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
        child: AsyncValueView<HymnSearch>(
          value: search,
          data: (context, search) {
            final total = search.length;
            final results = search.search(_query);

            return ScrollAwayHeader(
              header: Column(
                children: [
                  PageHeader(
                    title: 'Himnario',
                    subtitle: 'Busca entre $total himnos de alabanza y adoración',
                  ),
                  const SizedBox(height: 20),
                  SearchField(
                    controller: _searchController,
                    hintText: 'Número, título o una frase del himno...',
                    onChanged: (value) => setState(() => _query = value),
                  ),
                ],
              ),
              body: results.isEmpty
                  ? EmptySearchResults(query: _query.trim())
                  : ListView.separated(
                      padding: const EdgeInsets.fromLTRB(0, 14, 0, 28),
                      itemCount: results.length,
                      separatorBuilder: (context, index) => const SizedBox(height: 10),
                      itemBuilder: (context, index) {
                        final result = results[index];
                        final hymn = result.hymn;
                        return ContentRow(
                          leading: NumberTile(label: hymn.number.toString().padLeft(3, '0')),
                          title: hymn.title,
                          subtitle: result.matchedLine == null ? null : '«${result.matchedLine}»',
                          onTap: () => context.push('/hymnal/${hymn.number}'),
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
