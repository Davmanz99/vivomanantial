import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../bible/presentation/providers/bible_providers.dart';
import '../theme/accessible_style.dart';
import '../widgets/big_widgets.dart';
import 'big_bible_pages.dart';

/// The whole app reduced to a handful of huge buttons: today's verse, where
/// the reader left off, the Bible, the hymnal and the size controls.
class BigHomePage extends ConsumerWidget {
  const BigHomePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final style = AccessibleStyle.of(context);
    final position = ref.watch(readingPositionProvider);

    final buttons = <Widget>[
      BigButton(
        icon: Icons.wb_sunny_rounded,
        label: 'Versículo del día',
        onPressed: () => context.push('/versiculo'),
      ),
      if (position != null)
        BigButton(
          icon: Icons.play_arrow_rounded,
          label: 'Seguir leyendo',
          subtitle: '${position.book} ${position.chapter ?? 1}',
          onPressed: () => context.push(bigReaderRoute(position.book, position.chapter ?? 1)),
        ),
      BigButton(
        icon: Icons.menu_book_rounded,
        label: 'Biblia',
        onPressed: () => context.push('/biblia'),
      ),
      BigButton(
        icon: Icons.music_note_rounded,
        label: 'Himnos',
        onPressed: () => context.push('/himnos'),
      ),
      BigButton(
        icon: Icons.text_increase_rounded,
        label: 'Tamaño y colores',
        outlined: true,
        onPressed: () => context.push('/ajustes'),
      ),
    ];

    return BigPage(
      title: 'Vivo Manantial',
      showBack: false,
      body: BigGrid(
        minTileWidth: style.label * 9,
        itemCount: buttons.length,
        itemBuilder: (context, index) => buttons[index],
      ),
    );
  }
}
