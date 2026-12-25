import 'package:flutter_test/flutter_test.dart';
import 'package:hangman/core/app_config.dart';
import 'package:hangman/core/strings.dart';
import 'package:hangman/game/word_bank.dart';

/// Loads the files the way the installed app does. A folder missing from
/// pubspec.yaml fails here and not only on the customer's device.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  for (final code in AppConfig.languages.keys) {
    test('texts and words of $code are packed in the app', () async {
      final strings = await Strings.load(code);
      expect(strings.t('app_title'), isNot('app_title'));
      final bank = await WordBank.load(code);
      expect(bank.alphabet, isNotEmpty);
      for (final category in WordBank.categories) {
        expect(bank.pool(category), isNotEmpty, reason: '$code $category');
      }
    });
  }
}
