import 'package:flutter_test/flutter_test.dart';

import 'package:vivo_manantial/features/bible/domain/voice_command.dart';

VoiceCommand _cmd({String? book, int? chapter, int? from, int? to}) =>
    VoiceCommand(book: book, chapter: chapter, fromVerse: from, toVerse: to);

void main() {
  group('pasaje completo', () {
    final cases = {
      'lee salmos capítulo 3 desde el verso 1 al 8':
          _cmd(book: 'Salmos', chapter: 3, from: 1, to: 8),
      'Salmos 3 del 1 al 8': _cmd(book: 'Salmos', chapter: 3, from: 1, to: 8),
      'Juan 3 del 1 al 20': _cmd(book: 'Juan', chapter: 3, from: 1, to: 20),
      'Juan 3 del uno al veinte': _cmd(book: 'Juan', chapter: 3, from: 1, to: 20),
      'Juan 3:1 al 20': _cmd(book: 'Juan', chapter: 3, from: 1, to: 20),
      'Juan 3 de 1 a 20': _cmd(book: 'Juan', chapter: 3, from: 1, to: 20),
      'salmo 23': _cmd(book: 'Salmos', chapter: 23),
      'léeme el salmo veintitrés': _cmd(book: 'Salmos', chapter: 23),
      'Juan 3:16': _cmd(book: 'Juan', chapter: 3, from: 16),
      'juan 3 16': _cmd(book: 'Juan', chapter: 3, from: 16),
      'San Juan capítulo tres versículo dieciséis': _cmd(book: 'Juan', chapter: 3, from: 16),
      'primera de Corintios capítulo 13': _cmd(book: '1 Corintios', chapter: 13),
      '1 Corintios 13 del 4 al 7': _cmd(book: '1 Corintios', chapter: 13, from: 4, to: 7),
      'segunda de Timoteo 3 16': _cmd(book: '2 Timoteo', chapter: 3, from: 16),
      'primera de Juan capítulo 1': _cmd(book: '1 Juan', chapter: 1),
      'echos capítulo 2': _cmd(book: 'Hechos', chapter: 2),
      'Hechos de los apóstoles 2': _cmd(book: 'Hechos', chapter: 2),
      'Génesis 1': _cmd(book: 'Génesis', chapter: 1),
      'genesis uno': _cmd(book: 'Génesis', chapter: 1),
      'salmos ciento diecinueve versículo ciento cinco':
          _cmd(book: 'Salmos', chapter: 119, from: 105),
      'salmos 119:105': _cmd(book: 'Salmos', chapter: 119, from: 105),
      'Romanos 8, versículos 28 a 39': _cmd(book: 'Romanos', chapter: 8, from: 28, to: 39),
      'Proverbios 3 5-6': _cmd(book: 'Proverbios', chapter: 3, from: 5, to: 6),
      'Isaías capítulo cincuenta y tres': _cmd(book: 'Isaías', chapter: 53),
      'apocalipsis 21 desde el uno hasta el cuatro':
          _cmd(book: 'Apocalipsis', chapter: 21, from: 1, to: 4),
      'versículo 16 de Juan 3': _cmd(book: 'Juan', chapter: 3, from: 16),
      'capítulo 1 de Juan': _cmd(book: 'Juan', chapter: 1),
      'Cantar de los cantares 2': _cmd(book: 'Cantares', chapter: 2),
      'Job 1': _cmd(book: 'Job', chapter: 1),
      'Filipenses capitulo cuatro versiculo trece': _cmd(book: 'Filipenses', chapter: 4, from: 13),
    };

    for (final MapEntry(key: heard, value: expected) in cases.entries) {
      test('«$heard»', () => expect(parseVoiceCommand(heard), expected));
    }
  });

  group('dentro del libro abierto', () {
    final cases = {
      'capítulo 3': _cmd(chapter: 3),
      'capítulo 3 verso 8': _cmd(chapter: 3, from: 8),
      'capítulo tres del uno al ocho': _cmd(chapter: 3, from: 1, to: 8),
      'del 1 al 8': _cmd(from: 1, to: 8),
      'desde el versículo 5 hasta el 10': _cmd(from: 5, to: 10),
      'versículo 8': _cmd(from: 8),
      'verso doce': _cmd(from: 12),
      'lee desde el 3': _cmd(from: 3),
      '5': _cmd(chapter: 5),
    };

    for (final MapEntry(key: heard, value: expected) in cases.entries) {
      test('«$heard»', () => expect(parseVoiceCommand(heard), expected));
    }
  });

  group('no se confunde', () {
    test('un rango al revés conserva solo el primero', () {
      expect(parseVoiceCommand('del 8 al 1'), _cmd(from: 8));
    });

    test('"de", "a" y "el" no son libros', () {
      expect(parseVoiceCommand('lee de a el'), isNull);
    });

    test('sin números ni libro no hay pedido', () {
      expect(parseVoiceCommand('hola cómo estás'), isNull);
      expect(parseVoiceCommand(''), isNull);
    });

    test('Juan no se vuelve 1 Juan', () {
      expect(parseVoiceCommand('Juan 1')!.book, 'Juan');
    });
  });
}
