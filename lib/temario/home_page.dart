import 'package:flutter/material.dart';
import 'package:vivo_manantial/temario/temas.dart';
import 'lesson_page.dart';

class HomePage extends StatelessWidget {
  const HomePage({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Lista de Lecciones"),
      ),
      body: ListView.builder(
        itemCount: lessons.length,
        itemBuilder: (context, index) {
          final lesson = lessons[index];
          return Card(
            elevation: 4.0, // Agrega una sombra para dar un efecto elevado.
            margin: const EdgeInsets.symmetric(horizontal: 8.0, vertical: 4.0), // Espaciado alrededor de cada tarjeta.
            child: ListTile(
              title: Text(
                lesson.title,
                style: const TextStyle(fontSize: 25, fontWeight: FontWeight.bold),
              ),
              subtitle: Text(
                "Fecha: ${lesson.date}",
                style: const TextStyle(fontSize: 23),
              ),
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => LessonPage(lesson: lesson),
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
