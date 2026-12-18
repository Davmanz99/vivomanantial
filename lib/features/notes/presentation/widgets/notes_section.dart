import 'dart:async';

import 'package:flutter/foundation.dart'
    show TargetPlatform, defaultTargetPlatform, kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/services/share_service.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/date_utils.dart';
import '../../../../shared/widgets/reader_chrome.dart';
import '../../../../shared/widgets/section_heading.dart';
import '../../../../shared/widgets/share_button.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../../../bible/presentation/providers/bible_providers.dart';
import '../providers/notes_providers.dart';

/// The apuntes editor shown at the foot of a lesson or an Expositor class.
///
/// Deliberately built on the reader chrome rather than as a plain form: the
/// same [ReaderToolbar] in the same place, the same shared reading size the
/// Bible and the hymnal use, and saving from the toolbar rather than from the
/// app bar. Someone taking notes in class is usually the same person who
/// enlarged the type to read a psalm — the note they write should not come
/// back smaller than everything else.
class NotesSection extends ConsumerStatefulWidget {
  const NotesSection({
    required this.contentKey,
    required this.title,
    this.heading = 'Mis apuntes',
    this.hintText = 'Escribe aquí tus apuntes de esta clase…',
    this.onShare,
    super.key,
  });

  /// Identifies the lesson or class the apuntes belong to — the same
  /// `type#id` key the saved list uses.
  final String contentKey;

  /// What the note is about, used as the heading when it is shared.
  final String title;

  final String heading;

  final String hintText;

  /// Takes over from sharing the plain text, for notes that can also be sent
  /// to another copy of the app.
  final void Function(String text)? onShare;

  @override
  ConsumerState<NotesSection> createState() => _NotesSectionState();
}

class _NotesSectionState extends ConsumerState<NotesSection> {
  final _controller = TextEditingController();

  /// The text as it is stored. Kept alongside the controller so the section
  /// can tell edited from saved without touching the repository on every
  /// keystroke.
  String _savedText = '';

  /// Keeps what was typed shortly after the reader pauses, so closing the
  /// window loses nothing.
  Timer? _autosave;

  static const _autosaveDelay = Duration(milliseconds: 1500);

  /// Held from `initState` so the note can still be written on the way out —
  /// `ref` is no longer usable once the widget is being disposed.
  late final NotesController _notes;

  @override
  void initState() {
    super.initState();
    _notes = ref.read(notesProvider.notifier);
    _savedText = _notes.noteFor(widget.contentKey)?.text ?? '';
    _controller
      ..text = _savedText
      ..addListener(_onTextChanged);
  }

  @override
  void didUpdateWidget(NotesSection oldWidget) {
    super.didUpdateWidget(oldWidget);
    // The screen was reused for another lesson: bank whatever was being
    // written before swapping in the new note.
    if (oldWidget.contentKey != widget.contentKey) {
      _persistLater(oldWidget.contentKey, _controller.text);
      _savedText = _notes.noteFor(widget.contentKey)?.text ?? '';
      _controller.text = _savedText;
    }
  }

  @override
  void dispose() {
    _autosave?.cancel();
    // Leaving the screen must not throw away what was typed. The explicit
    // "Guardar" button is there to confirm the note is kept, not to be the
    // only way it survives — going back is too easy a gesture to punish.
    _persistLater(widget.contentKey, _controller.text);
    _controller
      ..removeListener(_onTextChanged)
      ..dispose();
    super.dispose();
  }

  bool get _isDirty => _controller.text.trim() != _savedText;

  void _onTextChanged() {
    // Only the edited/saved boundary changes what is on screen, so redraw at
    // the crossing rather than on every character.
    final dirty = _isDirty;
    _autosave?.cancel();
    // Not while empty: that deletes the note, and whoever cleared the text may
    // be about to write it again.
    if (dirty && _controller.text.trim().isNotEmpty) {
      _autosave = Timer(_autosaveDelay, _keep);
    }
    if (dirty != _wasDirty) {
      _wasDirty = dirty;
      setState(() {});
    }
  }

  bool _wasDirty = false;

  /// Writes [text] under [contentKey] if it differs from what is stored.
  void _persist(String contentKey, String text) {
    final trimmed = text.trim();
    if (trimmed == (_notes.noteFor(contentKey)?.text ?? '')) return;
    _notes.write(contentKey, trimmed);
  }

  /// The same write, moved off the current pass through the tree.
  ///
  /// The automatic saves happen in `dispose` and `didUpdateWidget`, both of
  /// which run while Flutter is building; writing to a provider there is what
  /// Riverpod refuses. [text] is captured now because the controller is about
  /// to be disposed.
  void _persistLater(String contentKey, String text) {
    // Untouched here: if what is stored differs by now, it came from somewhere
    // else — the account, a note someone sent — and must not be undone.
    if (text.trim() == _savedText) return;
    if (text.trim() == (_notes.noteFor(contentKey)?.text ?? '')) return;
    Future.microtask(() => _persist(contentKey, text));
  }

  void _keep() {
    _autosave?.cancel();
    setState(() {
      _savedText = _controller.text.trim();
      _wasDirty = false;
    });
    _persist(widget.contentKey, _savedText);
  }

  void _save() {
    final kept = _controller.text.trim().isNotEmpty;
    _keep();

    final messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(
        content: Text(kept ? 'Apuntes guardados' : 'Apuntes eliminados'),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  String _shareText() => ShareService.compose(
        body: _controller.text.trim(),
        heading: 'MIS APUNTES · ${widget.title}',
      );

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    // The same size the scripture and the hymn lyrics are read at.
    final fontSize = ref.watch(readerFontSizeProvider);

    final note = ref.watch(noteProvider(widget.contentKey));
    // Written elsewhere while open here, such as on another device.
    ref.listen(noteProvider(widget.contentKey), (_, stored) {
      final text = stored?.text ?? '';
      if (_isDirty || text == _savedText) return;
      _savedText = text;
      _controller.text = text;
    });
    final hasText = _controller.text.trim().isNotEmpty;

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 18),
      decoration: BoxDecoration(
        color: AppTheme.panelBackground(colorScheme),
        borderRadius: BorderRadius.circular(AppTheme.radius),
        border: Border.all(color: colorScheme.outlineVariant.withValues(alpha: 0.5)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SectionHeading(title: widget.heading),
          const SizedBox(height: 4),
          Text(
            _statusLine(note?.updatedAt),
            style: TextStyle(fontSize: 12.5, color: colorScheme.onSurfaceVariant),
          ),
          const SizedBox(height: 14),
          // No zoom here: the lesson's own toolbar at the top of the screen
          // already sets the shared reading size, and this editor grows with
          // it. Two zooms on one screen would only look like two settings.
          ReaderToolbar(
            actions: [
              IconButton(
                icon: Icon(
                  _isDirty ? Icons.save_outlined : Icons.check,
                  size: 21,
                  color: _isDirty ? colorScheme.primary : null,
                ),
                tooltip: 'Guardar apuntes',
                onPressed: _isDirty ? _save : null,
              ),
              ShareButton(
                textBuilder: _shareText,
                subject: widget.title,
                enabled: hasText,
                onPressed: widget.onShare == null
                    ? null
                    : () => widget.onShare!(_controller.text.trim()),
              ),
            ],
          ),
          const SizedBox(height: 14),
          TextField(
            controller: _controller,
            minLines: 5,
            maxLines: null,
            keyboardType: TextInputType.multiline,
            textCapitalization: TextCapitalization.sentences,
            style: TextStyle(
              fontSize: fontSize,
              height: 1.6,
              fontFamilyFallback: AppTheme.scriptureFontFallback,
              color: colorScheme.onSurface,
            ),
            decoration: InputDecoration(
              hintText: widget.hintText,
            ),
          ),
        ],
      ),
    );
  }

  String _statusLine(DateTime? updatedAt) {
    if (_isDirty) return 'Cambios sin guardar';
    if (updatedAt == null) {
      if (ref.watch(authUserProvider) != null) {
        return 'Solo tú ves estos apuntes; se guardan en tu cuenta.';
      }
      final where = kIsWeb
          ? 'este navegador'
          : defaultTargetPlatform == TargetPlatform.windows
              ? 'este equipo'
              : 'este teléfono';
      return 'Solo tú ves estos apuntes; se guardan en $where. '
          'Entra con tu cuenta para verlos en tus otros dispositivos.';
    }
    final month = spanishMonths[updatedAt.month - 1];
    final time = '${updatedAt.hour.toString().padLeft(2, '0')}:'
        '${updatedAt.minute.toString().padLeft(2, '0')}';
    return 'Guardado el ${updatedAt.day} de $month · $time';
  }
}
