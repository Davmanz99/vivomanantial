class Versiculo {
  final int libro;
  final int capitulo;
  final int numeroVersiculo;
  final String texto;

  Versiculo({
    required this.libro,
    required this.capitulo,
    required this.numeroVersiculo,
    required this.texto,
  });
}

List<Versiculo> parsearVersiculos(String contenidoArchivo) {
  List<Versiculo> versiculos = [];
  final lineas = contenidoArchivo.split('\n');
  final regex = RegExp(r"\((\d+), (\d+), (\d+), '(.*)'\),");

  for (var linea in lineas) {
    final match = regex.firstMatch(linea);
    if (match != null) {
      final libro = int.parse(match.group(1)!);
      final capitulo = int.parse(match.group(2)!);
      final numeroVersiculo = int.parse(match.group(3)!);
      final texto = match.group(4)!;
      versiculos.add(Versiculo(
        libro: libro,
        capitulo: capitulo,
        numeroVersiculo: numeroVersiculo,
        texto: texto,
      ));
    }
  }

  return versiculos;
}