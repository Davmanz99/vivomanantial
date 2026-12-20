import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../shared/widgets/app_back_button.dart';
import '../../domain/entities/quiz.dart';
import '../providers/quiz_providers.dart';
import '../widgets/quiz_widgets.dart';

/// Writing a quiz: its details, then its questions one card at a time.
///
/// Saving as a draft accepts anything, so a half-written quiz is never lost;
/// marking it ready checks it can actually be played.
class QuizEditorPage extends ConsumerStatefulWidget {
  const QuizEditorPage({this.quizId, super.key});

  static const route = '/quizzes/editar';
  static String routeFor(String id) => '$route?id=${Uri.encodeQueryComponent(id)}';

  /// Null for a new quiz.
  final String? quizId;

  @override
  ConsumerState<QuizEditorPage> createState() => _QuizEditorPageState();
}

/// A question while it's being edited, with an id that stays put when the
/// questions around it are added or removed, so each card keeps its fields.
class _Draft {
  _Draft(this.uid, this.item);

  final int uid;
  QuizItem item;
}

class _QuizEditorPageState extends ConsumerState<QuizEditorPage> {
  final _title = TextEditingController();
  final _description = TextEditingController();
  final _church = TextEditingController();
  int _seconds = defaultSecondsPerQuestion;
  QuizStatus _status = QuizStatus.draft;
  String? _id;
  final _drafts = <_Draft>[];
  int _nextUid = 0;

  bool _loading = true;
  bool _saving = false;
  String? _loadError;

  @override
  void initState() {
    super.initState();
    _id = widget.quizId;
    _load();
  }

  @override
  void dispose() {
    _title.dispose();
    _description.dispose();
    _church.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final repository = ref.read(quizRepositoryProvider);
    try {
      if (repository == null) throw 'Los quizzes necesitan conexión.';
      if (_id == null) {
        _church.text = await repository.myChurch() ?? '';
        _drafts.add(_Draft(_nextUid++, const QuizItem.empty()));
      } else {
        final quiz = await repository.load(_id!);
        _title.text = quiz.title;
        _description.text = quiz.description;
        _church.text = quiz.church;
        _seconds = secondsChoices.contains(quiz.secondsPerQuestion)
            ? quiz.secondsPerQuestion
            : defaultSecondsPerQuestion;
        _status = quiz.status;
        for (final item in quiz.questions) {
          _drafts.add(_Draft(_nextUid++, item));
        }
      }
    } catch (error) {
      _loadError = '$error';
    }
    if (mounted) setState(() => _loading = false);
  }

  Quiz get _quiz => Quiz(
        id: _id,
        title: _title.text,
        description: _description.text,
        church: _church.text,
        secondsPerQuestion: _seconds,
        status: _status,
        questions: [for (final draft in _drafts) draft.item],
      );

  Future<void> _save({required bool ready}) async {
    final quiz = _quiz.copyWith(status: ready ? QuizStatus.ready : QuizStatus.draft);
    if (ready) {
      final problems = quizProblems(quiz);
      if (problems.isNotEmpty) {
        await showDialog<void>(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('Falta poco'),
            content: Text(problems.map((p) => '• $p').join('\n')),
            actions: [
              FilledButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Entendido'),
              ),
            ],
          ),
        );
        return;
      }
    } else if (quiz.title.trim().isEmpty) {
      showQuizError(context, 'Ponle al menos un título para guardarlo.');
      return;
    }

    setState(() => _saving = true);
    final repository = ref.read(quizRepositoryProvider)!;
    try {
      _id = await repository.save(quiz);
      _status = quiz.status;
      if (quiz.church.trim().isNotEmpty) {
        // Remembered for the next quiz; not worth failing the save over.
        try {
          await repository.saveChurch(quiz.church);
        } catch (_) {}
      }
      ref.invalidate(myQuizzesProvider);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(ready ? 'Quiz listo para jugar.' : 'Borrador guardado.'),
      ));
      if (ready) Navigator.of(context).pop();
    } catch (error) {
      if (mounted) showQuizError(context, error);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  void _update(_Draft draft, QuizItem item) => setState(() => draft.item = item);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: const AppBackButton(fallbackLocation: '/quizzes'),
        title: Text(widget.quizId == null ? 'Nuevo quiz' : 'Editar quiz'),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _loadError != null
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text(_loadError!, textAlign: TextAlign.center),
                  ),
                )
              : _form(context),
      bottomNavigationBar: _loading || _loadError != null
          ? null
          : SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                child: Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: _saving ? null : () => _save(ready: false),
                        child: const Text('Guardar borrador'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: FilledButton(
                        onPressed: _saving ? null : () => _save(ready: true),
                        child: const Text('Listo para jugar'),
                      ),
                    ),
                  ],
                ),
              ),
            ),
    );
  }

  Widget _form(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      children: [
        TextField(
          controller: _title,
          maxLength: 120,
          textCapitalization: TextCapitalization.sentences,
          decoration: const InputDecoration(labelText: 'Título', hintText: 'Ej.: Los profetas'),
        ),
        const SizedBox(height: 8),
        TextField(
          controller: _description,
          maxLength: 500,
          minLines: 2,
          maxLines: 4,
          textCapitalization: TextCapitalization.sentences,
          decoration: const InputDecoration(labelText: 'Descripción (opcional)'),
        ),
        const SizedBox(height: 8),
        TextField(
          controller: _church,
          maxLength: 80,
          textCapitalization: TextCapitalization.words,
          decoration: const InputDecoration(labelText: 'Iglesia'),
        ),
        const SizedBox(height: 8),
        DropdownButtonFormField<int>(
          initialValue: _seconds,
          decoration: const InputDecoration(labelText: 'Tiempo por pregunta'),
          items: [
            for (final seconds in secondsChoices)
              DropdownMenuItem(value: seconds, child: Text('$seconds segundos')),
          ],
          onChanged: (value) => setState(() => _seconds = value ?? _seconds),
        ),
        const SizedBox(height: 24),
        Text(
          'PREGUNTAS (${_drafts.length})',
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            letterSpacing: 1.2,
            color: scheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 10),
        for (var i = 0; i < _drafts.length; i++) ...[
          _QuestionCard(
            key: ValueKey(_drafts[i].uid),
            number: i + 1,
            draft: _drafts[i],
            onChanged: (item) => _update(_drafts[i], item),
            onRemove: _drafts.length == 1 ? null : () => setState(() => _drafts.removeAt(i)),
          ),
          const SizedBox(height: 12),
        ],
        OutlinedButton.icon(
          icon: const Icon(Icons.add),
          label: const Text('Agregar pregunta'),
          onPressed: () => setState(() => _drafts.add(_Draft(_nextUid++, const QuizItem.empty()))),
        ),
      ],
    );
  }
}

class _QuestionCard extends StatelessWidget {
  const _QuestionCard({
    required this.number,
    required this.draft,
    required this.onChanged,
    required this.onRemove,
    super.key,
  });

  final int number;
  final _Draft draft;
  final ValueChanged<QuizItem> onChanged;
  final VoidCallback? onRemove;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final item = draft.item;
    final isTrueFalse = item.kind == QuizItemKind.trueFalse;

    return Container(
      padding: const EdgeInsets.fromLTRB(14, 8, 8, 14),
      decoration: BoxDecoration(
        color: AppTheme.panelBackground(scheme),
        borderRadius: BorderRadius.circular(AppTheme.radius),
        border: Border.all(color: scheme.outlineVariant.withValues(alpha: 0.5)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Text(
                'Pregunta $number',
                style: TextStyle(fontWeight: FontWeight.w800, color: scheme.onSurface),
              ),
              const Spacer(),
              IconButton(
                icon: const Icon(Icons.delete_outline),
                tooltip: 'Quitar pregunta',
                onPressed: onRemove,
              ),
            ],
          ),
          SegmentedButton<QuizItemKind>(
            segments: [
              for (final kind in QuizItemKind.values)
                ButtonSegment(value: kind, label: Text(kind.label)),
            ],
            selected: {item.kind},
            showSelectedIcon: false,
            onSelectionChanged: (kinds) => onChanged(item.withKind(kinds.first)),
          ),
          const SizedBox(height: 12),
          Padding(
            padding: const EdgeInsets.only(right: 6),
            child: TextFormField(
              initialValue: item.prompt,
              maxLength: 300,
              minLines: 1,
              maxLines: 3,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(labelText: 'Pregunta'),
              onChanged: (text) => onChanged(draft.item.copyWith(prompt: text)),
            ),
          ),
          _ImageField(
            image: item.image,
            onChanged: (image) => onChanged(draft.item.copyWith(image: image)),
          ),
          const SizedBox(height: 10),
          Text(
            'Toca el círculo de la respuesta correcta.',
            style: TextStyle(fontSize: 12.5, color: scheme.onSurfaceVariant),
          ),
          const SizedBox(height: 4),
          RadioGroup<int>(
            groupValue: item.correctIndex,
            onChanged: (value) => onChanged(draft.item.copyWith(correctIndex: value)),
            child: Column(
              children: [
                for (var i = 0; i < item.options.length; i++)
                  Row(
                    children: [
                      Radio<int>(value: i),
                      Expanded(
                        child: isTrueFalse
                            ? Padding(
                                padding: const EdgeInsets.symmetric(vertical: 12),
                                child: Text(item.options[i], style: const TextStyle(fontSize: 16)),
                              )
                            : TextFormField(
                                // Rebuilt when answers are added or removed, so each
                                // field shows the answer now at its position.
                                key: ValueKey('${draft.uid}-$i-${item.options.length}'),
                                initialValue: item.options[i],
                                maxLength: 120,
                                decoration: InputDecoration(
                                  hintText: 'Respuesta ${i + 1}',
                                  counterText: '',
                                ),
                                onChanged: (text) {
                                  final options = List.of(draft.item.options)..[i] = text;
                                  onChanged(draft.item.copyWith(options: options));
                                },
                              ),
                      ),
                      if (!isTrueFalse)
                        IconButton(
                          icon: const Icon(Icons.close),
                          tooltip: 'Quitar respuesta',
                          onPressed: item.options.length <= minOptions
                              ? null
                              : () {
                                  final options = List.of(item.options)..removeAt(i);
                                  var correct = item.correctIndex;
                                  if (correct == i) {
                                    correct = 0;
                                  } else if (correct > i) {
                                    correct--;
                                  }
                                  onChanged(item.copyWith(options: options, correctIndex: correct));
                                },
                        ),
                    ],
                  ),
              ],
            ),
          ),
          if (!isTrueFalse && item.options.length < maxOptions)
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                icon: const Icon(Icons.add),
                label: const Text('Agregar respuesta'),
                onPressed: () => onChanged(item.copyWith(options: [...item.options, ''])),
              ),
            ),
          const SizedBox(height: 4),
          Padding(
            padding: const EdgeInsets.only(right: 6),
            child: TextFormField(
              initialValue: item.reference ?? '',
              maxLength: 60,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                labelText: 'Cita bíblica (opcional)',
                hintText: 'Ej.: Juan 3:16',
                prefixIcon: Icon(Icons.menu_book_outlined),
              ),
              onChanged: (text) => onChanged(draft.item.copyWith(reference: text)),
            ),
          ),
        ],
      ),
    );
  }
}

/// The question's picture: one of the app's drawings, or a link to any other.
class _ImageField extends StatelessWidget {
  const _ImageField({required this.image, required this.onChanged});

  final String? image;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    final hasImage = image != null && image!.trim().isNotEmpty;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (hasImage) QuizImage(image, height: 140),
        Wrap(
          spacing: 8,
          children: [
            OutlinedButton.icon(
              icon: const Icon(Icons.image_outlined),
              label: Text(hasImage ? 'Cambiar imagen' : 'Agregar imagen'),
              onPressed: () => _pick(context),
            ),
            if (hasImage)
              TextButton(onPressed: () => onChanged(''), child: const Text('Quitar imagen')),
          ],
        ),
      ],
    );
  }

  Future<void> _pick(BuildContext context) async {
    final picked = await showModalBottomSheet<String>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (context) => Padding(
        padding: EdgeInsets.fromLTRB(16, 0, 16, MediaQuery.viewInsetsOf(context).bottom + 16),
        child: SizedBox(
          height: MediaQuery.sizeOf(context).height * 0.7,
          child: Column(
            children: [
              TextField(
                keyboardType: TextInputType.url,
                maxLength: 300,
                decoration: const InputDecoration(
                  labelText: 'Enlace de una imagen',
                  hintText: 'https://…',
                  helperText: 'Pégalo y presiona Enter, o toca un dibujo.',
                  counterText: '',
                ),
                onSubmitted: (link) => Navigator.pop(context, link.trim()),
              ),
              const SizedBox(height: 14),
              Expanded(
                child: GridView.extent(
                  maxCrossAxisExtent: 190,
                  childAspectRatio: 2,
                  mainAxisSpacing: 10,
                  crossAxisSpacing: 10,
                  children: [
                    for (final entry in quizDrawings.entries)
                      Tooltip(
                        message: entry.value,
                        child: InkWell(
                          onTap: () => Navigator.pop(context, quizDrawingUrl(entry.key)),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(10),
                            child: Image.network(
                              quizDrawingUrl(entry.key),
                              fit: BoxFit.cover,
                              semanticLabel: entry.value,
                              errorBuilder: (context, error, stack) =>
                                  Center(child: Text(entry.value)),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
    if (picked != null) onChanged(picked);
  }
}
