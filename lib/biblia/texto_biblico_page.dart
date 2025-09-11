import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle;

class TextoBiblicoPage extends StatefulWidget {
  final String pathArchivo;

  const TextoBiblicoPage({Key? key, required this.pathArchivo}) : super(key: key);

  @override
  // ignore: library_private_types_in_public_api
  _TextoBiblicoPageState createState() => _TextoBiblicoPageState();
}

class _TextoBiblicoPageState extends State<TextoBiblicoPage> {
  Future<String> cargarTexto() async {
    return await rootBundle.loadString(widget.pathArchivo);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Texto Bíblico Directo'),
      ),
      body: FutureBuilder<String>(
        future: cargarTexto(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.done && snapshot.hasData) {
            return SingleChildScrollView(
              padding: const EdgeInsets.all(16.0),
              child: procesarTextoDirecto(snapshot.data!),
            );
          } else {
            return const Center(child: CircularProgressIndicator());
          }
        },
      ),
    );
  }

  Widget procesarTextoDirecto(String textoCompleto) {
    final regex = RegExp(r"\((\d+), (\d+), (\d+), '(.*)'\),");
    final matches = regex.allMatches(textoCompleto);

    List<TextSpan> spans = [];
    for (var match in matches) {
      final capitulo = match.group(2);
      final numeroVersiculo = match.group(3);
      final texto = match.group(4);

      spans.add(TextSpan(
        text: 'Capítulo $capitulo, Versículo $numeroVersiculo: $texto\n',
        style: const TextStyle(fontWeight: FontWeight.bold),
      ));
    }

    return RichText(text: TextSpan(style: const TextStyle(color: Colors.black, fontSize: 16), children: spans));
  }
}
