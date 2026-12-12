import 'dart:convert';

import 'package:chatbot/services/chat_api.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  test('sends encoded GET query and returns the API response field', () async {
    final client = MockClient((request) async {
      expect(request.method, 'GET');
      expect(request.url.path, '/abot/index.php');
      expect(request.url.queryParameters, {
        'key': 'qna-st407',
        'input': 'halo & apa kabar?',
      });
      return http.Response(
        jsonEncode({'message': 'OK', 'response': 'Hai!'}),
        200,
      );
    });
    final api = ChatApi(
      client: client,
      baseUrl: 'https://chat.example/abot/index.php',
    );
    addTearDown(api.close);

    expect(await api.sendMessage('halo & apa kabar?'), 'Hai!');
  });

  test(
    'reports an invalid API key from the server status and message',
    () async {
      final client = MockClient(
        (_) async => http.Response(
          jsonEncode({'message': 'API Key is not valid.'}),
          401,
        ),
      );
      final api = ChatApi(
        client: client,
        baseUrl: 'https://chat.example/abot/index.php',
      );
      addTearDown(api.close);

      await expectLater(
        api.sendMessage('halo'),
        throwsA(
          isA<ChatApiException>().having(
            (error) => error.message,
            'message',
            contains('API key was rejected'),
          ),
        ),
      );
    },
  );
}
