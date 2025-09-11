import 'dart:async';
import 'package:flutter/material.dart';

class Pregunta {
  final String texto;
  final List<String> opciones;
  final String respuestaCorrecta;

  Pregunta({
    required this.texto,
    required this.opciones,
    required this.respuestaCorrecta,
  });
}

class PasapalabraBiblico extends StatefulWidget {
  const PasapalabraBiblico({super.key});

  @override
  // ignore: library_private_types_in_public_api
  _PasapalabraBiblicoState createState() => _PasapalabraBiblicoState();
}

class _PasapalabraBiblicoState extends State<PasapalabraBiblico> {
  Timer? _timer;
  int _start = 60;
  int _currentQuestionIndex = 0;
  int _score = 0;
  String _feedback = '';
  bool _gameOver = false;

  final List<Pregunta> _preguntas = [
  Pregunta(
    texto: "¿Quién construyó el arca?",
    opciones: ['Noé', 'Moisés', 'Abraham', 'Josué'],
    respuestaCorrecta: 'Noé',
  ),
  Pregunta(
    texto: "¿Cuántos días estuvo Jesús en el desierto?",
    opciones: [ '30 días', '20 días', '50 días', '40 días'],
    respuestaCorrecta: '40 días',
  ),
  Pregunta(
    texto: "¿Quién traicionó a Jesús?",
    opciones: [ 'Pedro', 'Juan', 'Judas', 'Mateo'],
    respuestaCorrecta: 'Judas',
  ),
  Pregunta(
    texto: "¿Cuántos libros tiene la Biblia?",
    opciones: [ '55', '77','66', '88'],
    respuestaCorrecta: '66',
  ),
  Pregunta(
    texto: "¿Quién fue el primer rey de Israel?",
    opciones: ['Saúl', 'David', 'Salomón', 'Josué'],
    respuestaCorrecta: 'Saúl',
  ),
  Pregunta(
    texto: "¿Qué libro viene después de los Evangelios?",
    opciones: ['Hechos', 'Romanos', 'Corintios', 'Génesis'],
    respuestaCorrecta: 'Hechos',
  ),
  Pregunta(
    texto: "¿Quién escribió la mayoría de los Salmos?",
    opciones: ['David',  'Moisés', 'Asaf','Salomón'],
    respuestaCorrecta: 'David',
  ),
  Pregunta(
    texto: "¿Cuál es el libro más corto del Nuevo Testamento?",
    opciones: ['Judas', 'Filemón', '2 Juan', '3 Juan'],
    respuestaCorrecta: '3 Juan',
  ),
  Pregunta(
    texto: "¿Qué profeta fue tragado por un gran pez?",
    opciones: [ 'Isaías', 'Jeremías','Jonás', 'Ezequiel'],
    respuestaCorrecta: 'Jonás',
  ),
  Pregunta(
    texto: "¿Quién le busco esposa a su hijo?",
    opciones: ['Jacob', 'José', 'Abraham', 'Lot'],
    respuestaCorrecta: 'Abraham',
  ),
  Pregunta(
    texto: "¿En qué monte recibió Moisés los Diez Mandamientos?",
    opciones: ['Sinaí', 'Ararat', 'Olivos', 'Carmelo'],
    respuestaCorrecta: 'Sinaí',
  ),
  Pregunta(
    texto: "¿Cuál es el único evangelio que menciona la parábola del hijo pródigo?",
    opciones: ['Lucas', 'Mateo', 'Marcos', 'Juan'],
    respuestaCorrecta: 'Lucas',
  ),
  Pregunta(
    texto: "¿Qué libro de la Biblia describe la caída de Jerusalén?",
    opciones: ['Lamentaciones', 'Ezequiel', 'Daniel', 'Isaías'],
    respuestaCorrecta: 'Lamentaciones',
  ),
  Pregunta(
    texto: "¿Cuántas plagas envió Dios sobre Egipto?",
    opciones: ['10', '7', '12', '9'],
    respuestaCorrecta: '10',
  ),
  Pregunta(
    texto: "¿Quién fue el último juez de Israel?",
    opciones: ['Samuel', 'Saul', 'David', 'Salomón'],
    respuestaCorrecta: 'Samuel',
  ),
  Pregunta(
    texto: "¿Quién escribió el libro de Apocalipsis?",
    opciones: ['Juan', 'Pedro', 'Pablo', 'Santiago'],
    respuestaCorrecta: 'Juan',
  ),
  Pregunta(
    texto: "¿Cuál es el mandamiento más grande según Jesús?",
    opciones: ['Amar a Dios sobre todas las cosas', 'No matarás', 'Amarás a tu prójimo como a ti mismo', 'No robarás'],
    respuestaCorrecta: 'Amar a Dios sobre todas las cosas',
  ),
];


  @override
  void initState() {
    super.initState();
    startTimer();
  }

  void startTimer() {
    const oneSec = Duration(seconds: 1);
    _timer = Timer.periodic(oneSec, (timer) {
      if (_start == 0) {
        setState(() {
          timer.cancel();
          _feedback = '¡Tiempo fuera! Tu puntaje es: $_score';
          _gameOver = true;
          showScoreDialog(); // Mostrar puntaje al finalizar el tiempo
        });
      } else {
        setState(() => _start--);
      }
    });
  }

  void _checkAnswer(String userAnswer) {
    bool isCorrect =
        userAnswer == _preguntas[_currentQuestionIndex].respuestaCorrecta;
    setState(() {
      _feedback = isCorrect
          ? '¡Correcto!'
          : 'Incorrecto. La correcta era: ${_preguntas[_currentQuestionIndex].respuestaCorrecta}';
      if (isCorrect) _score++;
      if (_currentQuestionIndex < _preguntas.length - 1) {
        _currentQuestionIndex++;
      } else {
        _feedback +=
            '\nQuiz finalizado. Tu puntaje es: $_score'; // Mensaje final
        _timer?.cancel();
        _gameOver = true;
        showScoreDialog(); // Mostrar puntaje al finalizar todas las preguntas
      }
    });
  }

  void showScoreDialog() {
    showDialog(
      context: context,
      barrierDismissible: false, // Evitar cerrar el modal tocando fuera de él
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('¡Juego Terminado!'),
          content: Text('Tu puntaje es: $_score'),
          actions: <Widget>[
            TextButton(
              onPressed: () {
                Navigator.of(context).pop();
              },
              child: const Text('Cerrar'),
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
        title: const Text('Pasapalabra Bíblico'),
        backgroundColor: const Color.fromARGB(255, 12, 21, 101),
        titleTextStyle:
            const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold),
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: <Widget>[
            LinearProgressIndicator(
              value: _start / 60,
              backgroundColor: Colors.grey[200],
              color: const Color.fromARGB(255, 12, 21, 101),
            ),
            const SizedBox(height: 20),
            Text(
              'Tiempo restante: $_start',
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            const Spacer(),
            Text(
              _preguntas[_currentQuestionIndex].texto,
              textAlign: TextAlign.center,
              style: const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: Color.fromRGBO(0, 0, 0, 1)),
            ),
            const Spacer(),
            ..._preguntas[_currentQuestionIndex]
                .opciones
                .map((opcion) => Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8.0),
                      child: ElevatedButton(
                        onPressed: _gameOver ? null : () => _checkAnswer(opcion),
                        style: ElevatedButton.styleFrom(
                          foregroundColor: Colors.white, backgroundColor: const Color.fromARGB(255, 12, 21, 101),
                          padding: const EdgeInsets.symmetric(vertical: 12.0),
                          minimumSize: const Size(double.infinity,
                              50), // hacer los botones más grandes
                        ),
                        child: Text(opcion, style: const TextStyle(fontSize: 20)),
                      ),
                    )),
            const Spacer(),
            Text(
              _feedback,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 20, color: Colors.redAccent),
            ),
            const Spacer(),
            if (_gameOver)
              ElevatedButton(
                onPressed: () {
                  setState(() {
                    _currentQuestionIndex = 0;
                    _score = 0;
                    _start = 60;
                    _feedback = '';
                    _gameOver = false;
                    startTimer();
                  });
                },
                style: ElevatedButton.styleFrom(
                  foregroundColor: Colors.white, backgroundColor: Colors.orange,
                ),
                child: const Text('Reiniciar Juego', style: TextStyle(fontSize: 20)),
              ),
          ],
        ),
      ),
    );
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }
}
