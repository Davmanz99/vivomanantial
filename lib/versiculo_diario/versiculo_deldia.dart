import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:vivo_manantial/versiculo_diario/versiculo_diario.dart'; // Asegúrate de importar tu modelo de Versiculo correctamente

class VersiculoDelDiaPage extends StatelessWidget {
  final List<Versiculo> versiculosDelAno;

  const VersiculoDelDiaPage({Key? key, required this.versiculosDelAno}) : super(key: key);

  int obtenerIndiceVersiculoDelDia() {
    DateTime ahora = DateTime.now();
    int diaDelAno = int.parse(DateFormat("D").format(ahora));
    int indiceVersiculo = (diaDelAno - 1) % versiculosDelAno.length;
    return indiceVersiculo;
  }

  @override
  Widget build(BuildContext context) {
    int indiceVersiculo = obtenerIndiceVersiculoDelDia();
    Versiculo versiculoDelDia = versiculosDelAno[indiceVersiculo];

    return Scaffold(
      appBar: AppBar(
        title: const Text('Versículo del día'),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: <Widget>[
            Text(versiculoDelDia.texto, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
            const SizedBox(height: 20),
            Text(versiculoDelDia.referencia, style: const TextStyle(fontSize: 16)),
          ],
        ),
      ),
    );
  }
}