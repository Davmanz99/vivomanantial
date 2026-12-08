import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../routes/accessible_router.dart';
import '../../data/accessible_prefs.dart';
import '../providers/accessible_providers.dart';
import '../theme/accessible_style.dart';
import '../widgets/big_widgets.dart';

class BigSettingsPage extends ConsumerStatefulWidget {
  const BigSettingsPage({super.key});

  @override
  ConsumerState<BigSettingsPage> createState() => _BigSettingsPageState();
}

class _BigSettingsPageState extends ConsumerState<BigSettingsPage> {
  /// Leaving the mode drops the reader into the normal, small app, which
  /// they may not be able to find their way back from — so it takes a
  /// second, deliberate tap on a different button.
  bool _confirmingExit = false;

  @override
  Widget build(BuildContext context) {
    final style = AccessibleStyle.of(context);
    final preference = ref.watch(accessiblePreferenceProvider);
    final controller = ref.read(accessiblePreferenceProvider.notifier);

    Widget heading(String text) => Padding(
          padding: EdgeInsets.only(top: style.gap * 2.5, bottom: style.gap),
          child: Semantics(header: true, child: Text(text, style: style.titleStyle())),
        );

    return BigPage(
      title: 'Tamaño y colores',
      body: Scrollbar(
        child: ListView(
          padding: EdgeInsets.fromLTRB(style.gutter, 0, style.gutter * 1.8, style.gutter * 3),
          children: [
            heading('Tamaño de la letra'),
            Container(
              padding: EdgeInsets.all(style.gap),
              decoration: BoxDecoration(
                border: Border.all(color: style.text, width: style.border),
                borderRadius: BorderRadius.circular(style.radius),
              ),
              child: Text(
                'En el principio creó Dios los cielos y la tierra.',
                style: style.readingStyle(),
              ),
            ),
            SizedBox(height: style.gap),
            Row(
              children: [
                Expanded(
                  child: BigButton(
                    icon: Icons.text_decrease_rounded,
                    label: 'Más pequeña',
                    outlined: true,
                    onPressed: controller.canShrink ? controller.smaller : null,
                  ),
                ),
                SizedBox(width: style.gap),
                Expanded(
                  child: BigButton(
                    icon: Icons.text_increase_rounded,
                    label: 'Más grande',
                    onPressed: controller.canGrow ? controller.bigger : null,
                  ),
                ),
              ],
            ),
            heading('Colores'),
            for (final contrast in AccessibleContrast.values) ...[
              _ContrastOption(
                contrast: contrast,
                selected: contrast == preference.contrast,
                onTap: () => controller.setContrast(contrast),
              ),
              SizedBox(height: style.gap),
            ],
            heading('Salir'),
            if (!_confirmingExit)
              BigButton(
                icon: Icons.logout_rounded,
                label: 'Volver a la app normal',
                outlined: true,
                onPressed: () => setState(() => _confirmingExit = true),
              )
            else ...[
              Text(
                '¿Seguro? La letra volverá a ser pequeña.',
                style: style.readingStyle(),
              ),
              SizedBox(height: style.gap),
              BigButton(
                icon: Icons.close_rounded,
                label: 'No, quedarme aquí',
                onPressed: () => setState(() => _confirmingExit = false),
              ),
              SizedBox(height: style.gap),
              BigButton(
                icon: Icons.logout_rounded,
                label: 'Sí, salir',
                outlined: true,
                onPressed: () {
                  // Back to the start first, so turning the mode on again
                  // later opens on the home buttons, not on this screen.
                  accessibleRouter.go('/');
                  controller.setEnabled(false);
                },
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// A sample of each colour scheme drawn in its own colours, so the choice
/// is made by looking rather than by reading the name.
class _ContrastOption extends StatelessWidget {
  const _ContrastOption({required this.contrast, required this.selected, required this.onTap});

  final AccessibleContrast contrast;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final style = AccessibleStyle.of(context);

    return Semantics(
      button: true,
      selected: selected,
      label: contrast.label,
      excludeSemantics: true,
      child: Material(
        color: contrast.background,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(style.radius),
          side: BorderSide(
            color: selected ? style.accent : contrast.text,
            width: selected ? style.border * 3 : style.border,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: style.buttonHeight),
            child: Padding(
              padding: EdgeInsets.all(style.gap),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      contrast.label,
                      style: TextStyle(
                        fontSize: style.label,
                        fontWeight: FontWeight.w900,
                        color: contrast.text,
                      ),
                    ),
                  ),
                  Container(
                    width: style.icon * 1.4,
                    height: style.icon * 1.4,
                    decoration: BoxDecoration(color: contrast.accent, shape: BoxShape.circle),
                    child: selected
                        ? Icon(Icons.check_rounded, size: style.icon, color: contrast.onAccent)
                        : null,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
