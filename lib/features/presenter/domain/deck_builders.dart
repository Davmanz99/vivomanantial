import '../../bible/domain/entities/bible_verse.dart';
import '../../hymnal/domain/entities/hymn.dart';
import '../../service/domain/entities/service_item.dart';
import '../../service/domain/passage_reference.dart';
import 'presenter_models.dart';

final _stanzaNumber = RegExp(r'^\s*(\d+)\s*\.?-?\s*');

// "CORO:", "**CORO:**", "Coro", "CORO;" at the start of a line, with the
// chorus either on the lines below or already after the colon. Only as the
// first word of its line and followed by punctuation or nothing, so a lyric
// like "Con el coro de Belén" is never taken for one.
final _chorusMarker =
    RegExp(r'^[ \t]*\**[ \t]*coro[ \t]*\**[ \t]*(?:[:;][ \t]*\**[ \t]*|$)', caseSensitive: false, multiLine: true);

/// A hymn as slides: its title first, then one per stanza, the number lifted
/// out of the text and into the label, and the chorus sung again after every
/// stanza.
PresenterDeck hymnDeck(Hymn hymn) {
  final heading = 'Himno ${hymn.number} · ${hymn.title}';
  return PresenterDeck(
    id: 'hymn#${hymn.number}',
    title: hymn.title,
    subtitle: 'Himno ${hymn.number}',
    slides: [hymnTitle(heading), ...hymnSlides(hymn.verses, heading)],
  );
}

/// The screen that announces a hymn before its first stanza, while the room
/// finds the page in the hymnal: the number is what they look for, so it is
/// the large line ("Himno 102"), with the name small above it.
/// [heading] is written "Himno 102 · Santa Biblia, para mí", as everywhere.
PresenterSlide hymnTitle(String heading) {
  final split = heading.indexOf(' · ');
  return split < 0
      ? PresenterSlide(text: '', heading: heading, label: 'Himno')
      : PresenterSlide(text: '', heading: heading.substring(0, split), label: heading.substring(split + 3));
}

/// A hymn's blocks as slides in the order it is sung.
///
/// The hymnal is not consistent about the chorus: often it has a block of
/// its own, but in over a hundred hymns it was typed at the foot of the
/// first stanza ("…Sumergir su embarcación.\nCORO:\nMira, alma turbada…"),
/// which put two screens of text on one. It is cut off here, so every stanza
/// and the chorus get a screen each and the chorus can follow every stanza.
List<PresenterSlide> hymnSlides(List<String> blocks, String? heading) {
  final parts = <({String text, bool chorus})>[];
  for (final raw in blocks) {
    final block = raw.replaceAll('**', '');
    final marker = _chorusMarker.firstMatch(block);
    if (marker == null) {
      parts.add((text: block, chorus: false));
      continue;
    }
    final before = block.substring(0, marker.start).trim();
    final after = block.substring(marker.end).trim();
    if (before.isNotEmpty) parts.add((text: before, chorus: false));
    if (after.isNotEmpty) parts.add((text: after, chorus: true));
  }

  final stanzas = parts.where((part) => !part.chorus).length;
  var count = 0;
  final slides = <PresenterSlide>[];
  for (final part in parts) {
    if (part.chorus) {
      slides.add(PresenterSlide(text: part.text, heading: heading, label: 'Coro', isChorus: true));
      continue;
    }
    count++;
    final number = _stanzaNumber.firstMatch(part.text);
    slides.add(PresenterSlide(
      text: (number == null ? part.text : part.text.substring(number.end)).trim(),
      heading: heading,
      // A stanza the hymnal left unnumbered (the first of hymn 198) still
      // says which one it is, like its neighbours.
      label: number != null
          ? 'Estrofa ${number.group(1)}'
          : stanzas > 1
              ? 'Estrofa $count'
              : null,
    ));
  }
  return withChorusRepeated(slides);
}

/// The order a hymn is sung in: a hymnal writes its chorus out once, after
/// the first stanza, but the room sings it after every stanza, so "next"
/// must lead there without the operator reaching for it.
List<PresenterSlide> withChorusRepeated(List<PresenterSlide> slides) {
  final chorus = slides.where((slide) => slide.isChorus).firstOrNull;
  if (chorus == null) return slides;
  return [
    for (var i = 0; i < slides.length; i++) ...[
      slides[i],
      if (!slides[i].isChorus && (i + 1 == slides.length || !slides[i + 1].isChorus)) chorus,
    ],
  ];
}

/// A passage as slides, one verse each: a congregation reads along one verse
/// at a time, and a whole chapter on one screen is unreadable from the back.
PresenterDeck passageDeck(String label, List<BibleVerse> verses) {
  return PresenterDeck(
    id: 'passage#$label',
    title: label,
    subtitle: verses.length == 1 ? '1 versículo' : '${verses.length} versículos',
    slides: [
      readingTitle(label),
      for (final verse in verses) PresenterSlide(text: verse.text, heading: label, label: verse.reference),
    ],
  );
}

/// The screen that announces a reading ("Salmos 62") before its first
/// verse, so the room knows what is about to be read and can find it.
PresenterSlide readingTitle(String reference) => PresenterSlide(text: '', heading: reference, label: 'Lectura bíblica');

/// Free text, split into slides at every blank line.
PresenterDeck textDeck(String title, String body) {
  final parts = body.split(RegExp(r'\n\s*\n')).map((part) => part.trim()).where((part) => part.isNotEmpty);
  final heading = title.trim().isEmpty ? null : title.trim();
  return PresenterDeck(
    id: 'text#${DateTime.now().microsecondsSinceEpoch}',
    title: heading ?? 'Texto',
    slides: [for (final part in parts) PresenterSlide(text: part, heading: heading)],
  );
}

/// A point of the order of service. Hymns come back as stanzas, passages are
/// split per verse when they were written out several at once, and a moment
/// with nothing to read ("Ofrenda") becomes a single title slide.
PresenterDeck serviceDeck(ServiceItem item) {
  final heading = item.title;
  final slides = <PresenterSlide>[];

  if (item.kind == ServiceItemKind.hymn) {
    slides.add(hymnTitle(heading));
    slides.addAll(hymnSlides([
      for (final block in item.blocks)
        if (block.label == null) block.text,
    ], heading));
  }

  for (final block in item.blocks) {
    if (item.kind == ServiceItemKind.hymn && block.label == null) continue;
    final label = block.label;
    final pieces = block.text.split(RegExp(r'\n\s*\n')).where((piece) => piece.trim().isNotEmpty);
    for (final piece in pieces) {
      final numbered = RegExp(r'^(\d+)\.\s+').firstMatch(piece);
      slides.add(PresenterSlide(
        text: numbered == null ? piece.trim() : piece.substring(numbered.end).trim(),
        heading: label ?? heading,
        label: label == null
            ? null
            : numbered == null
                ? label
                : '${_chapterOf(label)}:${numbered.group(1)}',
      ));
    }
  }

  if (slides.isEmpty) {
    slides.add(PresenterSlide(text: '', heading: item.title, label: item.kind.label));
  } else if (item.kind == ServiceItemKind.verse) {
    slides.insert(0, readingTitle(item.title));
  }

  return PresenterDeck(
    id: 'service#${item.key}',
    title: item.title,
    subtitle: item.kind.label,
    slides: slides,
  );
}

/// "Juan 3:16-18" → "Juan 3": the verse label of one verse in that range.
String _chapterOf(String label) {
  final colon = label.lastIndexOf(':');
  return colon < 0 ? label : label.substring(0, colon);
}

/// What a point of the service that was only typed in ("Himno 102",
/// "Salmos 62") points at, so the console can project the content and not
/// just the words of its title.
///
/// Only for a moment with nothing of its own to show: a point added from the
/// hymnal or the Bible already carries its text, and that always wins.
sealed class ServiceLookup {
  const ServiceLookup();
}

class HymnLookup extends ServiceLookup {
  const HymnLookup(this.number);
  final int number;
}

class PassageLookup extends ServiceLookup {
  const PassageLookup(this.reference);
  final PassageReference reference;
}

final _hymnMention = RegExp(r'^\s*(?:himno|h\.)\s*(?:n[º°o]?\.?\s*)?#?\s*(\d{1,4})\b', caseSensitive: false);

ServiceLookup? serviceLookup(ServiceItem item) {
  if (item.kind != ServiceItemKind.moment || item.blocks.isNotEmpty) return null;
  // The title first, then each line of the notes: "Predicación" with
  // "Salmo 62" written underneath is as common as a point named after it.
  final candidates = [item.title, ...?item.notes?.split('\n')];
  for (final text in candidates) {
    final hymn = _hymnMention.firstMatch(text);
    if (hymn != null) return HymnLookup(int.parse(hymn.group(1)!));
  }
  for (final text in candidates) {
    final reference = parsePassageReference(text);
    if (reference != null) return PassageLookup(reference);
  }
  return null;
}

/// [deck]'s slides under the identity of the service point it was looked up
/// for, so the order of service still marks that point as the one on air.
PresenterDeck asServicePoint(ServiceItem item, PresenterDeck deck) {
  return PresenterDeck(
    id: 'service#${item.key}',
    title: item.title,
    subtitle: deck.subtitle ?? item.kind.label,
    slides: deck.slides,
  );
}
