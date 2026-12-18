"""Turns the open study resources into the assets the web study desk reads.

Nothing here is written by hand or generated: every note, article, coordinate
and cross-reference comes from a published, openly licensed source, and each
asset keeps enough of its origin for the app to name it on screen.

Sources (`--download` fetches them into <dir>; they are not committed):

  notes/, intros/   Aquifer Open Study Notes, Spanish. Mission Mutual, adapted
                    from Tyndale Open Study Notes (c) 2023 Tyndale House
                    Publishers. CC BY-SA 4.0. 44 of the 66 books so far.
  biblica/, biblintro/  Biblica Study Notes, Spanish. (c) 2023 Biblica Inc.
                    CC BY-SA 4.0. All 66 books.
  dict/             Aquifer Open Bible Dictionary, Spanish, adapted from the
                    Tyndale Open Bible Dictionary. CC BY-SA 4.0.
                    https://github.com/BibleAquifer
  geo/              OpenBible.info Bible Geocoding Data. CC BY 4.0.
                    https://github.com/openbibleinfo/Bible-Geocoding-Data
  acai/             ACAI (Mission Mutual), for the Spanish place names.
                    CC BY-SA 4.0. https://github.com/BibleAquifer/ACAI
  xref.zip          OpenBible.info cross references. CC BY.

Usage:  python tool/build_study_assets.py <dir> [--download]

Outputs, under `assets/estudio/` (bundled for the web only, see pubspec):

  notas/NN.json     {"t": [...], "b": [...]}: Tyndale and Biblica notes, each
                    [c1, v1, c2, v2, title, text]
  intro/NN.json     {"t": text, "b": text}
  dic/index.json    [[id, title], ...]; an article lives in shard i // 100
  dic/S.json        {id: text}
  dic/capitulos/NN.json  {chapter: [id, ...]}, most specific first
  lugares.json      {"lugares": [...], "rutas": [...]}
  ref/NN.json       {"c:v": [[c-b-v start, end], ...]}, most voted first

Text is a tiny markup: one block per line, prefixed `# ` heading, `- ` item or
nothing, with inline `{r43001001-43001003|Juan 1:1-3}` scripture links,
`{d841658|Elifelet}` dictionary links, `{i|...}` and `{b|...}`.
"""

import collections
import concurrent.futures
import difflib
import glob
import html
import io
import json
import math
import os
import re
import sys
import tarfile
import urllib.request
import zipfile
from html.parser import HTMLParser

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..')
OUT = os.path.join(ROOT, 'assets', 'estudio')
SHARD = 100
MAX_REFS = 15
MAX_ARTICLES = 40

OSIS = ('Gen Exod Lev Num Deut Josh Judg Ruth 1Sam 2Sam 1Kgs 2Kgs 1Chr 2Chr Ezra Neh Esth Job Ps '
        'Prov Eccl Song Isa Jer Lam Ezek Dan Hos Joel Amos Obad Jonah Mic Nah Hab Zeph Hag Zech '
        'Mal Matt Mark Luke John Acts Rom 1Cor 2Cor Gal Eph Phil Col 1Thess 2Thess 1Tim 2Tim '
        'Titus Phlm Heb Jas 1Pet 2Pet 1John 2John 3John Jude Rev').split()
BOOK = {name: i + 1 for i, name in enumerate(OSIS)}

# Journeys, as the order in which the text names each stop. The script refuses
# a stop whose place the gazetteer does not list at that very verse.
ROUTES = [
    ('abraham', 'Viaje de Abraham', 'Génesis 11–23', 1, 11, 23, [
        ('Ur', '11:31'), ('Haran', '11:31'), ('Shechem', '12:6'), ('Bethel', '12:8'),
        ('Egypt', '12:10'), ('Bethel', '13:3'), ('Hebron', '13:18'), ('Gerar', '20:1'),
        ('Beersheba', '21:33'), ('Moriah', '22:2'), ('Hebron', '23:2')]),
    ('exodo', 'Éxodo y desierto', 'Números 33', 4, 33, 33, [
        ('Rameses', '33:5'), ('Succoth', '33:5'), ('Etham', '33:6'), ('Pi-hahiroth', '33:7'),
        ('Marah', '33:8'), ('Elim', '33:9'), ('Rephidim', '33:14'),
        ('Wilderness of Sinai', '33:15'), ('Hazeroth', '33:17'), ('Ezion-geber', '33:35'),
        ('Kadesh-barnea', '33:36'), ('Mount Hor', '33:37'), ('Punon', '33:42'),
        ('Moab', '33:48')]),
    ('pablo1', 'Primer viaje de Pablo', 'Hechos 13–14', 44, 13, 14, [
        ('Antioch', '13:1'), ('Seleucia', '13:4'), ('Salamis', '13:5'), ('Paphos', '13:6'),
        ('Perga', '13:13'), ('Antioch', '13:14'), ('Iconium', '13:51'), ('Lystra', '14:6'),
        ('Derbe', '14:6'), ('Lystra', '14:21'), ('Iconium', '14:21'), ('Antioch', '14:21'),
        ('Perga', '14:25'), ('Attalia', '14:25'), ('Antioch', '14:26')]),
    ('pablo2', 'Segundo viaje de Pablo', 'Hechos 15:36–18:22', 44, 15, 18, [
        ('Antioch', '15:35'), ('Derbe', '16:1'), ('Lystra', '16:1'), ('Troas', '16:8'),
        ('Samothrace', '16:11'), ('Neapolis', '16:11'), ('Philippi', '16:12'),
        ('Amphipolis', '17:1'), ('Apollonia', '17:1'), ('Thessalonica', '17:1'),
        ('Berea', '17:10'), ('Athens', '17:15'), ('Corinth', '18:1'), ('Cenchreae', '18:18'),
        ('Ephesus', '18:19'), ('Caesarea', '18:22'), ('Antioch', '18:22')]),
    ('pablo3', 'Tercer viaje de Pablo', 'Hechos 18:23–21:17', 44, 18, 21, [
        ('Antioch', '18:22'), ('Ephesus', '19:1'), ('Macedonia', '20:1'), ('Greece', '20:2'),
        ('Philippi', '20:6'), ('Troas', '20:6'), ('Assos', '20:13'), ('Mitylene', '20:14'),
        ('Chios', '20:15'), ('Samos', '20:15'), ('Miletus', '20:15'), ('Cos', '21:1'),
        ('Rhodes', '21:1'), ('Patara', '21:1'), ('Tyre', '21:3'), ('Ptolemais', '21:7'),
        ('Caesarea', '21:8'), ('Jerusalem', '21:17')]),
    ('roma', 'Viaje de Pablo a Roma', 'Hechos 27–28', 44, 27, 28, [
        ('Caesarea', '25:13'), ('Sidon', '27:3'), ('Myra', '27:5'), ('Fair Havens', '27:8'),
        ('Malta', '28:1'), ('Syracuse', '28:12'), ('Rhegium', '28:13'), ('Puteoli', '28:13'),
        ('Forum of Appius', '28:15'), ('Three Taverns', '28:15'), ('Rome', '28:16')]),
]


def download(src):
    raw = 'https://raw.githubusercontent.com/BibleAquifer/%s/main/spa/json/%s.content.json'
    geo = 'https://raw.githubusercontent.com/openbibleinfo/Bible-Geocoding-Data/main/data/'
    jobs = {'geo/ancient.jsonl': geo + 'ancient.jsonl',
            'xref.zip': 'https://a.openbible.info/data/cross-references.zip',
            'acai.tgz': 'https://codeload.github.com/BibleAquifer/ACAI/tar.gz/refs/heads/main'}
    for n in range(1, 67):
        for folder, repo in (('notes', 'AquiferOpenStudyNotes'),
                             ('intros', 'AquiferOpenStudyNotesBookIntros'),
                             ('biblica', 'BiblicaStudyNotes'),
                             ('biblintro', 'BiblicaStudyNotesBookIntros')):
            jobs['%s/%02d.json' % (folder, n)] = raw % (repo, '%02d' % n)
    for n in range(1, 28):
        jobs['dict/%02d.json' % n] = raw % ('AquiferOpenBibleDictionary', '%03d' % n)

    def fetch(item):
        path = os.path.join(src, item[0])
        os.makedirs(os.path.dirname(path), exist_ok=True)
        try:
            data = urllib.request.urlopen(item[1], timeout=120).read()
        except urllib.error.HTTPError as error:
            return '%s: %s' % (item[0], error.code)
        with open(path, 'wb') as out:
            out.write(data)

    with concurrent.futures.ThreadPoolExecutor(8) as pool:
        for problem in filter(None, pool.map(fetch, jobs.items())):
            print('  sin', problem)
    with tarfile.open(os.path.join(src, 'acai.tgz')) as tar:
        for member in tar:
            if member.isfile() and '/places/json/' in member.name:
                target = os.path.join(src, 'acai', os.path.basename(member.name))
                os.makedirs(os.path.dirname(target), exist_ok=True)
                with open(target, 'wb') as out:
                    out.write(tar.extractfile(member).read())


class Markup(HTMLParser):
    """HTML to the block markup described at the top."""

    def __init__(self, keep_links):
        super().__init__(convert_charrefs=True)
        self.keep_links = keep_links
        self.blocks, self.prefix, self.parts = [], '', []
        self.styles, self.link = [], None

    def flush(self):
        text = re.sub(r'\s+', ' ', ''.join(self.parts)).strip()
        text = re.sub(r'\{[ib]\|\s*\}', '', text)
        if text:
            self.blocks.append(self.prefix + text)
        self.prefix, self.parts = '', []

    def handle_starttag(self, tag, attrs):
        attrs = dict(attrs)
        if re.fullmatch(r'h\d', tag):
            self.flush()
            self.prefix = '# '
        elif tag == 'li':
            self.flush()
            self.prefix = '- '
        elif tag in ('p', 'br', 'tr', 'blockquote'):
            if ''.join(self.parts).strip():
                keep = self.prefix if tag == 'br' and self.prefix != '# ' else ''
                self.flush()
                self.prefix = keep
        elif tag in ('td', 'th') and ''.join(self.parts).strip():
            self.parts.append(' · ')
        elif tag in ('em', 'i'):
            self.styles.append('i')
        elif tag in ('strong', 'b'):
            self.styles.append('b')
        elif tag == 'data':
            if attrs.get('class') == 'bible-ref' and attrs.get('data-start-ref'):
                start = attrs['data-start-ref']
                self.link = 'r%s-%s' % (start, attrs.get('data-end-ref') or start)
            elif attrs.get('data-resource-code') in self.keep_links:
                self.link = 'd' + attrs['data-content-id']

    def handle_endtag(self, tag):
        if re.fullmatch(r'h\d', tag) or tag in ('p', 'li', 'tr', 'ul', 'ol'):
            self.flush()
        elif tag in ('em', 'i', 'strong', 'b') and self.styles:
            self.styles.pop()
        elif tag == 'data':
            self.link = None

    def handle_data(self, data):
        data = data.translate({0xad: None, 0x200b: None, 0xa0: ' ', ord('{'): '(', ord('}'): ')',
                               ord('|'): '/'})
        if not data:
            return
        kind = self.link or (self.styles[-1] if self.styles else None)
        if kind and data.strip():
            lead = data[:len(data) - len(data.lstrip())]
            tail = data[len(data.rstrip()):]
            data = '%s{%s|%s}%s' % (lead, kind, data.strip(), tail)
        self.parts.append(data)


def markup(source, keep_links=('AquiferOpenBibleDictionary',)):
    parser = Markup(keep_links)
    parser.feed(source)
    parser.close()
    parser.flush()
    return '\n'.join(parser.blocks)


def plain(source):
    return re.sub(r'\s+', ' ', html.unescape(re.sub('<[^>]+>', '', source))).strip()


def split_ref(ref):
    return int(ref[:2]), int(ref[2:5]), int(ref[5:8])


def load(path):
    if not os.path.exists(path):
        return []
    with open(path, encoding='utf8') as source:
        return json.load(source)


def save(path, data):
    path = os.path.join(OUT, path)
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with open(path, 'w', encoding='utf8', newline='\n') as out:
        json.dump(data, out, ensure_ascii=False, separators=(',', ':'))


def notes_of(articles):
    notes = []
    for article in articles:
        ref = article['index_reference']
        if not re.fullmatch(r'\d{8}(-\d{8})?', ref):
            print('  nota sin cita:', article['title'])
            continue
        start, _, end = ref.partition('-')
        _, c1, v1 = split_ref(start)
        _, c2, v2 = split_ref(end or start)
        notes.append([c1, v1, c2, v2, article['title'].replace('.', ':'),
                      markup(article['content'])])
    # Wider passages first, then verse by verse, as a study Bible prints them.
    return sorted(notes, key=lambda n: (n[0], n[1], -n[2], -n[3]))


def build_notes(src):
    covered = 0
    for n in range(1, 67):
        name = '%02d.json' % n
        tyndale = notes_of(load(os.path.join(src, 'notes', name)))
        covered += bool(tyndale)
        save('notas/' + name, {'t': tyndale, 'b': notes_of(load(os.path.join(src, 'biblica', name)))})
        intro = {key: '\n'.join(markup(a['content']) for a in load(os.path.join(src, folder, name)))
                 for key, folder in (('t', 'intros'), ('b', 'biblintro'))}
        assert intro['t'] and intro['b'], name
        save('intro/' + name, intro)
    print('notas Tyndale en', covered, 'libros')


def build_dictionary(src):
    articles = {}
    for path in sorted(glob.glob(os.path.join(src, 'dict', '*.json'))):
        for article in load(path):
            articles[article['content_id']] = article

    def key(article):
        table = str.maketrans('áéíóúüñ', 'aeiouun')
        return plain(article['title']).lower().translate(table)

    ordered = sorted(articles.values(), key=key)
    save('dic/index.json', [[a['content_id'], plain(a['title'])] for a in ordered])
    for shard in range(0, len(ordered), SHARD):
        texts = {}
        for article in ordered[shard:shard + SHARD]:
            text = markup(article['content'])
            first, _, rest = text.partition('\n')
            # The article repeats its own title as a heading.
            texts[article['content_id']] = rest if first.startswith('# ') and rest else text
        save('dic/%d.json' % (shard // SHARD), texts)

    chapters = collections.defaultdict(collections.Counter)
    totals = collections.Counter()
    for article in ordered:
        for passage in article['associations'].get('passage', []):
            b1, c1, _ = split_ref(passage['start_ref'])
            b2, c2, _ = split_ref(passage['end_ref'])
            if b1 != b2 or c2 - c1 > 2 or not 1 <= b1 <= 66:
                continue
            totals[article['content_id']] += 1
            for chapter in range(c1, c2 + 1):
                chapters[b1, chapter][article['content_id']] += 1
    for n in range(1, 67):
        book = {}
        for (b, chapter), counts in sorted(chapters.items()):
            if b == n:
                # An article about this chapter beats one that names it in passing.
                ranked = sorted(counts, key=lambda i: -counts[i] / math.sqrt(totals[i]))
                book[chapter] = ranked[:MAX_ARTICLES]
        save('dic/capitulos/%02d.json' % n, book)
    print('diccionario:', len(ordered), 'artículos')


def place_names(src):
    """Spanish names by STEPBible id, Wikidata id and English name."""
    names = {}
    for path in glob.glob(os.path.join(src, 'acai', '**', '*.json'), recursive=True):
        with open(path, encoding='utf8') as source:
            place = json.load(source)
        if not isinstance(place, dict) or place.get('type') != 'place':
            continue
        spanish = place['localizations'].get('spa', {}).get('preferred_label')
        if not spanish:
            continue
        for tip in (place.get('alternate_sources') or {}).get('tipnr', []):
            match = re.search(r'([^|]+@\w+\.\d+\.\d+)', tip)
            if match:
                names.setdefault(match.group(1), spanish)
        english = place['localizations'].get('eng', {}).get('preferred_label')
        names.setdefault('=' + str(english), spanish)
        names.setdefault('=' + place['id'].split(':')[1].split('.')[0], spanish)
    return names


# Where the Reina-Valera's word is too far from both names to be matched, each
# checked against its verse.
OVERRIDES = {
    'Bethany 2': 'Betábara',  # Juan 1:28
    'East Square': 'Plaza oriental',  # 2 Crónicas 29:4
    'Galilee 2': 'Goim en Gilgal',  # Josué 12:23
    'Gate of the Foundation': 'Puerta del Cimiento',  # 2 Crónicas 23:5
    'Gibeah 1': 'Gabaa',  # Jueces 19:12
    'Gulloth-mayim': 'Fuentes de aguas',  # Josué 15:19
    'Jezreel 3': 'Jezreel',  # 1 Samuel 25:43
    'Jorkeam': 'Jorcoam',  # 1 Crónicas 2:44
    'Kadesh 2': 'Hodsi',  # 2 Samuel 24:6
    'Kedar': 'Cedar',  # Salmos 120:5
    'Lower Gulloth': 'Fuentes de abajo',  # Josué 15:19
    'Moab': 'Moab',
    'Mount Ephraim': 'Monte de Efraín',  # Jeremías 4:15
    'Mount Gilead': 'Monte de Galaad',  # Jueces 7:3
    'North': 'Reino del norte',  # Daniel 11:6
    'Ophrah 1': 'Ofra',  # Josué 18:23
    'Ophrah 2': 'Ofra',  # Jueces 6:11
    'Rabbah 1': 'Rabá',  # Deuteronomio 3:11
    'Ramah 5': 'Ramot',  # 2 Reyes 8:29
    'Second Quarter': 'Segunda parte de la ciudad',  # 2 Reyes 22:14
    'Serpent’s Stone': 'Peña de Zohelet',  # 1 Reyes 1:9
    'Shihor 2': 'Nilo',  # Isaías 23:3
    'Shikkeron': 'Sicrón',  # Josué 15:11
    'Upper Gulloth': 'Fuentes de arriba',  # Josué 15:19
    'Valley of Gibeon': 'Valle de Gabaón',  # Isaías 28:21
    'Zeredah 2': 'Seredata',  # 2 Crónicas 4:17
}

GENERIC = ('monte montes valle mar rio desierto torre puerta estanque casa campo tierra llanura '
           'llanuras fuente pozo isla camino bosque region ciudad collado encina arroyo lago '
           'huerto roca aguas de del la el los las').split()


def fold(text):
    table = str.maketrans('áéíóúüñÁÉÍÓÚÜÑ', 'aeiouunAEIOUUN')
    return re.sub(r'[^a-z]', '', text.translate(table).lower())


def reina_valera():
    """{BBCCCVVV: text} from the app's own Reina-Valera 1960."""
    verses = {}
    for path in glob.glob(os.path.join(ROOT, 'assets', 'libros', '*.txt')):
        with open(path, encoding='utf8') as source:
            for match in re.finditer(r"^\((\d+), *(\d+), *(\d+), *'(.*)'\)", source.read(), re.M):
                b, c, v = (int(match.group(i)) for i in (1, 2, 3))
                verses[b * 1000000 + c * 1000 + v] = match.group(4)
    return verses


def name_in_text(label, english, verses, bible):
    """The way the Reina-Valera spells this place where it is mentioned.

    The gazetteer is in English and the Spanish labels come from another
    edition ("Siquén") or describe a namesake ("Cesarea (de Capadocia)"), so
    the word the reader actually sees in those verses wins. `None` when no
    word there is close enough, which leaves the published label.
    """
    texts = [bible[v] for v in verses if v in bible]
    if not texts:
        return None
    words = label.split()
    prefix = []
    while len(words) > 1 and fold(words[0]) in GENERIC:
        prefix.append(words.pop(0))
    core = fold(' '.join(words))
    english_core = fold(re.sub(r'^(Mount|(Valley|Sea|Tower|Gate) of(?: the)?) ', '', english))

    # Whole phrases as well as words, so "Ramot de Galaad" is not cut to one.
    name = r'[A-ZÁÉÍÓÚÑ][\wáéíóúñü]+(?:-[\wáéíóúñü]+)*'
    counts = collections.Counter()
    for text in texts:
        found = set()
        for match in re.finditer(name, text):
            found.add(match.group())
            longer = re.match(r'%s(?: (?:de |del )?%s)' % (name, name), text[match.start():])
            if longer:
                found.add(longer.group())
        counts.update(found)

    def closeness(candidate, other):
        return difflib.SequenceMatcher(None, fold(candidate), other).ratio()

    def score(candidate):
        close = max(closeness(candidate, core), closeness(candidate, english_core))
        return close ** 2 * counts[candidate] / len(texts) if close >= 0.72 else 0

    best = max(counts, key=score, default=None)
    if best is None or not score(best) or counts[best] / len(texts) < 0.3:
        return None
    if closeness(best, core) < 0.6 and ' ' not in english:
        prefix = []
    return ' '.join(prefix + [best])


def build_places(src):
    names = place_names(src)
    bible = reina_valera()
    assert len(bible) > 31000, len(bible)
    renamed = []
    with open(os.path.join(src, 'geo', 'ancient.jsonl'), encoding='utf8') as source:
        ancient = [json.loads(line) for line in source]

    places, unnamed, seen = [], [], {}
    for entry in ancient:
        options = []
        for identification in entry['identifications']:
            resolution = next((r for r in identification.get('resolutions', [])
                               if r.get('lonlat')), None)
            if resolution:
                options.append((identification['score']['time_total'], resolution))
        verses = sorted({int(v['sort']) for v in entry.get('verses', []) if int(v['sort'][:2]) <= 66})
        if not options or not verses:
            continue
        score, best = max(options, key=lambda o: o[0])
        if score <= 0:
            continue
        english = entry['friendly_id']
        base = re.sub(r' \d+$', '', english)
        step = entry.get('linked_data', {}).get('s3b25cf', {})
        keys = [k for k in step.get('ids', [step.get('id')]) if k]
        # The exact name first: the STEPBible id groups every name a place had.
        tries = ['=' + base, '=' + base.replace(' ', ''), *keys]
        if english != base:
            tries = [*keys, '=' + base]
        spanish = next((names[k] for k in tries if k in names), None)
        if not spanish:
            unnamed.append(english)
        label = re.sub(r'\s*\(.*?\)', '', spanish or base)
        found = name_in_text(label, base, verses, bible)
        if found and fold(found) != fold(label):
            renamed.append('%s: %s > %s' % (english, label, found))
        name = OVERRIDES.get(english) or found or label
        lon, lat = (round(float(x), 5) for x in best['lonlat'].split(','))
        seen[english] = len(places)
        places.append({
            'n': name[0].upper() + name[1:], 'en': base, 't': entry['types'][0], 'lat': lat, 'lon': lon,
            'c': min(score, 1000), 'o': len(options), 'v': verses,
            'u': '%s/%s' % (entry['id'], entry['url_slug']),
        })

    routes, problems = [], []
    for key, title, citation, book, first, last, stops in ROUTES:
        resolved = []
        for english, verse in stops:
            chapter, number = map(int, verse.split(':'))
            ref = book * 1000000 + chapter * 1000 + number
            match = [i for i, p in enumerate(places) if p['en'] == english and ref in p['v']]
            if len(match) != 1:
                near = [p['en'] for p in places if ref in p['v']]
                problems.append('%s: %s no está en %s (hay %s)' % (key, english, verse, near))
                continue
            resolved.append([match[0], ref])
        routes.append({'id': key, 'titulo': title, 'cita': citation, 'libro': book,
                       'de': first, 'a': last, 'paradas': resolved})

    if '--verbose' in sys.argv:
        print('\n'.join(renamed))
    print('nombres tomados de la Reina-Valera:', len(renamed))
    if problems:
        raise SystemExit('\n'.join(problems))

    save('lugares.json', {'lugares': places, 'rutas': routes})
    print('lugares:', len(places), '- sin nombre español:', len(unnamed), unnamed[:60])


def build_references(src):
    def code(osis):
        book, chapter, verse = osis.split('.')
        return BOOK[book] * 1000000 + int(chapter) * 1000 + int(verse)

    refs = collections.defaultdict(list)
    with zipfile.ZipFile(os.path.join(src, 'xref.zip')) as archive:
        with archive.open('cross_references.txt') as source:
            for line in io.TextIOWrapper(source, 'utf8'):
                cells = line.rstrip('\n').split('\t')
                if line.startswith('From') or int(cells[2]) <= 0:
                    continue
                start, _, end = cells[1].partition('-')
                refs[code(cells[0])].append((int(cells[2]), code(start), code(end or start)))
    books = collections.defaultdict(dict)
    for source, targets in sorted(refs.items()):
        targets.sort(key=lambda t: (-t[0], t[1]))
        books[source // 1000000]['%d:%d' % (source // 1000 % 1000, source % 1000)] = [
            [a, b] if a != b else [a] for _, a, b in targets[:MAX_REFS]]
    for n in range(1, 67):
        save('ref/%02d.json' % n, books[n])
    print('referencias para', len(refs), 'versículos')


if __name__ == '__main__':
    sys.stdout.reconfigure(encoding='utf8')
    folder = sys.argv[1]
    if '--download' in sys.argv:
        download(folder)
    build_places(folder)
    build_notes(folder)
    build_dictionary(folder)
    build_references(folder)
