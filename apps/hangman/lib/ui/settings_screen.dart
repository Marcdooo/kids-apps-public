import 'package:flutter/material.dart';

import '../core/app_config.dart';
import '../core/app_controller.dart';
import 'store_links_section.dart';

/// How to play, display options, language and privacy.
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key, required this.controller});

  final AppController controller;

  Future<void> _confirmReset(BuildContext context) async {
    final strings = controller.strings;
    final yes = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(strings.t('reset_confirm_title')),
        content: Text(strings.t('reset_confirm_text')),
        actions: [
          TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: Text(strings.t('cancel'))),
          TextButton(
              key: const ValueKey('reset-yes'),
              onPressed: () => Navigator.of(context).pop(true),
              child: Text(strings.t('ok'))),
        ],
      ),
    );
    if (yes == true) await controller.resetAll();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final strings = controller.strings;
        final title = Theme.of(context).textTheme.titleLarge;
        return Scaffold(
          appBar: AppBar(title: Text(strings.t('settings'))),
          body: SafeArea(
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Text(strings.t('how_title'), style: title),
                const SizedBox(height: 8),
                Text(strings.t('how_text')),
                const Divider(height: 32),
                Text(strings.t('reset_title'), style: title),
                const SizedBox(height: 8),
                Text(strings.t('reset_text')),
                const SizedBox(height: 8),
                Align(
                  alignment: Alignment.centerLeft,
                  child: OutlinedButton(
                    key: const ValueKey('reset'),
                    onPressed: () => _confirmReset(context),
                    child: Text(strings.t('reset_button')),
                  ),
                ),
                const Divider(height: 32),
                Text(strings.t('language'), style: title),
                for (final entry in AppConfig.languages.entries)
                  ListTile(
                    title: Text(entry.value),
                    trailing: entry.key == strings.languageCode
                        ? const Icon(Icons.check)
                        : null,
                    onTap: () => controller.setLanguage(entry.key),
                  ),
                const Divider(height: 32),
                StoreLinksSection(strings: strings),
                const Divider(height: 32),
                Text(strings.t('privacy_title'), style: title),
                const SizedBox(height: 8),
                Text(strings.t('privacy_text')),
              ],
            ),
          ),
        );
      },
    );
  }
}
