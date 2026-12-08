import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../bible/domain/bible_reference_parser.dart';
import '../../../daily_verse/presentation/providers/daily_verse_providers.dart';
import '../theme/accessible_style.dart';
import '../widgets/big_message.dart';
import '../widgets/big_widgets.dart';
import 'big_bible_pages.dart';

class BigDailyVersePage extends ConsumerWidget {
  const BigDailyVersePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final style = AccessibleStyle.of(context);

    return BigPage(
      title: 'Versículo del día',
      body: ref.watch(todayVerseProvider).when(
            loading: () => const BigMessage(text: 'Cargando…'),
            error: (_, __) => const BigMessage(text: 'No se pudo cargar el versículo.'),
            data: (verse) {
              final matches = findBibleReferences(verse.reference);
              final reference = matches.isEmpty ? null : matches.first.reference;

              return Scrollbar(
                child: ListView(
                  padding: EdgeInsets.fromLTRB(
                    style.gutter,
                    style.gutter * 1.5,
                    style.gutter * 1.8,
                    style.gutter * 2,
                  ),
                  children: [
                    Text(
                      verse.text,
                      style: style.readingStyle().copyWith(fontSize: style.reading * 1.15),
                    ),
                    SizedBox(height: style.gap * 1.5),
                    Text(
                      verse.reference,
                      textAlign: TextAlign.end,
                      style: TextStyle(
                        fontSize: style.title,
                        fontWeight: FontWeight.w900,
                        color: style.accent,
                      ),
                    ),
                    if (reference != null) ...[
                      SizedBox(height: style.gap * 3),
                      BigButton(
                        icon: Icons.menu_book_rounded,
                        label: 'Leer el capítulo entero',
                        subtitle: '${reference.book} ${reference.chapter}',
                        onPressed: () => context.push(
                          bigReaderRoute(
                            reference.book,
                            reference.chapter,
                            verse: reference.verse,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              );
            },
          ),
    );
  }
}
