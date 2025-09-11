import 'package:flutter/material.dart';
import 'package:vivo_manantial/biblia/libros_biblia.dart'; // Asegúrate de que este importe apunte correctamente a tu LibroPage

class SeleccionarLibroPage extends StatelessWidget {
  const SeleccionarLibroPage({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
       List<String> librosBiblia = [
      "Génesis",
      "Éxodo",
      "Levítico",
      "Números",
      "Deuteronomio",
      "Josué",
      "Jueces",
      "Rut",
      "1 Samuel",
      "2 Samuel",
      "1 Reyes",
      "2 Reyes",
      "1 Crónicas",
      "2 Crónicas",
      "Esdras",
      "Nehemías",
      "Ester",
      "Job",
      "Salmos",
      "Proverbios",
      "Eclesiastés",
      "Cantares",
      "Isaías",
      "Jeremías",
      "Lamentaciones",
      "Ezequiel",
      "Daniel",
      "Oseas",
      "Joel",
      "Amós",
      "Abdías",
      "Jonás",
      "Miqueas",
      "Nahúm",
      "Habacuc",
      "Sofonías",
      "Hageo",
      "Zacarías",
      "Malaquías",
      "Mateo",
      "Marcos",
      "Lucas",
      "Juan",
      "Hechos",
      "Romanos",
      "1 Corintios",
      "2 Corintios",
      "Gálatas",
      "Efesios",
      "Filipenses",
      "Colosenses",
      "1 Tesalonicenses",
      "2 Tesalonicenses",
      "1 Timoteo",
      "2 Timoteo",
      "Tito",
      "Filemón",
      "Hebreos",
      "Santiago",
      "1 Pedro",
      "2 Pedro",
      "1 Juan",
      "2 Juan",
      "3 Juan",
      "Judas",
      "Apocalipsis",
    ];


    return Scaffold(
      appBar: AppBar(
        title: const Text('Seleccionar Libro'),
      ),
      body: ListView.builder(
        itemCount: librosBiblia.length,
        itemBuilder: (context, index) {
          String libro = librosBiblia[index];
          return Card(
            elevation: 2.0, // Ajusta este valor para controlar la sombra del Card
            margin: const EdgeInsets.symmetric(horizontal: 10.0, vertical: 6.0),
            child: ListTile(
              title: Text(
                libro,
                style: const TextStyle(
                  fontWeight: FontWeight.bold, // Texto en negrita
                ),
              ),
              onTap: () {
                // Cuando se selecciona un libro, navega a LibroPage con el nombre del libro
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => LibroPage(nombreLibro: libro), // Asegúrate de que esta línea coincida con tu implementación
                  ),
                );
              },
            ),
          );
        },
      ),
    );
  }
}
