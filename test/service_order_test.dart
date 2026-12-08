import 'package:flutter_test/flutter_test.dart';
import 'package:vivo_manantial/features/service/domain/entities/service_item.dart';
import 'package:vivo_manantial/features/service/domain/passage_reference.dart';
import 'package:vivo_manantial/features/service/domain/service_sheet.dart';

void main() {
  ServiceItem hymn({int number = 23, List<String> stanzas = const ['a', 'b']}) => ServiceItem(
        kind: ServiceItemKind.hymn,
        id: '$number',
        title: 'Himno $number',
        route: '/hymnal/$number',
        slides: [for (final stanza in stanzas) ServiceBlock(text: stanza)],
      );

  group('ServiceItem', () {
    test('survives a round trip through JSON', () {
      final item = hymn().copyWith(
        noteCitations: [const ServiceBlock(label: 'Juan 3:16', text: 'Porque de tal manera…')],
        notes: 'Dirige el Hno. Pedro',
      );

      final restored = ServiceItem.tryFromJson(item.toJson())!;

      expect(restored.kind, ServiceItemKind.hymn);
      expect(restored.slides.map((block) => block.text), ['a', 'b']);
      expect(restored.noteCitations.single.label, 'Juan 3:16');
      expect(restored.notes, 'Dirige el Hno. Pedro');
    });

    test('rejects a record it cannot read back instead of throwing', () {
      expect(ServiceItem.tryFromJson({'kind': 'inventado', 'id': '1', 'title': 'x'}), isNull);
      expect(ServiceItem.tryFromJson({'id': '1'}), isNull);
    });

    test('treats emptied notes as no notes', () {
      expect(hymn().copyWith(notes: '   ').notes, isNull);
    });

    test('keys entries of different kinds apart', () {
      final verse = ServiceItem(kind: ServiceItemKind.verse, id: '23', title: 'Salmo 23');

      expect(hymn().key, isNot(verse.key));
    });
  });

  group('serviceSlides', () {
    test('gives every stanza its own screen', () {
      final slides = serviceSlides([
        hymn(stanzas: ['a', 'b', 'c'])
      ]);

      expect(slides.length, 3);
      expect(slides[1].block?.text, 'b');
      expect(slides[1].position, 2);
      expect(slides[1].total, 3);
    });

    test('opens a sermon on its outline and then runs its citations', () {
      final preaching = ServiceItem(
        kind: ServiceItemKind.moment,
        id: '1',
        title: 'Predicación',
        notes: 'La gracia - Juan 3:16',
        noteCitations: const [
          ServiceBlock(label: 'Juan 3:16', text: 'uno'),
          ServiceBlock(label: 'Romanos 8:1', text: 'dos'),
        ],
      );

      final slides = serviceSlides([preaching]);

      // The outline leads, so the preacher sees it before the first verse.
      expect(slides.first.block, isNull);
      expect(
        slides.map((slide) => slide.block?.label),
        [null, 'Juan 3:16', 'Romanos 8:1'],
      );
      expect(slides.last.position, 3);
    });

    test('keeps a bare moment in the run even though it has no text', () {
      final slides = serviceSlides([
        ServiceItem(kind: ServiceItemKind.moment, id: '1', title: 'Oración'),
        hymn(stanzas: ['a']),
      ]);

      expect(slides.length, 2);
      expect(slides.first.block, isNull);
      expect(slides.first.item.title, 'Oración');
    });

    test('preserves the order the points were arranged in', () {
      final slides = serviceSlides([
        hymn(number: 5, stanzas: ['uno']),
        hymn(number: 1, stanzas: ['dos']),
      ]);

      expect(slides.map((slide) => slide.block?.text), ['uno', 'dos']);
    });
  });

  test('serviceOrderAsText carries the references and the notes', () {
    final text = serviceOrderAsText([
      ServiceItem(
        kind: ServiceItemKind.moment,
        id: '1',
        title: 'Predicación',
        noteCitations: const [ServiceBlock(label: 'Juan 3:16', text: '…')],
        notes: 'Hno. Pedro',
      ),
      hymn(),
    ]);

    expect(text, '1. Predicación\n   Juan 3:16\n   Hno. Pedro\n2. Himno 23');
  });

  group('findPassageReferences', () {
    test('finds the citations inside an outline, in order', () {
      final found = findPassageReferences('''
1. La gracia no se gana - Efesios 2:8
2. La paz - Ro 5:1''');

      expect(found.map((match) => match.reference.label), ['Efesios 2:8', 'Romanos 5:1']);
    });

    test('does not turn ordinary prose into a citation', () {
      // "de" is a prefix of Deuteronomio and "este" of Ester; only exact
      // names and known abbreviations may match inside prose.
      expect(findPassageReferences('hablamos de 3 cosas en este 4 punto'), isEmpty);
      expect(findPassageReferences('llegaron 40 personas'), isEmpty);
    });
  });

  group('splitReferenceLabel', () {
    test('splits the book from its chapter and verses', () {
      final parts = splitReferenceLabel('Efesios 2:8');

      expect(parts.book, 'Efesios');
      expect(parts.numbers, '2:8');
    });

    test('keeps a numbered book whole', () {
      final parts = splitReferenceLabel('1 Corintios 13:4-7');

      expect(parts.book, '1 Corintios');
      expect(parts.numbers, '13:4-7');
    });

    test('handles a chapter with no verse', () {
      expect(splitReferenceLabel('Salmos 23').numbers, '23');
    });

    test('returns a label it cannot split whole, losing nothing', () {
      final parts = splitReferenceLabel('Pasaje');

      expect(parts.book, 'Pasaje');
      expect(parts.numbers, isEmpty);
    });
  });

  group('sheetLines', () {
    ServiceItem outline(String notes, List<ServiceBlock> citations) => ServiceItem(
          kind: ServiceItemKind.moment,
          id: '1',
          title: 'Predicación',
          notes: notes,
          noteCitations: citations,
        );

    test('puts each verse under the line that cites it', () {
      final lines = sheetLines(outline(
        '''1. La gracia - Efesios 2:8
2. La paz - Romanos 5:1''',
        const [
          ServiceBlock(label: 'Efesios 2:8', text: 'Porque por gracia sois salvos…'),
          ServiceBlock(label: 'Romanos 5:1', text: 'Justificados, pues, por la fe…'),
        ],
      ));

      expect(lines.length, 2);
      expect(lines.first.citations.single.label, 'Efesios 2:8');
      expect(lines.last.citations.single.text, 'Justificados, pues, por la fe…');
    });

    test('leaves a line whose citation could not be resolved as written', () {
      final lines = sheetLines(outline('1. Ver Juan 99:1', const []));

      expect(lines.single.text, '1. Ver Juan 99:1');
      expect(lines.single.citations, isEmpty);
    });

    test('prints a repeated citation once on its line', () {
      final lines = sheetLines(outline(
        'Efesios 2:8 y otra vez Efesios 2:8',
        const [ServiceBlock(label: 'Efesios 2:8', text: 'Porque por gracia…')],
      ));

      expect(lines.single.citations.length, 1);
    });
  });

  group('parsePassageReference', () {
    test('reads a plain citation', () {
      final reference = parsePassageReference('Juan 3:16')!;

      expect(reference.book, 'Juan');
      expect(reference.chapter, 3);
      expect(reference.firstVerse, 16);
      expect(reference.label, 'Juan 3:16');
    });

    test('does not need accents, capitals or a colon', () {
      expect(parsePassageReference('genesis 1.1')?.book, 'Génesis');
      expect(parsePassageReference('EXODO 20:3')?.book, 'Éxodo');
    });

    test('accepts an unambiguous abbreviation', () {
      expect(parsePassageReference('jn 3:16')?.book, 'Juan');
      expect(parsePassageReference('sal 23')?.book, 'Salmos');
      expect(parsePassageReference('1 co 13:4-7')?.book, '1 Corintios');
      expect(parsePassageReference('1 ts 5:17')?.book, '1 Tesalonicenses');
      expect(parsePassageReference('Ap 21:4')?.book, 'Apocalipsis');
    });

    test('refuses an ambiguous one rather than guessing', () {
      expect(parsePassageReference('j 3:16'), isNull);
      expect(parsePassageReference('Zzz 1:1'), isNull);
    });

    test('does not mistake the first letter of a book for an ordinal', () {
      expect(parsePassageReference('Amós 5:24')?.book, 'Amós');
    });

    test('prefers the unnumbered book when the number was left off', () {
      expect(parsePassageReference('juan 1:1')?.book, 'Juan');
      expect(parsePassageReference('2 juan 1:1')?.book, '2 Juan');
    });

    test('reads a range and labels it back', () {
      final reference = parsePassageReference('Juan 3:16-18')!;

      expect(reference.firstVerse, 16);
      expect(reference.lastVerse, 18);
      expect(reference.label, 'Juan 3:16-18');
      expect(reference.includes(17), isTrue);
      expect(reference.includes(19), isFalse);
    });

    test('takes a whole chapter when no verse is named', () {
      final reference = parsePassageReference('Salmos 23')!;

      expect(reference.firstVerse, isNull);
      expect(reference.label, 'Salmos 23');
      expect(reference.includes(6), isTrue);
    });

    test('falls back to a single verse when the range runs backwards', () {
      final reference = parsePassageReference('Juan 3:18-16')!;

      expect(reference.firstVerse, 18);
      expect(reference.lastVerse, 18);
      expect(reference.label, 'Juan 3:18');
    });
  });
}
