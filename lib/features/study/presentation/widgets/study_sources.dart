import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

typedef _Source = ({String name, String what, String licence, String url});

const _sources = <_Source>[
  (
    name: 'Aquifer Open Study Notes y Open Bible Dictionary',
    what: 'Notas por versículo, introducciones a los libros y diccionario bíblico. Adaptación de '
        'Mission Mutual de las Tyndale Open Study Notes y el Tyndale Open Bible Dictionary, '
        '© 2023 Tyndale House Publishers.',
    licence: 'CC BY-SA 4.0',
    url: 'https://github.com/BibleAquifer',
  ),
  (
    name: 'Notas de estudio de Biblica',
    what: 'Resumen de cada pasaje y de cada libro. © 2023 Biblica Inc., adaptadas por Mission '
        'Mutual.',
    licence: 'CC BY-SA 4.0',
    url: 'https://github.com/BibleAquifer/BiblicaStudyNotes',
  ),
  (
    name: 'OpenBible.info · Bible Geocoding Data',
    what: 'Coordenadas de los lugares bíblicos y grado de acuerdo sobre cada una, a partir de más '
        'de setenta atlas, diccionarios y comentarios.',
    licence: 'CC BY 4.0',
    url: 'https://www.openbible.info/geo/',
  ),
  (
    name: 'Digital Atlas of the Roman Empire (DARE)',
    what: 'El mapa de fondo, con las ciudades, provincias y calzadas del Imperio romano. Creado '
        'por Johan Åhlfeldt y alojado por la Universidad de Gotemburgo.',
    licence: 'CC BY 4.0',
    url: 'https://imperium.ahlfeldt.se/',
  ),
  (
    name: 'OpenBible.info · Cross References',
    what: 'Referencias cruzadas, ordenadas por los votos de los lectores.',
    licence: 'CC BY',
    url: 'https://www.openbible.info/labs/cross-references/',
  ),
  (
    name: 'ACAI',
    what: 'Nombres en español de los lugares, ajustados a como los escribe la Reina-Valera 1960. '
        'Mission Mutual.',
    licence: 'CC BY-SA 4.0',
    url: 'https://github.com/BibleAquifer/ACAI',
  ),
];

/// Where everything on the desk comes from, each with its licence and a link
/// to check it against.
Future<void> showStudySources(BuildContext context) {
  return showDialog<void>(
    context: context,
    builder: (context) {
      final colors = Theme.of(context).colorScheme;
      return AlertDialog(
        title: const Text('Fuentes'),
        content: SizedBox(
          width: 560,
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Todo el material procede de obras publicadas con licencia abierta. Se ha '
                  'convertido de formato, sin reescribir su contenido.',
                ),
                const SizedBox(height: 8),
                for (final source in _sources)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(source.name, style: const TextStyle(fontWeight: FontWeight.w700)),
                    subtitle: Text('${source.what}\n${source.licence}'),
                    trailing: const Icon(Icons.open_in_new, size: 18),
                    onTap: () => launchUrl(Uri.parse(source.url)),
                  ),
                const SizedBox(height: 8),
                Text(
                  'La traducción al español del diccionario tiene revisión editorial. La de las '
                  'notas y las introducciones se publica sin ella: ante una frase dudosa, '
                  'contrástala con el texto bíblico. Las notas versículo a versículo de Tyndale '
                  'existen en español para 44 de los 66 libros; en los demás se muestran las de '
                  'Biblica.',
                  style: TextStyle(fontSize: 13, height: 1.5, color: colors.onSurfaceVariant),
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cerrar')),
        ],
      );
    },
  );
}

/// The line at the foot of each tool naming its source.
class StudySourceNote extends StatelessWidget {
  const StudySourceNote(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: InkWell(
        onTap: () => showStudySources(context),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Text(
            '$text · Ver fuentes',
            style: TextStyle(fontSize: 12, height: 1.45, color: colors.onSurfaceVariant),
          ),
        ),
      ),
    );
  }
}
