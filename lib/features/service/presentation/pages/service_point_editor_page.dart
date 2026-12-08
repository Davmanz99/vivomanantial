import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../shared/widgets/app_back_button.dart';
import '../../domain/entities/service_item.dart';
import '../../domain/passage_reference.dart';
import '../../domain/service_sheet.dart';
import '../print/print_service_sheet.dart';
import '../providers/passage_lookup.dart';
import '../providers/service_order_providers.dart';
import '../widgets/outline_editing_controller.dart';
import 'service_order_page.dart';

/// What the point's overflow menu offers, beyond producing its sheet.
enum _PointAction { open, remove }

/// One point of the service, opened to be prepared: its name and the outline
/// it will be run from.
///
/// There is exactly one place to write a reference — inside the outline,
/// where it falls in the sermon. An earlier version had a separate list of
/// passages beside the notes; it asked the same question twice and threw
/// away the only thing that distinguishes a sermon from a pile of verses,
/// which is the order they come in.
class ServicePointEditorPage extends ConsumerStatefulWidget {
  const ServicePointEditorPage({required this.itemKey, super.key});

  static const route = 'punto';

  /// The location that opens the point with [key].
  ///
  /// The key is percent-encoded because it contains a `#`, which a URL would
  /// otherwise read as the start of a fragment and drop.
  static String routeFor(String key) =>
      '${ServiceOrderPage.route}/$route?punto=${Uri.encodeComponent(key)}';

  /// Points at the entry by [ServiceItem.key] rather than carrying it in
  /// `extra`, so preparing a sermon survives the app being backgrounded.
  final String itemKey;

  @override
  ConsumerState<ServicePointEditorPage> createState() => _ServicePointEditorPageState();
}

class _ServicePointEditorPageState extends ConsumerState<ServicePointEditorPage> {
  late final TextEditingController _titleController;
  late final OutlineEditingController _notesController;

  /// Captured up front because [dispose] is where the fields are saved, and
  /// `ref` must not be read once the element is being torn down.
  late final ServiceOrderController _order;

  Timer? _debounce;

  /// Set while the outline's citations are being looked up.
  bool _resolving = false;

  @override
  void initState() {
    super.initState();
    _order = ref.read(serviceOrderProvider.notifier);
    final item = _order.byKey(widget.itemKey);
    _titleController = TextEditingController(text: item?.title ?? '');
    _notesController = OutlineEditingController(text: item?.notes ?? '');
    _notesController.addListener(_onOutlineChanged);
  }

  @override
  void dispose() {
    _debounce?.cancel();

    // Saved on the way out rather than behind a button: leaving a screen by
    // the back gesture is how phones are used, and losing a sermon outline
    // to it would be unforgivable.
    //
    // Deferred to the next frame, and reading from values captured here,
    // because writing during `dispose` modifies a provider while the tree is
    // being torn down — which Riverpod throws on, meaning the write that was
    // supposed to be the safety net was the one edit that never landed.
    final order = _order;
    final key = widget.itemKey;
    final title = _titleController.text;
    final notes = _notesController.text;
    WidgetsBinding.instance.addPostFrameCallback((_) => _write(order, key, title, notes));

    _titleController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  /// Resolves after typing stops rather than on every keystroke.
  ///
  /// Each lookup reads a book file, and a reference is wrong for most of the
  /// time it takes to type it — "Efesios 2" is a whole chapter on the way to
  /// "Efesios 2:8".
  void _onOutlineChanged() {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 600), _resolveCitations);
  }

  void _persistFields() =>
      _write(_order, widget.itemKey, _titleController.text, _notesController.text);

  /// Writes the fields onto the point, or does nothing if it is no longer in
  /// the order.
  ///
  /// Static and given everything it needs, so the save scheduled from
  /// `dispose` can run after this State is gone.
  static void _write(ServiceOrderController order, String key, String title, String notes) {
    final item = order.byKey(key);
    if (item == null) return;

    final trimmed = title.trim();
    order.update(item.copyWith(
      // An emptied name would leave a nameless row in the order; the point
      // keeps the one it had.
      title: trimmed.isEmpty ? item.title : trimmed,
      notes: notes,
    ));
  }

  Future<void> _resolveCitations() async {
    _persistFields();

    final item = _order.byKey(widget.itemKey);
    if (item == null) return;

    setState(() => _resolving = true);
    final citations = await ref.read(noteCitationsProvider)(
      _notesController.text,
      item.noteCitations,
    );
    if (!mounted) return;
    setState(() => _resolving = false);

    final current = _order.byKey(widget.itemKey);
    if (current == null) return;
    _order.update(current.copyWith(noteCitations: citations));
  }

  /// Produces this point's sheet as a PDF.
  ///
  /// Resolves first and re-reads the point afterwards: pressing the button
  /// with the cursor still in the outline used to produce the last saved
  /// version, and a sheet must never disagree with what is on screen.
  Future<void> _sheet(
    Future<void> Function(BuildContext, {required List<ServiceItem> items, String? heading})
        produce,
  ) async {
    _debounce?.cancel();
    await _resolveCitations();
    if (!mounted) return;

    final item = _order.byKey(widget.itemKey);
    if (item == null) return;

    await produce(context, items: [item], heading: item.title);
  }

  /// Opens another point of the order, saving this one on the way out.
  ///
  /// Replaces rather than stacks: walking the order back and forth while
  /// preparing would otherwise pile up a screen per visit, and the back
  /// gesture would crawl through all of them instead of returning to the
  /// order.
  Future<void> _goToPoint(String key) async {
    if (key == widget.itemKey) return;

    _debounce?.cancel();
    await _resolveCitations();
    if (!mounted) return;

    context.pushReplacement(ServicePointEditorPage.routeFor(key));
  }

  /// Takes the point out of the order and leaves, offering it back.
  ///
  /// No confirmation dialog: undo is the better answer to a destructive tap,
  /// because it costs nothing when you meant it and everything is recovered
  /// when you did not — including the outline, which the dialog would have
  /// made you promise to lose before showing you it was gone.
  void _remove(ServiceItem item) {
    final index = ref.read(serviceItemsProvider).indexWhere((it) => it.key == item.key);
    final messenger = ScaffoldMessenger.of(context);

    _debounce?.cancel();
    _order.remove(item.key);
    context.pop();

    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(
        content: Text('${item.title} quitado'),
        action: SnackBarAction(
          label: 'Deshacer',
          // Back to where it was, not to the end: a point restored into the
          // wrong place in the service is not really restored.
          onPressed: () => _order.restore(item, index < 0 ? 0 : index),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final item = ref.watch(serviceItemProvider(widget.itemKey));

    // The point was removed from the order on another screen.
    if (item == null) {
      return Scaffold(
        appBar: AppBar(leading: const AppBackButton(fallbackLocation: ServiceOrderPage.route)),
        body: const Center(child: Text('Este punto ya no está en el orden.')),
      );
    }

    final colorScheme = Theme.of(context).colorScheme;
    // A hymn's title and a saved verse's reference came with the content and
    // are not the leader's to rewrite; a moment is named by whoever made it.
    final canRename = item.kind == ServiceItemKind.moment;

    return Scaffold(
      appBar: AppBar(
        leading: const AppBackButton(fallbackLocation: ServiceOrderPage.route),
        title: Text(item.kind.label),
        actions: [
          IconButton(
            icon: const Icon(Icons.picture_as_pdf_outlined),
            tooltip: 'Descargar este punto en PDF',
            onPressed: () => _sheet(downloadServiceSheet),
          ),
          PopupMenuButton<_PointAction>(
            tooltip: 'Más opciones',
            onSelected: (action) => switch (action) {
              _PointAction.open => context.push(item.route!),
              _PointAction.remove => _remove(item),
            },
            itemBuilder: (context) => [
              if (item.route != null)
                const PopupMenuItem(
                  value: _PointAction.open,
                  child: ListTile(
                    leading: Icon(Icons.open_in_new),
                    title: Text('Abrir en el lector'),
                    contentPadding: EdgeInsets.zero,
                  ),
                ),
              const PopupMenuItem(
                value: _PointAction.remove,
                child: ListTile(
                  leading: Icon(Icons.delete_outline),
                  title: Text('Quitar del orden'),
                  contentPadding: EdgeInsets.zero,
                ),
              ),
            ],
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 40),
        children: [
          _OrderStrip(currentKey: item.key, onTap: _goToPoint),
          const SizedBox(height: 18),
          if (canRename)
            TextField(
              controller: _titleController,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                labelText: 'Punto del culto',
                border: OutlineInputBorder(),
              ),
            )
          else
            Text(
              item.title,
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700, height: 1.25),
            ),
          if (item.slides.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              '${item.slides.length} '
              '${item.slides.length == 1 ? 'pantalla' : 'pantallas'} de su propio texto',
              style: TextStyle(fontSize: 12, color: colorScheme.onSurfaceVariant),
            ),
          ],
          const SizedBox(height: 24),
          const _SectionLabel(
            title: 'Bosquejo',
            hint: 'Redacta el punto tal como lo vas a dirigir. Las referencias '
                'que incluyas se resaltan al reconocerlas, y su texto se añade '
                'a la hoja y al modo púlpito.',
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _notesController,
            minLines: 6,
            // Unbounded on purpose: the field grows with the outline and the
            // page scrolls, instead of the outline scrolling inside a box.
            // A sermon is written by looking at its structure, and a box that
            // shows six lines hides the two sections you are building on.
            maxLines: null,
            textCapitalization: TextCapitalization.sentences,
            keyboardType: TextInputType.multiline,
            // Set in the same serif the app reads scripture and hymns in.
            // A sermon is written to be read aloud, and it is worth writing
            // in the face it will be read in rather than in the interface's.
            style: TextStyle(
              fontSize: 15.5,
              height: 1.65,
              fontFamilyFallback: AppTheme.scriptureFontFallback,
            ),
            decoration: InputDecoration(
              // Says what to do first and what is possible second: an empty
              // box that only shows an example leaves you copying the
              // example instead of writing your own.
              // Names the separator and then only shows it, with the examples
              // divided by a middle dot: a list of citations separated by
              // commas is exactly where the comma would be mistaken for part
              // of a reference.
              hintText: 'Escribe tu bosquejo acá.\n\n'
                  'Incluye las referencias dentro del texto, con dos puntos '
                  'entre capítulo y versículo: Efesios 2:8 · Salmos 23 · '
                  '1 Co 13:4-7. Se reconocen automáticamente.',
              hintMaxLines: 5,
              hintStyle: TextStyle(
                fontSize: 14,
                height: 1.6,
                fontStyle: FontStyle.italic,
                color: colorScheme.onSurfaceVariant.withValues(alpha: 0.7),
              ),
              border: const OutlineInputBorder(),
              contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
            ),
          ),
          const SizedBox(height: 22),
          _SheetPreview(item: item, resolving: _resolving),
        ],
      ),
    );
  }
}

/// The point exactly as it will be printed and projected.
///
/// Not a list of the citations found — the sheet itself, with each verse set
/// under the line that names it. What you check before printing and what you
/// get when you print are then the same thing, so there is nothing left to
/// be surprised by on paper.
class _SheetPreview extends StatelessWidget {
  const _SheetPreview({required this.item, required this.resolving});

  final ServiceItem item;
  final bool resolving;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final lines = sheetLines(item);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: _SectionLabel(
                title: 'Así quedará',
                hint: item.noteCitations.isEmpty
                    ? 'Cada versículo saldrá debajo de la línea que lo cita.'
                    : '${item.noteCitations.length} '
                        '${item.noteCitations.length == 1 ? 'cita lista' : 'citas listas'} '
                        'para el papel y para el púlpito.',
              ),
            ),
            if (resolving)
              const SizedBox(
                  width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2)),
          ],
        ),
        const SizedBox(height: 12),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
          decoration: BoxDecoration(
            color: AppTheme.panelBackground(colorScheme),
            borderRadius: BorderRadius.circular(AppTheme.radiusSmall),
            border: Border.all(color: colorScheme.outlineVariant.withValues(alpha: 0.5)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                item.title,
                style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800),
              ),
              if (lines.isEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(
                    'Sin bosquejo todavía.',
                    style: TextStyle(fontSize: 13, color: colorScheme.onSurfaceVariant),
                  ),
                ),
              for (final line in lines) ..._line(context, line),
            ],
          ),
        ),
      ],
    );
  }

  List<Widget> _line(BuildContext context, SheetLine line) {
    final colorScheme = Theme.of(context).colorScheme;
    final text = line.text.trim();

    return [
      if (text.isEmpty && line.citations.isEmpty)
        const SizedBox(height: 8)
      else if (text.isNotEmpty)
        Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Text(text, style: const TextStyle(fontSize: 13.5, height: 1.4)),
        ),
      for (final citation in line.citations)
        Padding(
          padding: const EdgeInsets.fromLTRB(14, 6, 0, 2),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (citation.label != null) _ReferenceHeading(label: citation.label!),
              Text(
                citation.text,
                style: TextStyle(
                  fontSize: 13,
                  height: 1.5,
                  fontFamilyFallback: AppTheme.scriptureFontFallback,
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
    ];
  }
}

/// The whole order, laid out above the point being prepared, with this one
/// marked and every other one a tap away.
///
/// A sermon is not written in isolation: what goes before it and after it is
/// half of what decides how it opens and how long it runs. Preparing the
/// preaching without being able to see that the meeting starts with a prayer
/// and ends with a hymn meant holding the order in your head, or leaving the
/// screen to check and losing your place.
class _OrderStrip extends ConsumerWidget {
  const _OrderStrip({required this.currentKey, required this.onTap});

  final String currentKey;
  final ValueChanged<String> onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final items = ref.watch(serviceItemsProvider);
    final colorScheme = Theme.of(context).colorScheme;

    // Nothing to place the point among.
    if (items.length < 2) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'ORDEN DEL CULTO',
          style: TextStyle(
            fontSize: 10,
            fontWeight: FontWeight.w800,
            letterSpacing: 1.4,
            color: colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 8),
        // Wrapped rather than scrolled sideways: the point of the strip is
        // seeing the whole service at once, and a row that runs off the edge
        // hides exactly the points furthest from this one.
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            for (var index = 0; index < items.length; index++)
              _OrderPill(
                position: index + 1,
                title: items[index].title,
                current: items[index].key == currentKey,
                onTap: () => onTap(items[index].key),
              ),
          ],
        ),
      ],
    );
  }
}

class _OrderPill extends StatelessWidget {
  const _OrderPill({
    required this.position,
    required this.title,
    required this.current,
    required this.onTap,
  });

  final int position;
  final String title;
  final bool current;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final borderRadius = BorderRadius.circular(20);

    return Material(
      color: current ? colorScheme.primaryContainer : AppTheme.panelBackground(colorScheme),
      borderRadius: borderRadius,
      child: InkWell(
        onTap: current ? null : onTap,
        borderRadius: borderRadius,
        child: Container(
          constraints: const BoxConstraints(maxWidth: 190),
          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
          decoration: BoxDecoration(
            borderRadius: borderRadius,
            border: Border.all(
              color:
                  current ? colorScheme.primary : colorScheme.outlineVariant.withValues(alpha: 0.6),
            ),
          ),
          child: Text(
            '$position. $title',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 12,
              fontWeight: current ? FontWeight.w800 : FontWeight.w500,
              color: current ? colorScheme.onPrimaryContainer : colorScheme.onSurfaceVariant,
            ),
          ),
        ),
      ),
    );
  }
}

/// A reference set the way it reads best: the book in bold, the chapter and
/// verses in italic beside it.
class _ReferenceHeading extends StatelessWidget {
  const _ReferenceHeading({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final parts = splitReferenceLabel(label);

    return Padding(
      padding: const EdgeInsets.only(bottom: 2),
      child: Text.rich(
        TextSpan(
          style: TextStyle(fontSize: 12.5, color: colorScheme.primary),
          children: [
            TextSpan(text: parts.book, style: const TextStyle(fontWeight: FontWeight.w800)),
            if (parts.numbers.isNotEmpty)
              TextSpan(
                text: ' ${parts.numbers}',
                style: const TextStyle(fontStyle: FontStyle.italic),
              ),
          ],
        ),
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel({required this.title, required this.hint});

  final String title;
  final String hint;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title.toUpperCase(),
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w800,
            letterSpacing: 1.4,
            color: colorScheme.primary,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          hint,
          style: TextStyle(fontSize: 12.5, height: 1.4, color: colorScheme.onSurfaceVariant),
        ),
      ],
    );
  }
}
