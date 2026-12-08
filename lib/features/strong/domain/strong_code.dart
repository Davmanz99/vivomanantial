/// How many numbers share one dictionary shard file. Chosen so each shard
/// stays around 90 KB: small enough to parse without a stutter, large enough
/// that browsing cross-references rarely reaches for a new file.
const _shardSize = 500;

final RegExp _codePattern = RegExp(r'^([GHgh])\s*0*(\d{1,5})$');

/// Which file under `assets/strong/dict/` holds [code].
///
/// `tool/build_strong_assets.py` splits the shards by exactly this rule; the
/// two have to agree or half the dictionary becomes unreachable, so a test
/// checks a handful of known codes against the files on disk.
String strongShardOf(String code) {
  final number = int.parse(code.substring(1));
  return '${code[0]}${number ~/ _shardSize}';
}

/// Turns what a reader typed or what a link carried into the canonical form
/// used by the assets ("h0430" and "H430" both become "H430"), or `null`
/// when it isn't a Strong's number at all.
String? normalizeStrongCode(String input) {
  final match = _codePattern.firstMatch(input.trim());
  if (match == null) return null;

  final number = int.parse(match.group(2)!);
  if (number == 0) return null;

  return '${match.group(1)!.toUpperCase()}$number';
}

/// The link into a single entry of the dictionary.
String strongEntryRoute(String code) => '/strong/$code';

/// The link into the tagged words of one verse.
String strongVerseRoute({required String book, required int chapter, required int verse}) {
  return '/bible/${Uri.encodeComponent(book)}/strong?chapter=$chapter&verse=$verse';
}
