/// The small markup the study assets are written in — see
/// `tool/build_study_assets.py`, which converts every source into it.
library;

enum StudyBlockKind { heading, item, paragraph }

sealed class StudySpan {
  const StudySpan(this.text);

  final String text;
}

class PlainSpan extends StudySpan {
  const PlainSpan(super.text, {this.italic = false, this.bold = false});

  final bool italic;
  final bool bold;
}

/// A scripture citation, pointing at [start]–[end] as `BBCCCVVV` codes.
class PassageSpan extends StudySpan {
  const PassageSpan(super.text, {required this.start, required this.end});

  final int start;
  final int end;
}

/// A link to another article of the dictionary.
class ArticleSpan extends StudySpan {
  const ArticleSpan(super.text, this.articleId);

  final String articleId;
}

class StudyBlock {
  const StudyBlock(this.kind, this.spans);

  final StudyBlockKind kind;
  final List<StudySpan> spans;

  String get text => spans.map((span) => span.text).join();
}

final _marks = RegExp(r'\{(?:r(\d+)-(\d+)|d(\d+)|([ib]))\|([^}]*)\}');

List<StudyBlock> parseStudyText(String source) {
  return [
    for (final line in source.split('\n'))
      if (line.startsWith('# '))
        StudyBlock(StudyBlockKind.heading, _spansOf(line.substring(2)))
      else if (line.startsWith('- '))
        StudyBlock(StudyBlockKind.item, _spansOf(line.substring(2)))
      else if (line.trim().isNotEmpty)
        StudyBlock(StudyBlockKind.paragraph, _spansOf(line)),
  ];
}

List<StudySpan> _spansOf(String line) {
  final spans = <StudySpan>[];
  var cursor = 0;

  for (final match in _marks.allMatches(line)) {
    if (match.start > cursor) spans.add(PlainSpan(line.substring(cursor, match.start)));

    final text = match.group(5)!;
    if (match.group(1) case final start?) {
      spans.add(PassageSpan(text, start: int.parse(start), end: int.parse(match.group(2)!)));
    } else if (match.group(3) case final article?) {
      spans.add(ArticleSpan(text, article));
    } else {
      spans.add(PlainSpan(text, italic: match.group(4) == 'i', bold: match.group(4) == 'b'));
    }
    cursor = match.end;
  }

  if (cursor < line.length) spans.add(PlainSpan(line.substring(cursor)));
  return spans;
}

/// A stretch of text under its heading; [title] is empty before the first.
typedef StudySection = ({String title, List<StudyBlock> blocks});

/// Splits a long introduction at its headings, so each part can be folded.
List<StudySection> sectionsOf(List<StudyBlock> blocks) {
  final sections = <StudySection>[];
  var title = '';
  var current = <StudyBlock>[];

  void close() {
    if (current.isNotEmpty) sections.add((title: title, blocks: current));
    current = [];
  }

  for (final block in blocks) {
    if (block.kind == StudyBlockKind.heading) {
      close();
      title = block.text.trim();
    } else {
      current.add(block);
    }
  }
  close();
  return sections;
}
