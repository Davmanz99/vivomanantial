import 'package:flutter/material.dart';
import 'package:vivo_manantial/temario/temas.dart'; // Asegura que este import apunte a la ubicación correcta de tu archivo

class LessonPage extends StatefulWidget {
  final Lesson lesson;

  const LessonPage({Key? key, required this.lesson}) : super(key: key);

  @override
  // ignore: library_private_types_in_public_api
  _LessonPageState createState() => _LessonPageState();
}

class _LessonPageState extends State<LessonPage> with SingleTickerProviderStateMixin {
  late AnimationController _marqueeController;

  @override
  void initState() {
    super.initState();
    _marqueeController = AnimationController(
      duration: const Duration(seconds: 20), // Ajusta la duración para controlar la velocidad de la marquesina
      vsync: this,
    );


    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_isTextOverflow()) {
        _marqueeController.repeat();
      }
    });
  }

  bool _isTextOverflow() {
    final TextPainter textPainter = TextPainter(
      text: TextSpan(text: widget.lesson.title, style: const TextStyle(fontSize: 25, fontWeight: FontWeight.bold)),
      maxLines: 1,
      textDirection: TextDirection.ltr,
    )..layout(maxWidth: MediaQuery.of(context).size.width - 168); // Espacio para botones y padding
    return textPainter.didExceedMaxLines;
  }

  @override
  void dispose() {
    _marqueeController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: _isTextOverflow()
            ? SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Text(widget.lesson.title,
                    style: const TextStyle(fontSize: 25, fontWeight: FontWeight.bold)),
              )
            : Text(widget.lesson.title, style: const TextStyle(fontSize: 25, fontWeight: FontWeight.bold)),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Fecha: ${widget.lesson.date}', style: const TextStyle(fontSize: 25, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            Text('Lección: ${widget.lesson.reference}', style: const TextStyle(fontSize: 25, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            const Text('Temas:', style: TextStyle(fontSize: 25, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            Expanded(
              child: ListView.builder(
                itemCount: widget.lesson.points.length,
                itemBuilder: (context, index) {
                  return ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: Text('${index + 1}.', style: const TextStyle(fontSize: 25)),
                    title: Text(widget.lesson.points[index], style: const TextStyle(fontSize: 25)),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}