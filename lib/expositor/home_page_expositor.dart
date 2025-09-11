import 'package:flutter/material.dart';
import 'package:vivo_manantial/expositor/clases_expositor.dart';
import 'package:vivo_manantial/expositor/lesson_page_expositor.dart'; // Importa la página de detalles del expositor


class HomePageExpositor extends StatelessWidget {
  // Suponiendo que tienes una lista de expositores definida así:
  
  const HomePageExpositor({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Expositores'),
      ),
      body: ListView.builder(
        itemCount: expositores.length,
        itemBuilder: (context, index) {
          final expositor = expositores[index];
          return Card(
            margin: const EdgeInsets.all(8), // Ajusta el margen según necesites
            child: ListTile(
              title: Text(expositor.titulo, style: const TextStyle(fontWeight: FontWeight.bold)),
              subtitle: Text('Fecha: ${expositor.fecha}'),
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => ExpositorPage(expositor: expositor)),
                );
              },
            ),
          );
        },
      ),
    );
  }
}
