import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

class ChatApiException implements Exception {
  const ChatApiException(this.message);

  final String message;

  @override
  String toString() => message;
}

class ChatApi {
  ChatApi({http.Client? client, String? baseUrl, String? apiKey})
    : _client = client ?? http.Client(),
      baseUrl = baseUrl ?? configuredBaseUrl,
      apiKey = apiKey ?? configuredApiKey;

  static const configuredBaseUrl = String.fromEnvironment('ABOT_API_BASE_URL');
  static const configuredApiKey = String.fromEnvironment(
    'ABOT_API_KEY',
    defaultValue: 'qna-st407',
  );
  static const _timeout = Duration(seconds: 15);

  final http.Client _client;
  final String baseUrl;
  final String apiKey;

  Future<String> sendMessage(String input) async {
    final configuredUrl = baseUrl.trim();
    if (configuredUrl.isEmpty) {
      throw const ChatApiException(
        'The API server is not configured. Set ABOT_API_BASE_URL to your '
        'server URL ending in /index.php and restart the app.',
      );
    }

    late final Uri endpoint;
    try {
      endpoint = Uri.parse(configuredUrl);
    } on FormatException {
      throw const ChatApiException('The configured API URL is invalid.');
    }
    if ((endpoint.scheme != 'https' && endpoint.scheme != 'http') ||
        endpoint.host.isEmpty) {
      throw const ChatApiException(
        'The API URL must be a complete http:// or https:// URL.',
      );
    }

    final uri = endpoint.replace(
      queryParameters: {
        ...endpoint.queryParameters,
        'key': apiKey,
        'input': input,
      },
    );

    late final http.Response response;
    try {
      response = await _client.get(uri).timeout(_timeout);
    } on TimeoutException {
      throw const ChatApiException(
        'The server took too long to respond. Please try again.',
      );
    } on Exception {
      throw const ChatApiException(
        'Could not reach the Abot server. Check your connection and server URL.',
      );
    }

    final payload = _decodeResponse(response.body);
    if (response.statusCode == 401) {
      throw const ChatApiException(
        'The API key was rejected. Check the configured Abot API key.',
      );
    }
    if (response.statusCode < 200 || response.statusCode >= 300) {
      final serverMessage = payload?['message'];
      if (response.statusCode >= 500) {
        throw ChatApiException(
          serverMessage is String && serverMessage.isNotEmpty
              ? 'Abot server error: $serverMessage'
              : 'The Abot server encountered an error. Please try again later.',
        );
      }
      throw ChatApiException(
        serverMessage is String && serverMessage.isNotEmpty
            ? serverMessage
            : 'The server rejected the request (${response.statusCode}).',
      );
    }

    if (payload == null) {
      throw const ChatApiException('The server returned an invalid response.');
    }
    if (payload['message'] != 'OK') {
      final serverMessage = payload['message'];
      throw ChatApiException(
        serverMessage is String && serverMessage.isNotEmpty
            ? serverMessage
            : 'The server could not process that message.',
      );
    }

    final answer = payload['response'];
    if (answer is! String || answer.trim().isEmpty) {
      throw const ChatApiException('Abot returned an empty response.');
    }
    return answer.trim();
  }

  Map<String, dynamic>? _decodeResponse(String body) {
    try {
      final decoded = jsonDecode(body);
      return decoded is Map<String, dynamic> ? decoded : null;
    } on FormatException {
      return null;
    }
  }

  void close() => _client.close();
}
