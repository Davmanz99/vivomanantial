import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle;

import 'dart:math';


class LibroPage extends StatefulWidget {
  final String nombreLibro;

  const LibroPage({Key? key, required this.nombreLibro}) : super(key: key);

  @override
  LibroPageState createState() => LibroPageState();
}

class LibroPageState extends State<LibroPage> {
  late Future<List<TextSpan>> _contenidoFormateado;
  double _textSize = 16.0; // Tamaño inicial del texto
  

  @override
  void initState() {
    super.initState();
   
    _contenidoFormateado = _cargarYFormatearLibro(null);
  }

  Future<List<TextSpan>> _cargarYFormatearLibro(int? numeroCapitulo) async {
    final String nombreArchivo = _normalizarNombreLibro(widget.nombreLibro);
    final String contenido = await rootBundle.loadString('assets/libros/$nombreArchivo.txt');
    return _procesarContenido(contenido, _textSize, numeroCapitulo);
  }

  List<TextSpan> _procesarContenido(String contenido, double textSize, int? numeroCapitulo) {
  final regex = RegExp(r"\((\d+), (\d+), (\d+), '(.*)'\),");
  final matches = regex.allMatches(contenido);

  List<TextSpan> spans = [];
  int capituloActual = 0;
  for (var match in matches) {
    final capitulo = int.parse(match.group(2)!);
    final numeroVersiculo = match.group(3)!;
    final texto = match.group(4)!;

    if (numeroCapitulo != null && capitulo != numeroCapitulo) {
      continue;
    }

   if (capitulo != capituloActual) {
  spans.add(TextSpan(
    text: '\n\nCapítulo $capitulo\n\n', // Espacios adicionales para simular un margen
    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 30),
  ));
  capituloActual = capitulo;
}

    spans.add(TextSpan(
      text: '$numeroVersiculo. ',
      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 25), // Tamaño de texto para número de versículo ajustado a 25 y en negrita
    ));

    spans.add(TextSpan(
      text: '$texto\n',
      style: const TextStyle(fontWeight: FontWeight.normal, fontSize: 25), // Tamaño de texto para el cuerpo ajustado a 25
    ));
  }

  return spans;
}

  String _normalizarNombreLibro(String nombreLibro) {
    String sinTildes = _eliminarTildes(nombreLibro);
    String enMinuscula = sinTildes.toLowerCase();
    String normalizado = enMinuscula.replaceAll(' ', '_');
    return normalizado;
  }

  String _eliminarTildes(String input) {
    const tildes = 'áéíóúÁÉÍÓÚ';
    const sinTildes = 'aeiouAEIOU';
    String resultado = input;
    for (int i = 0; i < tildes.length; i++) {
      resultado = resultado.replaceAll(tildes[i], sinTildes[i]);
    }
    return resultado;
  }

  void _mostrarDialogoBusqueda(BuildContext context) {
    TextEditingController controller = TextEditingController();
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Buscar Capítulo'),
          content: TextField(
            controller: controller,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(
              hintText: 'Número de Capítulo',
            ),
          ),
          actions: <Widget>[
            TextButton(
              child: const Text('Buscar'),
              onPressed: () {
                int? numeroCapitulo = int.tryParse(controller.text);
                if (numeroCapitulo != null) {
                  Navigator.of(context).pop(); // Cierra el diálogo
                  setState(() {
                    _contenidoFormateado = _cargarYFormatearLibro(numeroCapitulo);
                  });
                }
              },
            ),
          ],
        );
      },
    );
  }

 
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.nombreLibro),
        actions: <Widget>[
          IconButton(
            icon: const Icon(Icons.search),
            onPressed: () => _mostrarDialogoBusqueda(context),
          ),
          IconButton(
            icon: const Icon(Icons.zoom_in),
            onPressed: () {
              setState(() {
                _textSize += 2;
                _contenidoFormateado = _cargarYFormatearLibro(null);
              });
            },
          ),
          IconButton(
            icon: const Icon(Icons.zoom_out),
            onPressed: () {
              setState(() {
                _textSize = max(12, _textSize - 2);
                _contenidoFormateado = _cargarYFormatearLibro(null);
              });
            },
          ),
         
        ],
      ),
      body: FutureBuilder<List<TextSpan>>(
        future: _contenidoFormateado,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.done && snapshot.hasData) {
            return SingleChildScrollView(
              padding: const EdgeInsets.all(16.0),
              child: RichText(
                text: TextSpan(
                  style: TextStyle(color: Colors.black, fontSize: _textSize), // Aplica el tamaño de texto dinámico
                  children: snapshot.data!,
                ),
              ),
            );
          } else {
            return const Center(child: CircularProgressIndicator());
          }
        },
      ),
    );
  }
}
