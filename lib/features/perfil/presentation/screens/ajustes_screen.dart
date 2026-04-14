import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/providers/settings_provider.dart';

class AjustesScreen extends ConsumerWidget {
  const AjustesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final push = ref.watch(pushNotifProvider);
    final local = ref.watch(localNotifProvider);
    final theme = ref.watch(darkModeProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Configuración')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _SectionTitle('Notificaciones'),
          SwitchListTile(
            title: const Text('Notificaciones Push'),
            subtitle:
                const Text('Alertas de salud y recordatorios importantes'),
            value: push,
            onChanged: (v) {
              ref.read(pushNotifProvider.notifier).state = v;
              SettingsService.setBool('push_notif', v);
            },
          ),
          SwitchListTile(
            title: const Text('Recordatorios Locales'),
            subtitle: const Text('Avisos diarios de alimentación y paseos'),
            value: local,
            onChanged: (v) {
              ref.read(localNotifProvider.notifier).state = v;
              SettingsService.setBool('local_notif', v);
            },
          ),
          const Divider(height: 48),
          _SectionTitle('Apariencia'),
          ListTile(
            title: const Text('Tema de la aplicación'),
            subtitle: Text(theme == ThemeMode.system
                ? 'Seguir sistema'
                : theme == ThemeMode.light
                    ? 'Claro'
                    : 'Oscuro'),
            trailing: const Icon(Icons.palette_outlined),
            onTap: () => _showThemePicker(context, ref),
          ),
          const Divider(height: 48),
          _SectionTitle('Información'),
          const ListTile(
            title: Text('Versión'),
            subtitle: Text('1.0.0 (Producción Ready)'),
          ),
        ],
      ),
    );
  }

  void _showThemePicker(BuildContext context, WidgetRef ref) {
    showModalBottomSheet(
      context: context,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.brightness_auto),
              title: const Text('Seguir sistema'),
              onTap: () => _updateTheme(context, ref, ThemeMode.system),
            ),
            ListTile(
              leading: const Icon(Icons.light_mode),
              title: const Text('Claro'),
              onTap: () => _updateTheme(context, ref, ThemeMode.light),
            ),
            ListTile(
              leading: const Icon(Icons.dark_mode),
              title: const Text('Oscuro'),
              onTap: () => _updateTheme(context, ref, ThemeMode.dark),
            ),
          ],
        ),
      ),
    );
  }

  void _updateTheme(BuildContext context, WidgetRef ref, ThemeMode mode) {
    ref.read(darkModeProvider.notifier).state = mode;
    SettingsService.setString('theme_mode', mode.name);
    Navigator.pop(context);
  }
}

class _SectionTitle extends StatelessWidget {
  final String text;
  const _SectionTitle(this.text);
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Text(text,
          style: const TextStyle(
            color: AppTheme.primaryColor,
            fontWeight: FontWeight.bold,
            fontSize: 14,
          )),
    );
  }
}
