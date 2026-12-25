import 'dart:math';

import 'package:crazyeights/core/rate_prompt.dart';
import 'package:crazyeights/core/store_links.dart';
import 'package:crazyeights/core/strings.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  final calls = <Map<Object?, Object?>>[];

  setUp(() {
    calls.clear();
    SharedPreferences.setMockInitialValues({});
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(StoreLinks.channel, (call) async {
      calls.add(Map<Object?, Object?>.from(call.arguments as Map));
      return true;
    });
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(StoreLinks.channel, null);
  });

  test('rules: first question after 3 happy sessions, second 10 sessions later, then never', () {
    bool ask(int s, int a, {bool done = false, int last = 0}) =>
        RateRules.shouldAsk(sessions: s, asks: a, done: done, lastAskAt: last);
    expect(ask(2, 0), isFalse);
    expect(ask(3, 0), isTrue);
    expect(ask(12, 1, last: 3), isFalse);
    expect(ask(13, 1, last: 3), isTrue);
    expect(ask(200, 2, last: 13), isFalse);
    expect(ask(50, 0, done: true), isFalse);
    expect(RateRules.shouldAsk(sessions: 50, asks: 0, done: false, lastAskAt: 0, happy: false), isFalse);
  });

  Widget host(Strings strings, {bool gate = false}) => MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: ElevatedButton(
                key: const ValueKey('session'),
                onPressed: () => RatePrompt.afterSession(context, strings, gate: gate, random: Random(3)),
                child: const Text('session'),
              ),
            ),
          ),
        ),
      );

  Future<void> sessions(WidgetTester tester, int n) async {
    for (var i = 0; i < n; i++) {
      await tester.tap(find.byKey(const ValueKey('session')));
      await tester.pumpAndSettle();
    }
  }

  testWidgets('nothing before the third session, then the question appears', (tester) async {
    await tester.pumpWidget(host(Strings.empty()));
    await sessions(tester, 2);
    expect(find.text('rate_title'), findsNothing);
    await sessions(tester, 1);
    expect(find.text('rate_title'), findsOneWidget);
    expect(find.text('rate_text'), findsOneWidget);
  });

  testWidgets('Later asks once more after 10 sessions, then never again', (tester) async {
    await tester.pumpWidget(host(Strings.empty()));
    await sessions(tester, 3);
    await tester.tap(find.byKey(const ValueKey('rate-later')));
    await tester.pumpAndSettle();
    await sessions(tester, 9);
    expect(find.text('rate_title'), findsNothing);
    await sessions(tester, 1);
    expect(find.text('rate_title'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('rate-later')));
    await tester.pumpAndSettle();
    await sessions(tester, 60);
    expect(find.text('rate_title'), findsNothing);
    expect(calls, isEmpty);
  });

  testWidgets('a lost game never asks; the next win does', (tester) async {
    var happy = false;
    await tester.pumpWidget(MaterialApp(
      home: Builder(
        builder: (context) => Scaffold(
          body: ElevatedButton(
            key: const ValueKey('session'),
            onPressed: () => RatePrompt.afterSession(context, Strings.empty(), happy: happy),
            child: const Text('session'),
          ),
        ),
      ),
    ));
    await sessions(tester, 6);
    expect(find.text('rate_title'), findsNothing);
    happy = true;
    await sessions(tester, 1);
    expect(find.text('rate_title'), findsOneWidget);
  });

  testWidgets('No thanks stops it for good', (tester) async {
    await tester.pumpWidget(host(Strings.empty()));
    await sessions(tester, 3);
    await tester.tap(find.byKey(const ValueKey('rate-no')));
    await tester.pumpAndSettle();
    await sessions(tester, 60);
    expect(find.text('rate_title'), findsNothing);
    expect(calls, isEmpty);
  });

  testWidgets('Rate opens this app\'s store page and stops it', (tester) async {
    await tester.pumpWidget(host(Strings.empty()));
    await sessions(tester, 3);
    await tester.tap(find.byKey(const ValueKey('rate-yes')));
    await tester.pumpAndSettle();
    expect(calls, [{'package': StoreLinks.package, 'all': false}]);
    await sessions(tester, 60);
    expect(find.text('rate_title'), findsNothing);
  });

  testWidgets('with the grown-up check a wrong answer opens nothing, the right one opens the store', (tester) async {
    await tester.pumpWidget(host(Strings.empty(), gate: true));
    await sessions(tester, 3);
    expect(find.text('rate_text_gate'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('rate-yes')));
    await tester.pumpAndSettle();
    final wrong = find.byWidgetPredicate((w) =>
        w.key is ValueKey && (w.key! as ValueKey).value.toString().startsWith('gate-wrong'));
    await tester.tap(wrong.first);
    await tester.pumpAndSettle();
    expect(calls, isEmpty);
    // asked once; the second question comes 10 sessions later
    await sessions(tester, 10);
    await tester.tap(find.byKey(const ValueKey('rate-yes')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('gate-right')));
    await tester.pumpAndSettle();
    expect(calls, [{'package': StoreLinks.package, 'all': false}]);
  });

  testWidgets('RateAsker counts one session after its pause', (tester) async {
    await tester.pumpWidget(MaterialApp(
      home: RateAsker(
        strings: Strings.empty(),
        delay: const Duration(milliseconds: 100),
        child: const Scaffold(body: Text('result')),
      ),
    ));
    await tester.pump(const Duration(milliseconds: 200));
    await tester.pumpAndSettle();
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getInt('rate_sessions'), 1);
    expect(find.text('rate_title'), findsNothing);
  });

  testWidgets('a store that cannot be opened keeps the question possible', (tester) async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(StoreLinks.channel, (call) async => false);
    await tester.pumpWidget(host(Strings.empty()));
    await sessions(tester, 3);
    await tester.tap(find.byKey(const ValueKey('rate-yes')));
    await tester.pumpAndSettle();
    await sessions(tester, 10);
    expect(find.text('rate_title'), findsOneWidget);
  });
}
