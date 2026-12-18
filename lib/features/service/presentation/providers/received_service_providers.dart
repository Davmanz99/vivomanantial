import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../bible/presentation/providers/bible_providers.dart';
import '../../../hymnal/presentation/providers/hymn_providers.dart';
import '../../../quizzes/presentation/providers/quiz_providers.dart' show quizWebAppUrl;
import '../../domain/entities/service_item.dart';
import '../../domain/entities/service_order.dart';
import '../../domain/service_link_codec.dart';
import 'passage_lookup.dart';

/// The in-app route that opens a service someone sent.
String receivedServiceRoute(String data) => '/recibir/$data';

/// The link that sends a copy of [order]. The web version, like the team's
/// link: it opens for anyone, and in the app where it is installed.
String serviceCopyUrl(ServiceOrder order) =>
    '$quizWebAppUrl#${receivedServiceRoute(ServiceLinkCodec.encode(order))}';

/// The service inside a received link, with its lyrics and verses filled in
/// from this device. Null if the link cannot be read.
final receivedServiceProvider =
    FutureProvider.autoDispose.family<ServiceOrder?, String>((ref, data) async {
  final order = ServiceLinkCodec.decode(data);
  if (order == null) return null;

  final items = <ServiceItem>[];
  for (final item in order.items) {
    var slides = item.slides;
    var citations = const <ServiceBlock>[];
    // A point that cannot be filled in still arrives, with its title and
    // notes: losing it would lose a part of the service.
    try {
      slides = switch (item.kind) {
        ServiceItemKind.hymn => await _hymnSlides(ref, item),
        ServiceItemKind.verse => await _verseSlides(ref, item),
        _ => item.slides,
      };
      if (item.notes case final notes?) {
        citations = await ref.read(noteCitationsProvider)(notes, const []);
      }
    } catch (error) {
      debugPrint('No se pudo completar ${item.title}: $error');
    }
    items.add(ServiceItem(
      kind: item.kind,
      id: item.id,
      title: item.title,
      subtitle: item.subtitle,
      route: item.route,
      slides: slides,
      noteCitations: citations,
      notes: item.notes,
    ));
  }
  return order.copyWith(items: items);
});

Future<List<ServiceBlock>> _hymnSlides(Ref ref, ServiceItem item) async {
  final hymns = await ref.read(hymnListProvider.future);
  return [
    for (final hymn in hymns)
      if ('${hymn.number}' == item.id)
        for (final stanza in hymn.verses) ServiceBlock(text: stanza),
  ];
}

/// A verse's id is `book|chapter|number` (see `verse_actions_sheet.dart`).
Future<List<ServiceBlock>> _verseSlides(Ref ref, ServiceItem item) async {
  final parts = item.id.split('|');
  if (parts.length != 3) return const [];
  final chapter = int.tryParse(parts[1]);
  final number = int.tryParse(parts[2]);
  if (chapter == null || number == null) return const [];

  final verses = await ref.read(bibleRepositoryProvider).getVerses(parts[0], chapter: chapter);
  return [
    for (final verse in verses)
      if (verse.number == number) ServiceBlock(text: verse.text, label: verse.reference),
  ];
}
