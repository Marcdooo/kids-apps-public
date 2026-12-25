import 'package:flutter/material.dart';

import '../core/app_config.dart';
import '../core/app_controller.dart';
import 'store_links_section.dart';

/// How to play, display options, language and privacy.
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key, required this.controller});

  final AppController controller;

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
                SwitchListTile(
                  title: Text(strings.t('four_color')),
                  subtitle: Text(strings.t('four_color_hint')),
                  value: controller.fourColor,
                  onChanged: controller.setFourColor,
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
                StoreLinksSection(strings: strings, gate: false),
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
