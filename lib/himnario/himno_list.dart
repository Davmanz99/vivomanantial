import 'package:flutter/material.dart';

import 'himnos.dart'; // Suponiendo que tienes la lista de himnos en un archivo llamado himnos.dart

class ListaHimnosScreen extends StatelessWidget {
  final List<Himno> himnos = [himno1, himno2, himno3, himno4, himno5, himno6, himno7, himno8, himno9, himno10, himno11, himno12,  himno13, himno14, himno15, himno16, himno17, himno18, himno19, himno20, himno21, himno22, himno23, himno24, himno25, himno26, himno27, himno28, himno29, himno30, himno31, himno32, himno33, himno34, himno35, himno36, himno37, himno38, himno39, himno40, himno41, himno42, himno43, himno44, himno45, himno46, himno47, himno48, himno49, himno50, himno51, himno52, himno53, himno54, himno55, himno56, himno57, himno58, himno59, himno60, himno61, himno62, himno63, himno64, himno65, himno66, himno67, himno68, himno69, himno70, himno71, himno72, himno73, himno74, himno75, himno76, himno77, himno78, himno79, himno80, himno81, himno82, himno83, himno84, himno85, himno86, himno87, himno88, himno89, himno90, himno91, himno92, himno93, himno94, himno95, himno96, himno97, himno98, himno99, himno100, himno101, himno102, himno103, himno104, himno105, himno106, himno107, himno108, himno109, himno110, himno111, himno112, himno113, himno114, himno115, himno116, himno117, himno118, himno119, himno120, himno121, himno122, himno123, himno124, himno125, himno126, himno127, himno128, himno129, himno130, himno131, himno132, himno133, himno134, himno135, himno136, himno137, himno138, himno139, himno140, himno141, himno142, himno143, himno144, himno145, himno146, himno147, himno148, himno149, himno150, himno151, himno152, himno153, himno154, himno155, himno156, himno157, himno158, himno159, himno160, himno161, himno162, himno163, himno164, himno165, himno166, himno167, himno168, himno169, himno170, himno171, himno172, himno173, himno174, himno175, himno176, himno177, himno178, himno179, himno180, himno181, himno182, himno183, himno184, himno185, himno186, himno187, himno188, himno189, himno190, himno191, himno192, himno193, himno194, himno195, himno196, himno197, himno198, himno199, himno200, himno201, himno202, himno203, himno204, himno205, himno206, himno207, himno208, himno209, himno210, himno211, himno212, himno213, himno214, himno215, himno216, himno217, himno218, himno219, himno220, himno221, himno222, himno223, himno224, himno225, himno226, himno227, himno228, himno229, himno230, himno231, himno232, himno233, himno234, himno235, himno236, himno237, himno238, himno239, himno240, himno241, himno242, himno243, himno244, himno245, himno246, himno247, himno248, himno249, himno250, himno251, himno252, himno253, himno254, himno255, himno256, himno257, himno258, himno259, himno260, himno261, himno262, himno263, himno264, himno265, himno266, himno267, himno268, himno269, himno270, himno271, himno272, himno273, himno274, himno275, himno276, himno277, himno278, himno279, himno280, himno281, himno282, himno283, himno284, himno285, himno286, himno287, himno288, himno289, himno290, himno291, himno292, himno293, himno294, himno295, himno296, himno297, himno298, himno299, himno300, himno301, himno302, himno303, himno304, himno305, himno306, himno307, himno308, himno309, himno310, himno311, himno312, himno313, himno314, himno315, himno316, himno317, himno318, himno319, himno320, himno321, himno322, himno323, himno324, himno325, himno326, himno327, himno328, himno329, himno330, himno331, himno332, himno333, himno334, himno335, himno336, himno337, himno338, himno339, himno340, himno341, himno342, himno343, himno344, himno345, himno346, himno347, himno348, himno349, himno350, himno351, himno352, himno353, himno354, himno355, himno356, himno357, himno358, himno359, himno360, himno361, himno362, himno363, himno364, himno365, himno366, himno367, himno368, himno369, himno370, himno371, himno372, himno373, himno374, himno375, himno376, himno377, himno378, himno379, himno380, himno381, himno382, himno383, himno384, himno385, himno386, himno387, himno388, himno389, himno390, himno391, himno392, himno393, himno394, himno395, himno396, himno397, himno398, himno399, himno400, himno401, himno402, himno403, himno404, himno405, himno406, himno407, himno408, himno409, himno410, himno411, himno412, himno413, himno414, himno415, himno416, himno417, himno418, himno419, himno420, himno421, himno422, himno423, himno424, himno425, himno426, himno427, himno428, himno429, himno430, himno431, himno432, himno433, himno434, himno435, himno436, himno437, himno438, himno439, himno440, himno441, himno442, himno443, himno444, himno445, himno446, himno447, himno448, himno449, himno450, himno451];

 ListaHimnosScreen({super.key}); // Lista de himnos

Himno? buscarPorNumero(String numero) {
    int? numeroHimno = int.tryParse(numero);
    if (numeroHimno != null && numeroHimno >= 1 && numeroHimno <= 451) {
      return himnos.firstWhere((himno) => himno.numero == numeroHimno);
    } else {
      return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Lista de Himnos'),
        actions: [
          IconButton(
            icon: const Icon(Icons.search),
            onPressed: () async {
              final numero = await showDialog<String>(
                context: context,
                builder: (context) => _BuscarHimnoDialog(),
              );

              if (numero != null) {
                final himno = buscarPorNumero(numero);
                if (himno != null) {
                  // ignore: use_build_context_synchronously
                  Navigator.push(
                    // ignore: use_build_context_synchronously
                    context,
                    MaterialPageRoute(builder: (context) => DetalleHimnoScreen(himno: himno)),
                  );
                } else {
                  // ignore: use_build_context_synchronously
                  showDialog(
                    // ignore: use_build_context_synchronously
                    context: context,
                    builder: (context) => AlertDialog(
                      title: const Text('Himno no encontrado'),
                      content: Text('El himno con el número $numero no se encuentra en la lista.'),
                      actions: [
                        TextButton(
                          onPressed: () {
                            Navigator.pop(context);
                          },
                          child: const Text('Aceptar'),
                        ),
                      ],
                    ),
                  );
                }
              }
            },
          ),
        ],
      ),
      body: ListView.builder(
        itemCount: himnos.length,
        itemBuilder: (context, index) {
          return Card(
            margin: const EdgeInsets.symmetric(vertical: 8, horizontal: 16),
            elevation: 3,
            child: ListTile(
              title: Text('Himno ${himnos[index].numero} - ${himnos[index].titulo}'),
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => DetalleHimnoScreen(himno: himnos[index])),
                );
              },
            ),
          );
        },
      ),
    );
  }
}

class _BuscarHimnoDialog extends StatefulWidget {
  @override
  _BuscarHimnoDialogState createState() => _BuscarHimnoDialogState();
}

class _BuscarHimnoDialogState extends State<_BuscarHimnoDialog> {
  final TextEditingController _controller = TextEditingController();

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Buscar Himno por Número'),
      content: TextField(
        controller: _controller,
        keyboardType: TextInputType.number,
        decoration: const InputDecoration(labelText: 'Número de Himno'),
      ),
      actions: [
        TextButton(
          onPressed: () {
            Navigator.pop(context);
          },
          child: const Text('Cancelar'),
        ),
        TextButton(
          onPressed: () {
            final numero = _controller.text;
            if (numero.isNotEmpty) {
              Navigator.pop(context, numero);
            }
          },
          child: const Text('Buscar'),
        ),
      ],
    );
  }
}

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