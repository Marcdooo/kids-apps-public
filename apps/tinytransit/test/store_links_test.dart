import 'dart:math';

import 'package:tinytransit/core/store_links.dart';
import 'package:tinytransit/core/strings.dart';
import 'package:tinytransit/ui/store_links_section.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final calls = <Map<Object?, Object?>>[];
  var answer = true;

  setUp(() {
    calls.clear();
    answer = true;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(StoreLinks.channel, (call) async {
      expect(call.method, 'open');
      calls.add(Map<Object?, Object?>.from(call.arguments as Map));
      return answer;
    });
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(StoreLinks.channel, null);
  });

  test('the two links ask for the right Appstore page', () async {
    expect(await StoreLinks.openMoreApps(), isTrue);
    expect(await StoreLinks.openRate(), isTrue);
    expect(calls, [
      {'package': StoreLinks.package, 'all': true},
      {'package': StoreLinks.package, 'all': false},
    ]);
    expect(StoreLinks.package, 'com.marcdooo.tinytransit');
  });

  test('a failing channel gives false, never an exception', () async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(StoreLinks.channel, (call) async {
      throw PlatformException(code: 'boom');
    });
    expect(await StoreLinks.openMoreApps(), isFalse);
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(StoreLinks.channel, null);
    expect(await StoreLinks.openRate(), isFalse);
  });

  Widget host({required bool gate}) => MaterialApp(
        home: Scaffold(
          body: ListView(children: [
            StoreLinksSection(strings: Strings.empty(), gate: gate, random: Random(3)),
          ]),
        ),
      );

  testWidgets('without the grown-up check the buttons open at once', (tester) async {
    await tester.pumpWidget(host(gate: false));
    await tester.tap(find.byKey(const ValueKey('store-more')));
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('store-rate')));
    await tester.pump();
    expect(calls.map((c) => c['all']), [true, false]);
  });

  testWidgets('a store that cannot be opened shows a message', (tester) async {
    answer = false;
    await tester.pumpWidget(host(gate: false));
    await tester.tap(find.byKey(const ValueKey('store-more')));
    await tester.pump();
    await tester.pump();
    expect(find.text('store_error'), findsOneWidget);
  });

  testWidgets('with the check a wrong answer or Cancel opens nothing', (tester) async {
    await tester.pumpWidget(host(gate: true));
    await tester.tap(find.byKey(const ValueKey('store-more')));
    await tester.pumpAndSettle();
    expect(find.text('gate_title'), findsOneWidget);
    expect(find.byKey(const ValueKey('gate-right')), findsOneWidget);
    final wrong = find.byWidgetPredicate((w) =>
        w.key is ValueKey && (w.key! as ValueKey).value.toString().startsWith('gate-wrong'));
    expect(wrong, findsNWidgets(2));
    await tester.tap(wrong.first);
    await tester.pumpAndSettle();
    expect(calls, isEmpty);

    await tester.tap(find.byKey(const ValueKey('store-rate')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('gate-cancel')));
    await tester.pumpAndSettle();
    expect(calls, isEmpty);
  });

  testWidgets('with the check the right answer opens the store', (tester) async {
    await tester.pumpWidget(host(gate: true));
    await tester.tap(find.byKey(const ValueKey('store-more')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('gate-right')));
    await tester.pumpAndSettle();
    expect(calls, [{'package': 'com.marcdooo.tinytransit', 'all': true}]);
  });
}
