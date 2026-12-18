import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../shared/widgets/app_back_button.dart';
import '../../../../shared/widgets/content_row.dart';
import '../../../../shared/widgets/page_header.dart';
import '../../../notes/presentation/pages/verse_notes_page.dart';
import '../../domain/entities/saved_item.dart';
import '../providers/saved_items_providers.dart';
import '../../../../shared/widgets/scroll_away_header.dart';

class SavedItemsPage extends ConsumerStatefulWidget {
  const SavedItemsPage({super.key});

  @override
  ConsumerState<SavedItemsPage> createState() => _SavedItemsPageState();
}

class _SavedItemsPageState extends ConsumerState<SavedItemsPage> {
  SavedItemType? _filter;

  void _removeWithUndo(SavedItem item, int index) {
    final controller = ref.read(savedItemsProvider.notifier);
    controller.remove(item.key);

    final messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(
        content: const Text('Quitado de guardados'),
        action: SnackBarAction(
          label: 'Deshacer',
          onPressed: () => controller.restore(item, index),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final allItems = ref.watch(savedItemsProvider);
    final items =
        _filter == null ? allItems : allItems.where((item) => item.type == _filter).toList();

    // Only offer a filter for kinds the reader has actually saved — an empty
    // "Himno" chip would just be a dead control.
    final presentTypes =
        SavedItemType.values.where((type) => allItems.any((item) => item.type == type)).toList();

    return Scaffold(
      appBar: AppBar(
        leading: const AppBackButton(fallbackLocation: '/'),
        title: const Text('Mis guardados'),
        actions: [
          IconButton(
            icon: const Icon(Icons.edit_note),
            tooltip: 'Notas de versículos',
            onPressed: () => context.push(VerseNotesPage.route),
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
        child: ScrollAwayHeader(
          header: Column(
            children: [
              PageHeader(
                title: 'Mis guardados',
                subtitle: allItems.isEmpty
                    ? 'Aún no has guardado nada'
                    : '${allItems.length} ${allItems.length == 1 ? 'elemento' : 'elementos'}',
              ),
              if (presentTypes.length > 1) ...[
                const SizedBox(height: 16),
                SizedBox(
                  height: 38,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    children: [
                      _FilterChip(
                        label: 'Todo',
                        selected: _filter == null,
                        onSelected: () => setState(() => _filter = null),
                      ),
                      for (final type in presentTypes)
                        _FilterChip(
                          label: type.label,
                          selected: _filter == type,
                          onSelected: () => setState(() => _filter = type),
                        ),
                    ],
                  ),
                ),
              ],
            ],
          ),
          body: allItems.isEmpty
              ? const _EmptySaved()
              : ListView.separated(
                  padding: const EdgeInsets.fromLTRB(0, 16, 0, 28),
                  itemCount: items.length,
                  separatorBuilder: (context, index) => const SizedBox(height: 10),
                  itemBuilder: (context, index) {
                    final item = items[index];
                    return Dismissible(
                      key: ValueKey(item.key),
                      direction: DismissDirection.endToStart,
                      background: const _DismissBackground(),
                      // Removal is undoable, so the swipe needs no
                      // confirmation dialog in front of it.
                      onDismissed: (_) => _removeWithUndo(item, allItems.indexOf(item)),
                      child: _SavedRow(item: item),
                    );
                  },
                ),
        ),
      ),
    );
  }
}

class _SavedRow extends StatelessWidget {
  const _SavedRow({required this.item});

  final SavedItem item;

  Color _tint(ColorScheme scheme) => switch (item.type) {
        SavedItemType.verse => scheme.secondary,
        SavedItemType.hymn => scheme.primary,
        SavedItemType.lesson => scheme.primary,
        SavedItemType.expositor => scheme.tertiary,
      };

  @override
  Widget build(BuildContext context) {
    return ContentRow(
      tag: item.type.label,
      tagColor: _tint(Theme.of(context).colorScheme),
      title: item.title,
      subtitle: item.subtitle,
      onTap: () => context.push(item.route),
    );
  }
}

class _FilterChip extends StatelessWidget {
  const _FilterChip({required this.label, required this.selected, required this.onSelected});

  final String label;
  final bool selected;
  final VoidCallback onSelected;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ChoiceChip(
        label: Text(label),
        selected: selected,
        onSelected: (_) => onSelected(),
      ),
    );
  }
}

class _DismissBackground extends StatelessWidget {
  const _DismissBackground();

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Container(
      alignment: Alignment.centerRight,
      padding: const EdgeInsets.only(right: 24),
      decoration: BoxDecoration(
        color: colorScheme.errorContainer,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Icon(Icons.delete_outline, color: colorScheme.onErrorContainer),
    );
  }
}

class _EmptySaved extends StatelessWidget {
  const _EmptySaved();

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return ScrollableCenter(
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.bookmark_border, size: 48, color: colorScheme.outline),
            const SizedBox(height: 12),
            Text(
              'Aquí aparecerá lo que guardes',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 6),
            Text(
              'Toca el marcador en un himno, una lección o un versículo '
              'para tenerlo siempre a mano.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 13.5, color: colorScheme.onSurfaceVariant),
            ),
          ],
        ),
      ),
    );
  }
}
