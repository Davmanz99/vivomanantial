import 'package:flutter/material.dart';
import 'package:vivo_manantial/expositor/clases_expositor.dart';

class ExpositorPage extends StatefulWidget {
  final Expositor expositor;

  const ExpositorPage({Key? key, required this.expositor}) : super(key: key);

  @override
  // ignore: library_private_types_in_public_api
  _ExpositorPageState createState() => _ExpositorPageState();
}

class _ExpositorPageState extends State<ExpositorPage> {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.expositor.titulo, style: const TextStyle(fontSize: 25, fontWeight: FontWeight.bold)),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Fecha: ${widget.expositor.fecha}', style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 8),
            Text('Lectura en Clase: ${widget.expositor.lecturaClase}', style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 8),
            Text('Texto Áureo: ${widget.expositor.textoAureo}', style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 8),
            Text('Verdad Central: ${widget.expositor.verdadCentral}', style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 16),
            Text('Puntos:', style: Theme.of(context).textTheme.headlineSmall),
            ListView.builder(
              physics: const NeverScrollableScrollPhysics(), // Para evitar el scroll dentro de otro scroll
              shrinkWrap: true, // Para que ocupe el espacio necesario
              itemCount: widget.expositor.puntos.length,
              itemBuilder: (context, index) {
                return ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Text('${index + 1}.', style: Theme.of(context).textTheme.bodyLarge),
                  title: Text(widget.expositor.puntos[index], style: Theme.of(context).textTheme.bodyLarge),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
