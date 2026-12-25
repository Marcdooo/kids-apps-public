import 'package:flutter_test/flutter_test.dart';
import 'package:tinytransit/core/app_controller.dart';
import 'package:tinytransit/core/settings_store.dart';
import 'package:tinytransit/core/strings.dart';

void main() {
  AppController make() =>
      AppController(store: SettingsStore.memory(), strings: Strings.empty());

  test('a new game starts with no best score and no games', () {
    final c = make();
    expect(c.best, 0);
    expect(c.games, 0);
  });

  test('finishing a game counts it and keeps the best score', () async {
    final c = make();
    expect(await c.finishGame(12), isTrue);
    expect(c.best, 12);
    expect(c.games, 1);

    expect(await c.finishGame(7), isFalse);
    expect(c.best, 12);
    expect(c.games, 2);

    expect(await c.finishGame(13), isTrue);
    expect(c.best, 13);
    expect(c.games, 3);
  });

  test('a score of zero is never a new best', () async {
    final c = make();
    expect(await c.finishGame(0), isFalse);
    expect(c.best, 0);
    expect(c.games, 1);
  });

  test('listeners hear about a finished game', () async {
    final c = make();
    var heard = 0;
    c.addListener(() => heard++);
    await c.finishGame(3);
    expect(heard, greaterThan(0));
  });
}
