import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:vivo_manantial/expositor/home_page_expositor.dart';

import 'versiculo_diario/versiculo_diario.dart'; 
import 'temario/home_page.dart'; 
import 'biblia/seleccionar_libro.dart'; 
import 'himnario/himno_list.dart';


import 'juego.dart'; 

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Vivo Manantial',
      theme: ThemeData(
        primarySwatch: Colors.blue,
        appBarTheme: const AppBarTheme(
          backgroundColor: Color.fromARGB(255, 12, 21, 101),
          titleTextStyle: TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold),
          iconTheme: IconThemeData(color: Colors.white),
        ),
      ),
      home: const HomePageWrapper(),
    );
  }
}

class HomePageWrapper extends StatelessWidget {
  const HomePageWrapper({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    int indiceVersiculo = obtenerIndiceVersiculoDelDia();
    Versiculo versiculoDelDia = versiculosDelAno[indiceVersiculo]; // Asegúrate de que esta variable está definida correctamente

    return Scaffold(
      appBar: AppBar(
        title: const Text('Vivo Manantial'),
        actions: <Widget>[
          IconButton(
            icon: const Icon(Icons.gamepad), // Icono que prefieras para el juego
            onPressed: () {
              // Navega a la pantalla del juego
              Navigator.push(context, MaterialPageRoute(builder: (context) => const PasapalabraBiblico()));
            },
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(8.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Versículo del Día', style: Theme.of(context).textTheme.titleLarge),
                    const Divider(),
                    Text(versiculoDelDia.texto, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 10),
                    Text(versiculoDelDia.referencia, style: const TextStyle(fontSize: 16)),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 10),
            
            const SizedBox(height: 10),
            Card(
              child: ListTile(
                leading: const Icon(Icons.book, size: 30),
                title: const Text('Temario', style: TextStyle(fontSize: 20)),
                onTap: () => Navigator.push(context, MaterialPageRoute(builder: (context) => const HomePage())),
              ),
            ),
            Card(
              child: ListTile(
                leading: const Icon(Icons.book, size: 30),
                title: const Text('Expositor', style: TextStyle(fontSize: 20)),
                onTap: () => Navigator.push(context, MaterialPageRoute(builder: (context) =>  const HomePageExpositor())),
              ),
            ),
            const SizedBox(height: 10),
            Card(
              child: ListTile(
                leading: const Icon(Icons.book_online, size: 30),
                title: const Text('Biblia', style: TextStyle(fontSize: 20)),
                onTap: () => Navigator.push(context, MaterialPageRoute(builder: (context) => const SeleccionarLibroPage())),
              ),
            ),

            Card(
              child: ListTile(
              leading: const Icon(Icons.music_note, size: 30), // Icono para representar los himnos
              title: const Text('Himnos', style: TextStyle(fontSize: 20)),
              onTap: () {
            Navigator.push(
        context,
        MaterialPageRoute(builder: (context) => ListaHimnosScreen()),
      );
    },
  ),
)
       
          
          ],
        ),
      ),
    );
  }
}

// Esta función calcula el índice del versículo del día basado en el día del año.
int obtenerIndiceVersiculoDelDia() {
  DateTime ahora = DateTime.now();
  int diaDelAno = int.parse(DateFormat("D").format(ahora));
  int indiceVersiculo = (diaDelAno - 1) % versiculosDelAno.length;
  return indiceVersiculo;
}
