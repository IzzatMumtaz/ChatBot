// This is a basic Flutter widget test.
//
// To perform an interaction with a widget in your test, use the WidgetTester
// utility in the flutter_test package. For example, you can send tap and scroll
// gestures. You can also use WidgetTester to find child widgets in the widget
// tree, read text, and verify that the values of widget properties are correct.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/testing.dart';
import 'package:http/http.dart' as http;

import 'package:chatbot/screens/chat_screen.dart';
import 'package:chatbot/services/chat_api.dart';

void main() {
  testWidgets('sends a message and displays the API response', (tester) async {
    final api = ChatApi(
      baseUrl: 'https://chat.example/abot/index.php',
      client: MockClient(
        (_) async => http.Response('{"message":"OK","response":"Hai!"}', 200),
      ),
    );
    await tester.pumpWidget(
      MaterialApp(
        home: ChatScreen(api: api, quickQuestions: const ['halo apa kabar']),
      ),
    );

    expect(find.text('Abot Chat'), findsOneWidget);
    expect(find.text("Hello! I'm Abot."), findsOneWidget);
    expect(find.text('How can I help you today?'), findsOneWidget);
    expect(
      tester.getCenter(find.byTooltip('Quick chat')).dy,
      lessThan(tester.getCenter(find.byTooltip('Send message')).dy),
    );
    expect(
      tester
          .widget<IconButton>(
            find.ancestor(
              of: find.byIcon(Icons.arrow_upward_rounded),
              matching: find.byType(IconButton),
            ),
          )
          .onPressed,
      isNull,
    );

    await tester.enterText(find.byType(TextField), 'halo');
    await tester.pump();
    expect(
      tester
          .widget<IconButton>(
            find.ancestor(
              of: find.byIcon(Icons.arrow_upward_rounded),
              matching: find.byType(IconButton),
            ),
          )
          .onPressed,
      isNotNull,
    );
    await tester.testTextInput.receiveAction(TextInputAction.send);
    await tester.pump();
    await tester.pumpAndSettle();

    expect(find.text('halo'), findsOneWidget);
    expect(find.text('Online'), findsOneWidget);
    expect(find.text('Hai!'), findsOneWidget);
  });

  testWidgets('quick chat lists data.json inputs and sends a selection', (
    tester,
  ) async {
    final api = ChatApi(
      baseUrl: 'https://chat.example/abot/index.php',
      client: MockClient(
        (_) async =>
            http.Response('{"message":"OK","response":"Kabar baik."}', 200),
      ),
    );
    await tester.pumpWidget(MaterialApp(home: ChatScreen(api: api)));

    await tester.tap(find.byTooltip('Quick chat'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));

    final listFinder = find.byKey(const ValueKey('quick-chat-list'));
    final scrollableFinder = find.descendant(
      of: listFinder,
      matching: find.byType(Scrollable),
    );
    expect(listFinder, findsOneWidget);
    expect(find.text('halo apa kabar'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('rekomendasi tool untuk vibe coding'),
      240,
      scrollable: scrollableFinder,
    );
    expect(find.text('rekomendasi tool untuk vibe coding'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('halo apa kabar'),
      -240,
      scrollable: scrollableFinder,
    );
    await tester.tap(find.text('halo apa kabar'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));

    expect(find.text('halo apa kabar'), findsOneWidget);
    expect(find.text('Kabar baik.'), findsOneWidget);
  });
}
