import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../shared/widgets/app_back_button.dart';
import '../../../../shared/widgets/async_value_view.dart';
import '../../../../shared/widgets/content_row.dart';
import '../../../../shared/widgets/icon_tile.dart';
import '../../../../shared/widgets/page_header.dart';
import '../../../../shared/widgets/searchable_number_dialog.dart';
import '../../domain/entities/hymn.dart';
import '../providers/hymn_providers.dart';

class HymnListPage extends ConsumerWidget {
  const HymnListPage({super.key});

  Future<void> _searchByNumber(BuildContext context, List<Hymn> hymns) async {
    final number = await SearchableNumberDialog.show(
      context,
      title: 'Buscar Himno por Número',
      label: 'Número de Himno',
    );
    if (number == null) return;

    Hymn? match;
    for (final hymn in hymns) {
      if (hymn.number == number) {
        match = hymn;
        break;
      }
    }
    if (match == null) {
      if (!context.mounted) return;
      showDialog<void>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Himno no encontrado'),
          content: Text('El himno con el número $number no se encuentra en la lista.'),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Aceptar'),
            ),
          ],
        ),
      );
      return;
    }

    if (!context.mounted) return;
    context.push('/hymnal/${match.number}');
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final hymns = ref.watch(hymnListProvider);

    return Scaffold(
      appBar: AppBar(
        leading: const AppBackButton(fallbackLocation: '/'),
        title: const Text('Vivo Manantial'),
      ),
      body: AsyncValueView(
        value: hymns,
        data: (context, hymns) => ListView.separated(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
          // Two extra leading slots: the page header and the search field.
          itemCount: hymns.length + 2,
          separatorBuilder: (context, index) => SizedBox(
            height: switch (index) { 0 => 20, 1 => 14, _ => 10 },
          ),
          itemBuilder: (context, index) {
            if (index == 0) {
              return PageHeader(
                title: 'Himnario',
                subtitle: 'Busca entre ${hymns.length} himnos de alabanza y adoración',
              );
            }
            if (index == 1) {
              return SearchTrigger(
                hintText: 'Buscar por número...',
                onTap: () => _searchByNumber(context, hymns),
              );
            }

            final hymn = hymns[index - 2];
            return ContentRow(
              leading: NumberTile(label: hymn.number.toString().padLeft(3, '0')),
              title: hymn.title,
              onTap: () => context.push('/hymnal/${hymn.number}'),
            );
          },
        ),
      ),
    );
  }
}
