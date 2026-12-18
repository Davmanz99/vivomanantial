import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../../../core/services/share_service.dart';
import '../../domain/verse_note.dart';
import '../providers/verse_notes_providers.dart';

/// The ways of getting notes on verses to someone else.
class SendNotesSheet extends StatelessWidget {
  const SendNotesSheet({required this.notes, super.key});

  final List<VerseNote> notes;

  /// A QR code past this is too dense for a phone to read off a screen.
  static const _maxQrLength = 1200;

  static Future<void> show(BuildContext context, List<VerseNote> notes) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => SendNotesSheet(notes: notes),
    );
  }

  bool get _single => notes.length == 1;

  String get _title =>
      _single ? 'Nota de ${notes.single.label}' : '${notes.length} notas de versículos';

  String _asText() => ShareService.compose(
        heading: _single ? 'MI NOTA · ${notes.single.label}' : 'MIS NOTAS',
        body: _single
            ? notes.single.text
            : [for (final note in notes) '${note.label}\n${note.text}'].join('\n\n'),
      );

  void _showQr(BuildContext context, String url) {
    final navigator = Navigator.of(context)..pop();
    showDialog<void>(
      context: navigator.context,
      builder: (context) => AlertDialog(
        title: Text(_title),
        content: SizedBox(
          width: 280,
          height: 280,
          child: QrImageView(data: url, backgroundColor: Colors.white),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cerrar')),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final url = notesCopyUrl(notes);

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.only(bottom: 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
              child: Text(_title, style: Theme.of(context).textTheme.titleLarge),
            ),
            if (url == null)
              const Padding(
                padding: EdgeInsets.fromLTRB(16, 0, 16, 8),
                child: Text('Ocupan demasiado para un enlace. Envíalas como texto.'),
              )
            else ...[
              ListTile(
                leading: const Icon(Icons.send_outlined),
                title: const Text('Enviar a la app'),
                subtitle: const Text(
                  'Un enlace que se abre en Vivo Manantial, para guardarla allí. '
                  'No hace falta cuenta.',
                ),
                onTap: () {
                  Navigator.of(context).pop();
                  ShareService.share('$_title\nPara abrir en Vivo Manantial:\n$url',
                      subject: _title);
                },
              ),
              ListTile(
                leading: const Icon(Icons.copy),
                title: const Text('Copiar el enlace'),
                onTap: () async {
                  final messenger = ScaffoldMessenger.of(context);
                  Navigator.of(context).pop();
                  await ShareService.copy(url);
                  messenger.showSnackBar(const SnackBar(content: Text('Enlace copiado')));
                },
              ),
              if (url.length <= _maxQrLength)
                ListTile(
                  leading: const Icon(Icons.qr_code),
                  title: const Text('Mostrar código QR'),
                  subtitle: const Text('Para abrirla con la cámara de un teléfono.'),
                  onTap: () => _showQr(context, url),
                ),
            ],
            ListTile(
              leading: const Icon(Icons.notes),
              title: const Text('Enviar como texto'),
              subtitle: const Text('Para leerla en el mensaje, sin abrir nada.'),
              onTap: () {
                Navigator.of(context).pop();
                ShareService.share(_asText(), subject: _title);
              },
            ),
          ],
        ),
      ),
    );
  }
}
