import 'package:flutter/material.dart';
import 'himnos.dart'; // Suponiendo que tienes la lista de himnos en un archivo llamado himnos.dart

class DetalleHimnoScreen extends StatefulWidget {
  final Himno himno;

  const DetalleHimnoScreen({super.key, required this.himno});

  @override
  // ignore: library_private_types_in_public_api
  _DetalleHimnoScreenState createState() => _DetalleHimnoScreenState();
}

class _DetalleHimnoScreenState extends State<DetalleHimnoScreen> {
  double _fontSize = 16.0;

  void _increaseFontSize() {
    setState(() {
      _fontSize += 2;
    });
  }

  void _decreaseFontSize() {
    setState(() {
      if (_fontSize > 8) {
        _fontSize -= 2;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Detalle del Himno'),
        actions: [
          IconButton(
            icon: const Icon(Icons.zoom_in),
            onPressed: _increaseFontSize,
          ),
          IconButton(
            icon: const Icon(Icons.zoom_out),
            onPressed: _decreaseFontSize,
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Himno ${widget.himno.numero} - ${widget.himno.titulo}',
              style: TextStyle(fontSize: _fontSize + 4, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 10),
            ListView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: widget.himno.estrofas.length,
              itemBuilder: (context, index) {
                return Text(
                  widget.himno.estrofas[index],
                  style: TextStyle(fontSize: _fontSize),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
