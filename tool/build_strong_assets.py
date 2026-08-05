"""Turns the two Strong's SQLite modules into the flat assets the app reads.

The app has no database dependency and deliberately keeps its content as
plain bundled files (see `assets/libros/*.txt`), so the modules are converted
once, here, instead of shipping SQLite and a query layer to every platform.

Sources (downloaded manually, not committed):

  Strong-ES.dictionary.SQLite3   Diccionario Strong en Español — the 1890
                                 public-domain dictionary in Spanish.
  strongs-rvr1909.SQLite3        Reina-Valera 1909 (public domain) with each
                                 phrase tagged with its Strong's number.
                                 Tagging from eBible.org, numbering from
                                 Open Scriptures (CC BY-SA).

  https://github.com/gbasconeRV/biblia-modulos/tree/main/modules

The reader shows the Reina-Valera 1960, and no tagged edition of it exists to
bundle — so the tagging is carried across. Both texts are the same revision
line and agree word for word most of the way; where they don't, a sequence
alignment matches what it can ("crió"/"creó", "la haz"/"la faz") and leaves
the rest untagged rather than guessing. The text the app ends up shipping is
its own 1960, unchanged to the character; only the numbers are borrowed.

Usage:  python tool/build_strong_assets.py <dir-with-the-two-modules>

Outputs, all under `assets/strong/`:

  dict/<shard>.json    dictionary entries, 500 numbers per shard
  index.txt            code|lemma|translit|gloss, one line per entry
  libros/<slug>.txt    the tagged RVR1960 text, one line per verse
"""

import difflib
import glob
import html
import json
import os
import re
import sqlite3
import sys

REPO = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(REPO, "assets", "strong")

# Same order and spelling as `lib/features/bible/domain/bible_books.dart`; the
# modules number their books 1-66 in exactly this order.
BOOKS = [
    "Génesis", "Éxodo", "Levítico", "Números", "Deuteronomio",
    "Josué", "Jueces", "Rut", "1 Samuel", "2 Samuel",
    "1 Reyes", "2 Reyes", "1 Crónicas", "2 Crónicas", "Esdras",
    "Nehemías", "Ester", "Job", "Salmos", "Proverbios",
    "Eclesiastés", "Cantares", "Isaías", "Jeremías", "Lamentaciones",
    "Ezequiel", "Daniel", "Oseas", "Joel", "Amós",
    "Abdías", "Jonás", "Miqueas", "Nahúm", "Habacuc",
    "Sofonías", "Hageo", "Zacarías", "Malaquías",
    "Mateo", "Marcos", "Lucas", "Juan", "Hechos",
    "Romanos", "1 Corintios", "2 Corintios", "Gálatas", "Efesios",
    "Filipenses", "Colosenses", "1 Tesalonicenses", "2 Tesalonicenses",
    "1 Timoteo", "2 Timoteo", "Tito", "Filemón", "Hebreos",
    "Santiago", "1 Pedro", "2 Pedro", "1 Juan", "2 Juan",
    "3 Juan", "Judas", "Apocalipsis",
]

# The `B:<n> <ch>:<v>` links inside definitions use the MySword book numbering
# (ten times the book's position, with gaps for the deuterocanon), which is
# not the 1-66 the verse table uses.
MYSWORD_BOOKS = {
    10: 0, 20: 1, 30: 2, 40: 3, 50: 4, 60: 5, 70: 6, 80: 7, 90: 8, 100: 9,
    110: 10, 120: 11, 130: 12, 140: 13, 150: 14, 160: 15, 190: 16, 220: 17,
    230: 18, 240: 19, 250: 20, 260: 21, 290: 22, 300: 23, 310: 24, 330: 25,
    340: 26, 350: 27, 360: 28, 370: 29, 380: 30, 390: 31, 400: 32, 410: 33,
    420: 34, 430: 35, 440: 36, 450: 37, 460: 38, 470: 39, 480: 40, 490: 41,
    500: 42, 510: 43, 520: 44, 530: 45, 540: 46, 550: 47, 560: 48, 570: 49,
    580: 50, 590: 51, 600: 52, 610: 53, 620: 54, 630: 55, 640: 56, 650: 57,
    660: 58, 670: 59, 680: 60, 690: 61, 700: 62, 710: 63, 720: 64, 730: 65,
}

ACCENTS = str.maketrans("áéíóúÁÉÍÓÚ", "aeiouAEIOU")

# Folded harder than the app's own slug, because this one compares words
# across two revisions: "ó"/"o" and "ñ"/"n" have to collide for "Sión"/"Sion"
# and "año"/"ano" to line up.
FOLD = str.maketrans("áéíóúüñÁÉÍÓÚÜÑ", "aeiouunAEIOUUN")

# The reader's own verse format. The trailing comma is optional: the last line
# of every book file ends `')` without one.
VERSE_LINE = re.compile(r"\((\d+), (\d+), (\d+), '(.*)'\),?")

WORD = re.compile(r"[0-9A-Za-zÁÉÍÓÚÜÑáéíóúüñ]+")

# How alike two words have to look before the alignment treats one as the
# other respelled. 0.6 keeps "crio"/"creo" and "haz"/"faz" while refusing
# "tierra"/"cielos".
SIMILARITY = 0.6

# Separators for the generated verse files. Neither occurs anywhere in either
# text, which `check_separators` verifies before a single file is written.
SEGMENT = "\t"
MARKER = "~"

# `<b>lemma</b><p/><font purple>transliteration</font><p/>` — every entry
# opens with it, and both halves are already available as columns, so the
# definition proper starts after it.
HEADER = re.compile(
    r"^(?:<font color='%COLOR_GREEN%'>)?<b>(?P<lemma>.*?)</b>(?:</font>)?"
    r"\s*<p/>\s*<font color='%COLOR_PURPLE%'>(?P<translit>.*?)</font>\s*<p/>",
    re.S,
)
BLUE = re.compile(r"<font color='%COLOR_BLUE%'>(.*?)</font>", re.S)
STRONG_LINK = re.compile(r"<a href='S:([GH])0*(\d+)'>.*?</a>", re.S)
VERSE_LINK = re.compile(r"<a href='B:(\d+) (\d+):(\d+)(?:-\d+)?'>(.*?)</a>", re.S)
TAG = re.compile(r"<[^>]+>")
CODE = re.compile(r"^([GH])(\d+)$")


def slugify(name):
    return name.translate(ACCENTS).lower().replace(" ", "_")


def shard_of(letter, number):
    """Which file an entry lives in. `strong_shards.dart` repeats this."""
    return "%s%d" % (letter, number // 500)


def verse_link(match):
    book = MYSWORD_BOOKS.get(int(match.group(1)))
    if book is None:
        return match.group(4)
    # Spelled out in full so the reader's own citation parser recognises it
    # and turns it into a link, the same as any reference in a lesson.
    return "%s %s:%s" % (BOOKS[book], match.group(2), match.group(3))


def clean(text):
    text = STRONG_LINK.sub(lambda m: "[[%s%s]]" % (m.group(1), m.group(2)), text)
    text = VERSE_LINK.sub(verse_link, text)
    text = text.replace("<p/>", "\n")
    text = TAG.sub("", text)
    text = html.unescape(text)
    text = re.sub(r"%COLOR_[A-Z]+%", "", text)
    text = re.sub(r"[ \t]+", " ", text)
    text = re.sub(r" ([,;.:])", r"\1", text)
    text = re.sub(r"\n\s*\n+", "\n", text)
    return text.strip()


def build_dictionary(db):
    """Splits every entry into lemma, transliteration, definition and the
    list of words the Reina-Valera actually used to translate it."""
    shards = {}
    index = []

    rows = db.execute(
        "select topic, definition, lexeme, pronunciation from dictionary order by topic"
    )
    for topic, definition, lexeme, pronunciation in rows:
        match = CODE.match(topic or "")
        if not match:
            continue  # one stray "H" row with no number
        letter, number = match.group(1), int(match.group(2))
        code = "%s%d" % (letter, number)

        body = definition or ""
        header = HEADER.match(body)
        translit = ""
        if header:
            translit = clean(header.group("translit"))
            body = body[header.end():]

        # The bracketed list of Reina-Valera renderings closes every entry.
        # Pulled out as its own field: it is the part a reader scans first,
        # and it is what makes the dictionary searchable in Spanish.
        renderings = ""
        blues = list(BLUE.finditer(body))
        if blues:
            last = blues[-1]
            renderings = clean(last.group(1)).rstrip(".").strip()
            body = body[: last.start()] + body[last.end():]

        meaning = clean(body).rstrip(":-").rstrip(":").strip()

        entry = {"l": lexeme or "", "t": translit, "p": pronunciation or ""}
        if meaning:
            entry["d"] = meaning
        if renderings:
            entry["r"] = renderings

        shards.setdefault(shard_of(letter, number), {})[code] = entry

        gloss = renderings or meaning.replace("\n", " ")
        if len(gloss) > 70:
            gloss = gloss[:69].rstrip() + "…"
        index.append("%s|%s|%s|%s" % (code, lexeme or "", translit, gloss))

    os.makedirs(os.path.join(OUT, "dict"), exist_ok=True)
    for name, entries in shards.items():
        path = os.path.join(OUT, "dict", name + ".json")
        with open(path, "w", encoding="utf-8", newline="\n") as handle:
            json.dump(entries, handle, ensure_ascii=False, separators=(",", ":"))

    with open(os.path.join(OUT, "index.txt"), "w", encoding="utf-8", newline="\n") as handle:
        handle.write("\n".join(index) + "\n")

    return len(index), len(shards)


def read_reader_text():
    """The Reina-Valera 1960 the app actually shows, keyed by reference.

    Read from the bundled assets rather than from a module, so the tagging is
    aligned against the exact strings the reader will draw.

    The `/n` line breaks become real newlines first, exactly as the reader's
    own parser does. Left as they are, the marker glues itself to the word
    after it — "/nJehová" is one run of word characters — and the alignment
    would hand that whole thing a number. They are written back out as `/n`,
    since the generated files are one line per verse.
    """
    verses = {}

    for path in glob.glob(os.path.join(REPO, "assets", "libros", "*.txt")):
        with open(path, encoding="utf-8") as handle:
            raw = handle.read()
        for match in VERSE_LINE.finditer(raw):
            book, chapter, verse, text = match.groups()
            verses[(int(book), int(chapter), int(verse))] = text.replace("/n", "\n").strip()

    return verses


def words_of(text):
    """Every word of [text], folded, with where it sits."""
    return [
        (match.group(0).translate(FOLD).lower(), match.start(), match.end())
        for match in WORD.finditer(text)
    ]


def similarity(a, b):
    if a == b:
        return 1.0
    return difflib.SequenceMatcher(None, a, b).ratio()


# Beyond this many pairs a rewritten stretch is a rewrite, not a respelling,
# and the quadratic alignment isn't worth running on it.
BLOCK_LIMIT = 4000

# Charged for leaving a word unpaired. Low enough that the alignment prefers
# skipping a word over forcing a bad pair, high enough that it doesn't skip
# its way past a real match.
GAP = -0.35


def align_block(source, target):
    """Pairs up the words of one rewritten stretch, allowing for words added
    or dropped on either side.

    Straight positional pairing breaks as soon as a revision inserts a word:
    everything after it shifts by one and stops matching. This is the usual
    edit-distance alignment instead, scored by how alike two words look, so
    an insertion costs one gap rather than the rest of the phrase.
    """
    rows, columns = len(source), len(target)
    if rows == 0 or columns == 0:
        return []
    if rows * columns > BLOCK_LIMIT:
        return [
            (offset, offset)
            for offset in range(min(rows, columns))
            if similarity(source[offset], target[offset]) >= SIMILARITY
        ]

    # Centred on 0.5 so a pair only scores positive once the two words have
    # more in common than not.
    ratios = [[similarity(a, b) - 0.5 for b in target] for a in source]

    best = [[0.0] * (columns + 1) for _ in range(rows + 1)]
    for row in range(1, rows + 1):
        best[row][0] = best[row - 1][0] + GAP
    for column in range(1, columns + 1):
        best[0][column] = best[0][column - 1] + GAP

    for row in range(1, rows + 1):
        for column in range(1, columns + 1):
            best[row][column] = max(
                best[row - 1][column - 1] + ratios[row - 1][column - 1],
                best[row - 1][column] + GAP,
                best[row][column - 1] + GAP,
            )

    pairs = []
    row, column = rows, columns
    while row > 0 and column > 0:
        if best[row][column] == best[row - 1][column - 1] + ratios[row - 1][column - 1]:
            if ratios[row - 1][column - 1] + 0.5 >= SIMILARITY:
                pairs.append((row - 1, column - 1))
            row -= 1
            column -= 1
        elif best[row][column] == best[row - 1][column] + GAP:
            row -= 1
        else:
            column -= 1

    pairs.reverse()
    return pairs


def align(source, target):
    """Maps each word of [target] to the word of [source] it translates, or to
    None where the two revisions part ways.

    Both arguments are lists of folded words. Equal stretches map straight
    across; rewritten ones go through [align_block]."""
    matcher = difflib.SequenceMatcher(None, source, target, autojunk=False)
    mapping = [None] * len(target)

    for tag, i1, i2, j1, j2 in matcher.get_opcodes():
        if tag == "equal":
            for offset in range(j2 - j1):
                mapping[j1 + offset] = i1 + offset
        elif tag == "replace":
            for left, right in align_block(source[i1:i2], target[j1:j2]):
                mapping[j1 + right] = i1 + left

    return mapping


def tag_verse(segments, text):
    """Rewrites one tagged 1909 verse onto the 1960 [text].

    Returns the 1960 text split into segments — `(text, code or None)` — that
    join back to it exactly, plus how many of the source's tagged words made
    the crossing.
    """
    source_words = []
    # Which tagged phrase each source word belongs to, so words that came from
    # one Hebrew word stay one phrase on the other side.
    source_phrase = []
    source_code = []

    for index, segment in enumerate(json.loads(segments)):
        code = segment[1] if len(segment) > 1 else None
        for word, _, _ in words_of(segment[0]):
            source_words.append(word)
            source_phrase.append(index if code else None)
            source_code.append(code)

    target = words_of(text)
    mapping = align(source_words, [word for word, _, _ in target])

    parts = []
    cursor = 0
    matched = set()
    index = 0

    while index < len(target):
        source_index = mapping[index]
        phrase = source_phrase[source_index] if source_index is not None else None
        if phrase is None:
            index += 1
            continue

        # Extend over the following words that came from the same phrase; an
        # untagged word in between ends the run, which splits the phrase in
        # two rather than swallowing a word that carries no number.
        last = index
        while last + 1 < len(target):
            following = mapping[last + 1]
            if following is None or source_phrase[following] != phrase:
                break
            last += 1

        start, end = target[index][1], target[last][2]
        if start > cursor:
            parts.append((text[cursor:start], None))
        parts.append((text[start:end], source_code[source_index]))
        cursor = end

        for step in range(index, last + 1):
            matched.add(mapping[step])
        index = last + 1

    if cursor < len(text):
        parts.append((text[cursor:], None))

    # Counted in phrases, not words: one phrase is one original word, and one
    # number in the reader — carrying two of its three Spanish words across is
    # a hit, not two thirds of one.
    phrases = {phrase for phrase in source_phrase if phrase is not None}
    carried = {source_phrase[index] for index in matched}
    return parts, len(phrases), len(carried)


def check_separators(verses):
    for reference, text in verses.items():
        for separator in (SEGMENT, MARKER):
            if separator in text:
                raise SystemExit(
                    "%r aparece en %s; hay que cambiar el separador" % (separator, reference)
                )


def build_verses(db):
    """One file per book, one line per verse:

        <chapter>:<verse><TAB><segment><TAB><segment>...

    where a tagged segment is `text~H430`. The segments of a line join back
    to the reader's own 1960 verse character for character.
    """
    reader = read_reader_text()
    check_separators(reader)

    os.makedirs(os.path.join(OUT, "libros"), exist_ok=True)
    files = {}
    verses = 0
    missing = 0
    tagged_source = 0
    carried = 0

    rows = db.execute(
        "select book, chapter, verse, segments from verse_segments "
        "order by book, chapter, verse"
    )
    for book, chapter, verse, segments in rows:
        text = reader.get((book, chapter, verse))
        if text is None:
            # The 1909 edition numbers a handful of passages differently.
            # Those verses simply get no tagging.
            missing += 1
            continue

        parts, source_total, source_matched = tag_verse(segments, text)
        tagged_source += source_total
        carried += source_matched

        if not any(code for _, code in parts):
            continue

        rebuilt = "".join(part for part, _ in parts)
        assert rebuilt == text, "%s %d:%d se reconstruyó distinto" % (BOOKS[book - 1], chapter, verse)

        # Newlines go back to the reader's `/n` marker so a verse stays one
        # line of the file; the app turns them back the same way it does for
        # its own text.
        line = SEGMENT.join(
            part.replace("\n", "/n") + MARKER + code if code else part.replace("\n", "/n")
            for part, code in parts
        )
        files.setdefault(book, []).append("%d:%d%s%s" % (chapter, verse, SEGMENT, line))
        verses += 1

    for book, lines in files.items():
        path = os.path.join(OUT, "libros", slugify(BOOKS[book - 1]) + ".txt")
        with open(path, "w", encoding="utf-8", newline="\n") as handle:
            handle.write("\n".join(lines) + "\n")

    print("  %d versículos del 1909 sin equivalente en el 1960" % missing)
    print(
        "  %d de %d palabras originales conservan su número (%.1f%%)"
        % (carried, tagged_source, 100.0 * carried / tagged_source)
    )
    return verses, len(files)


def main():
    if len(sys.argv) != 2:
        raise SystemExit(__doc__)
    source = sys.argv[1]

    with sqlite3.connect(os.path.join(source, "Strong-ES.dictionary.SQLite3")) as db:
        entries, shards = build_dictionary(db)
    print("dictionary: %d entries in %d shards" % (entries, shards))

    with sqlite3.connect(os.path.join(source, "strongs-rvr1909.SQLite3")) as db:
        verses, books = build_verses(db)
    print("tagged text: %d verses in %d books" % (verses, books))


if __name__ == "__main__":
    main()
