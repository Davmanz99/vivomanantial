import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/services/share_service.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../shared/widgets/app_back_button.dart';
import '../../domain/entities/service_item.dart';
import '../../domain/entities/service_order.dart';
import '../print/print_service_sheet.dart';
import '../providers/service_order_providers.dart';
import '../widgets/share_with_team_sheet.dart';
import 'pulpit_page.dart';
import 'service_point_editor_page.dart';
import '../../../../shared/widgets/scroll_away_header.dart';

/// What the order screen's overflow menu offers, beyond the PDF.
enum _OrderAction { rename, team, share, delete }

/// The order of service: everything the meeting will go through, in the order
/// it will happen, built beforehand and run from the platform.
///
/// This is the one screen in the app that is used *while standing up*, so it
/// is built around three gestures and nothing else — drag to reorder, swipe
/// to remove, and one large button that starts the pulpit. Everything the
/// rows show is already in the entry, so the screen never loads a file.
class ServiceOrderPage extends ConsumerWidget {
  const ServiceOrderPage({super.key});

  static const route = '/culto';

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final book = ref.watch(serviceOrderProvider);
    final items = book.items;
    final controller = ref.read(serviceOrderProvider.notifier);

    return Scaffold(
      appBar: AppBar(
        leading: const AppBackButton(fallbackLocation: '/'),
        // The service names itself, because there is more than one now and
        // "Orden del culto" would have said the same thing on every one.
        // Tapping it opens the rest.
        title: _BookTitle(book: book, onTap: () => _OrdersSheet.show(context)),
        actions: [
          if (items.isNotEmpty)
            IconButton(
              icon: const Icon(Icons.picture_as_pdf_outlined),
              tooltip: 'Descargar el orden en PDF',
              onPressed: () => downloadServiceSheet(
                context,
                items: items,
                heading: book.current.name,
              ),
            ),
          PopupMenuButton<_OrderAction>(
            tooltip: 'Más opciones',
            onSelected: (action) => switch (action) {
              _OrderAction.rename => _rename(context, controller, book.current),
              _OrderAction.team => ShareWithTeamSheet.show(context, book.current),
              _OrderAction.share => ShareService.share(
                  serviceOrderAsText(items),
                  subject: book.current.name,
                ),
              _OrderAction.delete => _confirmDelete(context, controller, book.current),
            },
            itemBuilder: (context) => [
              const PopupMenuItem(
                value: _OrderAction.rename,
                child: ListTile(
                  leading: Icon(Icons.edit_outlined),
                  title: Text('Renombrar este culto'),
                  contentPadding: EdgeInsets.zero,
                ),
              ),
              const PopupMenuItem(
                value: _OrderAction.team,
                child: ListTile(
                  leading: Icon(Icons.group_outlined),
                  title: Text('Compartir con el equipo'),
                  contentPadding: EdgeInsets.zero,
                ),
              ),
              if (items.isNotEmpty)
                const PopupMenuItem(
                  value: _OrderAction.share,
                  child: ListTile(
                    leading: Icon(Icons.share_outlined),
                    title: Text('Compartir como texto'),
                    contentPadding: EdgeInsets.zero,
                  ),
                ),
              const PopupMenuItem(
                value: _OrderAction.delete,
                child: ListTile(
                  leading: Icon(Icons.delete_outline),
                  title: Text('Eliminar este culto'),
                  contentPadding: EdgeInsets.zero,
                ),
              ),
            ],
          ),
        ],
      ),
      body: items.isEmpty
          ? const _EmptyOrder()
          : ReorderableListView.builder(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 120),
              itemCount: items.length,
              onReorderItem: controller.reorder,
              // Off, or the list adds its own handle on desktop beside the
              // row's — two grips side by side, only one of which was ever
              // going to be the real one. The row builds the single handle
              // that works on a mouse and on a thumb alike.
              buildDefaultDragHandles: false,
              itemBuilder: (context, index) {
                final item = items[index];
                return _ServiceRow(
                  key: ValueKey(item.key),
                  item: item,
                  index: index,
                  onRemoved: () {
                    controller.remove(item.key);
                    final messenger = ScaffoldMessenger.of(context);
                    messenger.hideCurrentSnackBar();
                    messenger.showSnackBar(
                      SnackBar(
                        content: Text('${item.title} quitado'),
                        action: SnackBarAction(
                          label: 'Deshacer',
                          onPressed: () => controller.restore(item, index),
                        ),
                      ),
                    );
                  },
                );
              },
            ),
      floatingActionButton: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Full size while the order is empty, where it is the only thing
          // to do; small once "Iniciar" is present, so the two buttons read
          // as a primary action and a secondary one rather than as a pair.
          if (items.isEmpty)
            FloatingActionButton(
              heroTag: 'add-moment',
              tooltip: 'Añadir un momento',
              onPressed: () => _addMoment(context, ref),
              child: const Icon(Icons.add),
            )
          else
            FloatingActionButton.small(
              heroTag: 'add-moment',
              tooltip: 'Añadir un momento',
              onPressed: () => _addMoment(context, ref),
              child: const Icon(Icons.add),
            ),
          if (items.isNotEmpty) ...[
            const SizedBox(width: 12),
            FloatingActionButton.extended(
              heroTag: 'start-service',
              icon: const Icon(Icons.play_arrow_rounded),
              label: const Text('Iniciar'),
              onPressed: () => context.push(PulpitPage.route),
            ),
          ],
        ],
      ),
    );
  }

  Future<void> _rename(
    BuildContext context,
    ServiceOrderController controller,
    ServiceOrder order,
  ) async {
    final name = await _NameDialog.show(context, title: 'Nombre del culto', initial: order.name);
    if (name != null) controller.renameCurrent(name);
  }

  /// Deletes the whole service, offering it straight back.
  ///
  /// Undo rather than a confirmation dialog, for the same reason as a point:
  /// it costs nothing when you meant it, and returns everything — every
  /// outline in it — when you did not.
  void _confirmDelete(
    BuildContext context,
    ServiceOrderController controller,
    ServiceOrder order,
  ) {
    controller.deleteOrder(order.id);

    final messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(
        content: Text('${order.name} eliminado'),
        action: SnackBarAction(
          label: 'Deshacer',
          onPressed: () => controller.restoreOrder(order),
        ),
      ),
    );
  }

  Future<void> _addMoment(BuildContext context, WidgetRef ref) async {
    final title = await _MomentSheet.show(context);
    if (title == null || title.trim().isEmpty) return;

    final item = ServiceItem(
      kind: ServiceItemKind.moment,
      // Salted rather than merely timestamped, so two "Oración" points in
      // one service are two rows rather than one that refuses to be added
      // twice — a plain clock does not tick fast enough to promise that.
      id: newServiceId(),
      title: title.trim(),
    );
    ref.read(serviceOrderProvider.notifier).add(item);

    // Straight into the point: naming it is almost never the whole
    // intention — "Predicación" exists to hold the passages that follow.
    if (context.mounted) context.push(ServicePointEditorPage.routeFor(item.key));
  }
}

/// The app bar's title: the name of the open service, and a hint that there
/// are others behind it.
class _BookTitle extends StatelessWidget {
  const _BookTitle({required this.book, required this.onTap});

  final ServiceBook book;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Flexible(
              child: Text(
                book.current.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const SizedBox(width: 4),
            const Icon(Icons.expand_more, size: 20),
          ],
        ),
      ),
    );
  }
}

/// Every prepared service, to switch between or start another.
class _OrdersSheet extends ConsumerWidget {
  const _OrdersSheet();

  static Future<void> show(BuildContext context) {
    return showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (context) => const _OrdersSheet(),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final book = ref.watch(serviceOrderProvider);
    final controller = ref.read(serviceOrderProvider.notifier);
    final colorScheme = Theme.of(context).colorScheme;

    // Most recent first: the one being prepared is the one being looked for.
    final orders = [...book.orders]..sort((a, b) => b.savedAt.compareTo(a.savedAt));

    return SafeArea(
      child: ListView(
        shrinkWrap: true,
        children: [
          ListTile(
            leading: Icon(Icons.add_circle_outline, color: colorScheme.primary),
            title: Text(
              'Culto nuevo',
              style: TextStyle(fontWeight: FontWeight.w700, color: colorScheme.primary),
            ),
            subtitle: const Text('Empieza uno en blanco sin tocar los de antes'),
            onTap: () async {
              final name = await _NameDialog.show(
                context,
                title: 'Nombre del culto',
                initial: defaultOrderName(DateTime.now()),
              );
              if (name == null) return;
              controller.newOrder(name);
              if (context.mounted) Navigator.of(context).pop();
            },
          ),
          const Divider(height: 1),
          for (final order in orders)
            ListTile(
              selected: order.id == book.currentId,
              leading: Icon(
                order.id == book.currentId
                    ? Icons.radio_button_checked
                    : Icons.radio_button_unchecked,
              ),
              title: Text(order.name, maxLines: 1, overflow: TextOverflow.ellipsis),
              subtitle: Text(
                order.items.isEmpty
                    ? 'Sin puntos todavía'
                    : '${order.items.length} '
                        '${order.items.length == 1 ? 'punto' : 'puntos'}',
              ),
              onTap: () {
                controller.openOrder(order.id);
                Navigator.of(context).pop();
              },
            ),
        ],
      ),
    );
  }
}

/// Asks for a name, with the current one selected so it can be replaced by
/// typing rather than cleared first.
class _NameDialog extends StatefulWidget {
  const _NameDialog({required this.title, required this.initial});

  final String title;
  final String initial;

  static Future<String?> show(
    BuildContext context, {
    required String title,
    required String initial,
  }) {
    return showDialog<String>(
      context: context,
      builder: (context) => _NameDialog(title: title, initial: initial),
    );
  }

  @override
  State<_NameDialog> createState() => _NameDialogState();
}

class _NameDialogState extends State<_NameDialog> {
  late final TextEditingController _controller = TextEditingController(text: widget.initial)
    ..selection = TextSelection(baseOffset: 0, extentOffset: widget.initial.length);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.title),
      content: TextField(
        controller: _controller,
        autofocus: true,
        textCapitalization: TextCapitalization.sentences,
        decoration: const InputDecoration(border: OutlineInputBorder()),
        onSubmitted: (value) => Navigator.of(context).pop(value),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(_controller.text),
          child: const Text('Guardar'),
        ),
      ],
    );
  }
}

/// The sheet that adds a non-content point to the order.
///
/// Leads with chips for the parts every service has: typing "Oración" on a
/// phone keyboard while people are arriving is exactly the friction that
/// stops an order from being built at all.
class _MomentSheet extends StatefulWidget {
  const _MomentSheet();

  static const _suggestions = [
    'Oración inicial',
    'Bienvenida',
    'Ofrenda',
    'Anuncios',
    'Testimonios',
    'Predicación',
    'Oración final',
  ];

  static Future<String?> show(BuildContext context) {
    return showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (context) => const _MomentSheet(),
    );
  }

  @override
  State<_MomentSheet> createState() => _MomentSheetState();
}

class _MomentSheetState extends State<_MomentSheet> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      // Lifts the field above the keyboard, which covers a bottom sheet on
      // every phone the app runs on.
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Añadir un momento',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 14),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final suggestion in _MomentSheet._suggestions)
                    ActionChip(
                      label: Text(suggestion),
                      onPressed: () => Navigator.of(context).pop(suggestion),
                    ),
                ],
              ),
              const SizedBox(height: 16),
              TextField(
                controller: _controller,
                autofocus: false,
                textCapitalization: TextCapitalization.sentences,
                textInputAction: TextInputAction.done,
                decoration: const InputDecoration(
                  labelText: 'Otro',
                  hintText: 'Escribe el punto del culto',
                  border: OutlineInputBorder(),
                ),
                onSubmitted: (value) => Navigator.of(context).pop(value),
              ),
              const SizedBox(height: 12),
              Align(
                alignment: Alignment.centerRight,
                child: FilledButton(
                  onPressed: () => Navigator.of(context).pop(_controller.text),
                  child: const Text('Añadir'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// One point of the service: its number, what it is, and how many screens it
/// will take in the pulpit.
class _ServiceRow extends StatelessWidget {
  const _ServiceRow({
    required this.item,
    required this.index,
    required this.onRemoved,
    super.key,
  });

  final ServiceItem item;

  /// Its place in the list, which the row both shows (one-based) and hands
  /// to the drag listener (zero-based).
  final int index;

  final VoidCallback onRemoved;

  /// One line saying where this point stands, in order of how much it says:
  /// what the outline opens with, else the references it will read, else
  /// whatever the content came with.
  String? get _detail {
    for (final line in item.notes?.split('\n') ?? const <String>[]) {
      if (line.trim().isNotEmpty) return line.trim();
    }

    final references =
        item.noteCitations.map((block) => block.label).whereType<String>().join(' · ');
    return references.isNotEmpty ? references : item.subtitle;
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    // The outline's opening line, which is what the point is about and
    // already carries its first reference. Printing the references *and*
    // the notes turned every prepared row into "Efesios 2:8 — la gracia
    // Efesios 2:8 por ende…": the same citation twice, in one line.
    final detail = _detail;

    return Dismissible(
      key: ValueKey('dismiss-${item.key}'),
      direction: DismissDirection.endToStart,
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 20),
        child: Icon(Icons.delete_outline, color: colorScheme.error),
      ),
      onDismissed: (_) => onRemoved(),
      child: Card(
        margin: const EdgeInsets.symmetric(vertical: 4),
        elevation: 0,
        color: AppTheme.panelBackground(colorScheme),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppTheme.radiusSmall),
          side: BorderSide(color: colorScheme.outlineVariant.withValues(alpha: 0.5)),
        ),
        child: ListTile(
          leading: CircleAvatar(
            radius: 15,
            backgroundColor: colorScheme.primaryContainer,
            child: Text(
              '${index + 1}',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: colorScheme.onPrimaryContainer,
              ),
            ),
          ),
          title: Text(item.title, maxLines: 2, overflow: TextOverflow.ellipsis),
          subtitle:
              detail == null ? null : Text(detail, maxLines: 2, overflow: TextOverflow.ellipsis),
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Swiping a row away is natural with a thumb and almost
              // undiscoverable with a mouse, and the order gets built on
              // whatever is at hand. The button is the path that always
              // exists; the swipe stays for the people who found it.
              IconButton(
                icon: const Icon(Icons.delete_outline, size: 20),
                tooltip: 'Quitar del orden',
                visualDensity: VisualDensity.compact,
                color: colorScheme.onSurfaceVariant,
                onPressed: onRemoved,
              ),
              // A real handle, not a picture of one: pressing it starts the
              // drag, which on a mouse is the only way to reorder at all.
              ReorderableDragStartListener(
                index: index,
                child: MouseRegion(
                  cursor: SystemMouseCursors.grab,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
                    child: Icon(
                      Icons.drag_indicator,
                      size: 20,
                      color: colorScheme.onSurfaceVariant.withValues(alpha: 0.55),
                    ),
                  ),
                ),
              ),
            ],
          ),
          // Opens the point to be prepared rather than the reader: the order
          // is built during the week, and what a point needs then is its
          // passages and its notes. The reader is one tap further in.
          onTap: () => context.push(ServicePointEditorPage.routeFor(item.key)),
        ),
      ),
    );
  }
}

class _EmptyOrder extends StatelessWidget {
  const _EmptyOrder();

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return ScrollableCenter(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 36),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.list_alt_rounded, size: 52, color: colorScheme.primary),
            const SizedBox(height: 16),
            Text(
              'Arma el culto de hoy',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            Text(
              'Añade himnos y pasajes desde su lector con el botón '
              '“añadir al culto”, y con el + los momentos: predicación, '
              'ofrenda, anuncios. Dentro de cada punto puedes escribir las '
              'citas y quedan copiadas, con notas para quien lo dirija.',
              textAlign: TextAlign.center,
              style: TextStyle(height: 1.5, color: colorScheme.onSurfaceVariant),
            ),
          ],
        ),
      ),
    );
  }
}
