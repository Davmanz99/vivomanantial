import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/services/notification_service.dart';
import '../../../../core/theme/app_palette.dart';
import '../../../../shared/widgets/app_back_button.dart';
import '../providers/notification_providers.dart';
import '../providers/settings_providers.dart';

class SettingsPage extends ConsumerWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final preference = ref.watch(themeSettingsProvider);
    final controller = ref.read(themeSettingsProvider.notifier);

    return Scaffold(
      appBar: AppBar(
        leading: const AppBackButton(fallbackLocation: '/'),
        title: const Text('Ajustes'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16.0),
        children: [
          Text('Paleta de colores', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 12),
          Wrap(
            spacing: 16,
            runSpacing: 16,
            children: [
              for (final palette in AppPalette.values)
                _PaletteSwatch(
                  palette: palette,
                  selected: palette == preference.palette,
                  onTap: () => controller.setPalette(palette),
                ),
            ],
          ),
          const SizedBox(height: 32),
          Text('Apariencia', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 12),
          SegmentedButton<ThemeMode>(
            segments: const [
              ButtonSegment(value: ThemeMode.light, label: Text('Claro'), icon: Icon(Icons.light_mode)),
              ButtonSegment(value: ThemeMode.dark, label: Text('Oscuro'), icon: Icon(Icons.dark_mode)),
              ButtonSegment(value: ThemeMode.system, label: Text('Sistema'), icon: Icon(Icons.brightness_auto)),
            ],
            selected: {preference.themeMode},
            onSelectionChanged: (selection) => controller.setThemeMode(selection.first),
          ),
          // Absent rather than disabled where the platform can't notify (web),
          // so nothing on screen promises something that cannot happen.
          if (NotificationService.isSupported) ...[
            const SizedBox(height: 32),
            Text('Recordatorio diario', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 4),
            const _DailyVerseReminder(),
          ],
          const SizedBox(height: 32),
          Text('Tamaño de letra', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 4),
          Card(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
              child: Column(
                children: [
                  Text(
                    'Vivo Manantial',
                    style: TextStyle(fontSize: 20 * preference.fontScale, fontWeight: FontWeight.bold),
                  ),
                  Slider(
                    value: preference.fontScale,
                    min: 0.8,
                    max: 1.4,
                    divisions: 6,
                    label: '${(preference.fontScale * 100).round()}%',
                    onChanged: controller.setFontScale,
                  ),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: const [
                      Text('A', style: TextStyle(fontSize: 14)),
                      Text('A', style: TextStyle(fontSize: 26)),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// The opt-in for the daily verse reminder: one switch, one time, and
/// nothing else. The time picker only appears once the reminder is on, so
/// the section reads as a single decision rather than a settings panel.
class _DailyVerseReminder extends ConsumerWidget {
  const _DailyVerseReminder();

  Future<void> _pickTime(BuildContext context, WidgetRef ref, NotificationPreferenceTime current) async {
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: current.hour, minute: current.minute),
      helpText: 'Hora del recordatorio',
    );
    if (picked == null) return;
    await ref.read(notificationSettingsProvider.notifier).setTime(picked.hour, picked.minute);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final preference = ref.watch(notificationSettingsProvider);

    return Card(
      child: Column(
        children: [
          SwitchListTile(
            value: preference.dailyVerseEnabled,
            title: const Text('Versículo del día'),
            subtitle: const Text('Un aviso al día con el versículo de hoy.'),
            onChanged: (enabled) async {
              final granted =
                  await ref.read(notificationSettingsProvider.notifier).setEnabled(enabled);
              if (granted || !context.mounted) return;

              // The system permission was declined, so the switch stays off
              // and says why instead of leaving the reader waiting for a
              // reminder that can never arrive.
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text(
                    'Para recibir el recordatorio, activa las notificaciones '
                    'de Vivo Manantial en los ajustes del teléfono.',
                  ),
                  duration: Duration(seconds: 5),
                ),
              );
            },
          ),
          if (preference.dailyVerseEnabled)
            ListTile(
              leading: const Icon(Icons.schedule),
              title: const Text('Hora'),
              trailing: Text(
                preference.formattedTime,
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
              ),
              onTap: () => _pickTime(
                context,
                ref,
                (hour: preference.hour, minute: preference.minute),
              ),
            ),
        ],
      ),
    );
  }
}

typedef NotificationPreferenceTime = ({int hour, int minute});

class _PaletteSwatch extends StatelessWidget {
  const _PaletteSwatch({required this.palette, required this.selected, required this.onTap});

  final AppPalette palette;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: palette.seedColor,
              shape: BoxShape.circle,
              border: selected
                  ? Border.all(color: Theme.of(context).colorScheme.onSurface, width: 3)
                  : null,
            ),
            child: selected
                ? const Icon(Icons.check, color: Colors.white)
                : null,
          ),
          const SizedBox(height: 6),
          Text(palette.label, style: Theme.of(context).textTheme.bodySmall),
        ],
      ),
    );
  }
}
