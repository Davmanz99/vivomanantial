import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../hymnal/domain/entities/hymn.dart';
import '../../../hymnal/presentation/providers/hymn_providers.dart';
import '../theme/accessible_style.dart';
import '../widgets/big_message.dart';
import '../widgets/big_widgets.dart';

String bigHymnRoute(int number) => '/himnos/$number';

/// A telephone keypad for the hymn number.
///
/// With 450-odd hymns a list is a very long scroll at this size; the number
/// is what gets announced from the pulpit anyway, and a keypad's twelve keys
/// can each be the size of a hand.
class BigHymnKeypadPage extends ConsumerStatefulWidget {
  const BigHymnKeypadPage({super.key});

  @override
  ConsumerState<BigHymnKeypadPage> createState() => _BigHymnKeypadPageState();
}

class _BigHymnKeypadPageState extends ConsumerState<BigHymnKeypadPage> {
  static const _maxDigits = 3;

  String _typed = '';

  void _type(String digit) {
    if (_typed.length >= _maxDigits) return;
    // A leading zero would never match a hymn.
    if (_typed.isEmpty && digit == '0') return;
    setState(() => _typed += digit);
  }

  void _erase() {
    if (_typed.isEmpty) return;
    setState(() => _typed = _typed.substring(0, _typed.length - 1));
  }

  @override
  Widget build(BuildContext context) {
    final style = AccessibleStyle.of(context);
    final hymns = ref.watch(hymnListProvider).valueOrNull ?? const <Hymn>[];
    final number = int.tryParse(_typed);
    final match = number == null ? null : hymns.where((hymn) => hymn.number == number).firstOrNull;

    final display = _Display(typed: _typed, match: match, loaded: hymns.isNotEmpty);
    final screenHeight = MediaQuery.sizeOf(context).height;
    final listButton = ShrinkToFit(
      maxHeight: screenHeight * 0.18,
      alignment: Alignment.center,
      child: BigButton(
        icon: Icons.list_rounded,
        label: 'Ver la lista',
        outlined: true,
        onPressed: () => context.push('/himnos/lista'),
      ),
    );
    final keypad = _Keypad(
      onDigit: _type,
      onErase: _typed.isEmpty ? null : _erase,
      onOpen: match == null ? null : () => context.push(bigHymnRoute(match.number)),
    );

    return BigPage(
      title: 'Himnos',
      body: Padding(
        padding: EdgeInsets.all(style.gutter),
        child: LayoutBuilder(
          builder: (context, constraints) {
            // Side by side when the tablet is on its side: stacked, the keys
            // would be squashed to slivers by the display above them.
            if (constraints.maxWidth > constraints.maxHeight * 1.1) {
              return Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Expanded(
                          child: ShrinkToFit(
                            maxHeight: double.infinity,
                            alignment: Alignment.center,
                            child: display,
                          ),
                        ),
                        SizedBox(height: style.gap),
                        listButton,
                      ],
                    ),
                  ),
                  SizedBox(width: style.gutter),
                  Expanded(child: keypad),
                ],
              );
            }

            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                ShrinkToFit(
                  maxHeight: screenHeight * 0.25,
                  alignment: Alignment.center,
                  child: display,
                ),
                SizedBox(height: style.gap),
                Expanded(child: keypad),
                SizedBox(height: style.gap),
                listButton,
              ],
            );
          },
        ),
      ),
    );
  }
}

class _Display extends StatelessWidget {
  const _Display({required this.typed, required this.match, required this.loaded});

  final String typed;
  final Hymn? match;
  final bool loaded;

  @override
  Widget build(BuildContext context) {
    final style = AccessibleStyle.of(context);

    final String hint;
    if (typed.isEmpty) {
      hint = 'Escribe el número del himno';
    } else if (!loaded) {
      hint = 'Cargando…';
    } else if (match == null) {
      hint = 'No hay ningún himno con ese número';
    } else {
      hint = match!.title;
    }

    return Container(
      padding: EdgeInsets.all(style.gap),
      decoration: BoxDecoration(
        border: Border.all(color: style.text, width: style.border),
        borderRadius: BorderRadius.circular(style.radius),
      ),
      child: Semantics(
        liveRegion: true,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              typed.isEmpty ? '—' : typed,
              style: TextStyle(
                fontSize: style.title * 2,
                height: 1.05,
                fontWeight: FontWeight.w900,
                color: style.accent,
              ),
            ),
            Text(
              hint,
              textAlign: TextAlign.center,
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: style.label * 0.85,
                height: 1.2,
                fontWeight: FontWeight.w700,
                color: style.text,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Keypad extends StatelessWidget {
  const _Keypad({required this.onDigit, required this.onErase, required this.onOpen});

  final ValueChanged<String> onDigit;
  final VoidCallback? onErase;
  final VoidCallback? onOpen;

  @override
  Widget build(BuildContext context) {
    final style = AccessibleStyle.of(context);

    // Keys share out whatever height the screen leaves them instead of
    // insisting on the usual button height, so the minimum is lifted.
    Widget digit(String value) => BigButton(
          label: value,
          center: true,
          singleLine: true,
          outlined: true,
          minHeight: 0,
          labelScale: 1.5,
          onPressed: () => onDigit(value),
        );

    final rows = <List<Widget>>[
      [digit('1'), digit('2'), digit('3')],
      [digit('4'), digit('5'), digit('6')],
      [digit('7'), digit('8'), digit('9')],
      [
        BigButton(
          label: 'Borrar',
          center: true,
          singleLine: true,
          outlined: true,
          minHeight: 0,
          onPressed: onErase,
        ),
        digit('0'),
        BigButton(
          label: 'Abrir',
          center: true,
          singleLine: true,
          minHeight: 0,
          onPressed: onOpen,
        ),
      ],
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var r = 0; r < rows.length; r++) ...[
          if (r > 0) SizedBox(height: style.gap * 0.7),
          Expanded(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (var c = 0; c < rows[r].length; c++) ...[
                  if (c > 0) SizedBox(width: style.gap * 0.7),
                  Expanded(child: rows[r][c]),
                ],
              ],
            ),
          ),
        ],
      ],
    );
  }
}

class BigHymnListPage extends ConsumerWidget {
  const BigHymnListPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final style = AccessibleStyle.of(context);

    return BigPage(
      title: 'Lista de himnos',
      body: ref.watch(hymnListProvider).when(
            loading: () => const BigMessage(text: 'Cargando…'),
            error: (_, __) => const BigMessage(text: 'No se pudieron cargar los himnos.'),
            data: (hymns) => BigGrid(
              minTileWidth: style.label * 12,
              itemCount: hymns.length,
              itemBuilder: (context, index) {
                final hymn = hymns[index];
                return BigButton(
                  label: '${hymn.number}. ${hymn.title}',
                  outlined: true,
                  onPressed: () => context.push(bigHymnRoute(hymn.number)),
                );
              },
            ),
          ),
    );
  }
}

/// Hymn verses arrive labelled inline — "1.- Ven, oh…", now and then "1)"
/// or "1.", and "CORO:" for the chorus. The label is pulled out and shown on
/// its own line, so it doesn't read as the first word of the verse.
final _stanzaNumber = RegExp(r'^\s*(\d+)\s*(?:\.-|\.|\)|-)\s*');
final _chorusLabel = RegExp(r'^\s*coro\s*:\s*', caseSensitive: false);

class BigHymnPage extends ConsumerWidget {
  const BigHymnPage({super.key, required this.number});

  final int number;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final style = AccessibleStyle.of(context);
    final hymns = ref.watch(hymnListProvider);
    final all = hymns.valueOrNull ?? const <Hymn>[];
    final index = all.indexWhere((hymn) => hymn.number == number);
    final hymn = index < 0 ? null : all[index];
    final previous = index > 0 ? all[index - 1] : null;
    final next = index >= 0 && index < all.length - 1 ? all[index + 1] : null;

    final Widget body;
    if (hymns.isLoading) {
      body = const BigMessage(text: 'Cargando…');
    } else if (hymn == null) {
      body = BigMessage(text: 'No hay ningún himno con el número $number.');
    } else {
      body = Scrollbar(
        child: ListView(
          key: PageStorageKey('hymn-$number'),
          padding: EdgeInsets.fromLTRB(
            style.gutter,
            style.gutter,
            style.gutter * 1.8,
            style.gutter * 3,
          ),
          children: [
            Text(hymn.title, style: style.titleStyle().copyWith(color: style.accent)),
            SizedBox(height: style.gap * 1.5),
            for (final stanza in hymn.verses) _Stanza(text: stanza),
          ],
        ),
      );
    }

    return BigPage(
      title: 'Himno $number',
      body: body,
      bottom: Row(
        children: [
          Expanded(
            child: BigButton(
              label: 'Anterior',
              center: true,
              outlined: true,
              singleLine: true,
              onPressed: previous == null
                  ? null
                  : () => context.pushReplacement(bigHymnRoute(previous.number)),
            ),
          ),
          SizedBox(width: style.gap),
          Expanded(
            child: BigButton(
              label: 'Siguiente',
              center: true,
              singleLine: true,
              onPressed:
                  next == null ? null : () => context.pushReplacement(bigHymnRoute(next.number)),
            ),
          ),
        ],
      ),
    );
  }
}

class _Stanza extends StatelessWidget {
  const _Stanza({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    final style = AccessibleStyle.of(context);
    final number = _stanzaNumber.firstMatch(text);
    final chorus = number == null ? _chorusLabel.firstMatch(text) : null;
    final label = number != null ? 'Estrofa ${number.group(1)}' : (chorus != null ? 'Coro' : null);
    final lines = text.substring((number ?? chorus)?.end ?? 0);

    return Padding(
      padding: EdgeInsets.only(bottom: style.gap * 2),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (label != null)
            Text(
              label,
              style: TextStyle(
                fontSize: style.small,
                fontWeight: FontWeight.w900,
                color: style.accent,
              ),
            ),
          Text(lines.trim(), style: style.readingStyle()),
        ],
      ),
    );
  }
}
