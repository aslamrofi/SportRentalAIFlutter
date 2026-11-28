import 'dart:convert';

import 'package:http/http.dart' as http;

import '../config/app_config.dart';

/// Strips Markdown headings, bold, and italic markers for plain text cards.
String cleanMarkdown(String text) {
  return text
      .replaceAll(RegExp(r'##+\s*'), '')
      .replaceAllMapped(RegExp(r'\*\*(.*?)\*\*'), (m) => m.group(1) ?? '')
      .replaceAllMapped(RegExp(r'\*(.*?)\*'), (m) => m.group(1) ?? '')
      .trim();
}

/// Client for OpenAI `gpt-4o-mini` safety tips, venue advice, and coach chat.
class OpenAiService {
  OpenAiService({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;
  static final Uri _endpoint =
      Uri.parse('https://api.openai.com/v1/chat/completions');

  Future<String> fetchSafetyGuidelines(String sportName) async {
    final fallback =
        '🤖 Safety Guidelines ($sportName):\n• Warm up thoroughly before playing.\n• Wear proper non-marking sports shoes.';
    final apiKey = AppConfig.openAiApiKey;
    if (apiKey.isEmpty) return fallback;

    try {
      final content = await _sendCompletion([
        {
          'role': 'user',
          'content':
              'Give me 2 concise bullet points on essential court safety precautions and warm-up rules for $sportName.',
        },
      ]);
      if (content == null || content.isEmpty) {
        return '🤖 Safety Guidelines ($sportName):\n• Warm up properly before playing.\n• Follow court safety regulations.';
      }
      return '🤖 Safety & Warm-Up Guidelines ($sportName):\n${cleanMarkdown(content)}';
    } catch (_) {
      return fallback;
    }
  }

  Future<String> fetchVenueAdvice({
    required String sport,
    required String location,
    required String dateStr,
  }) async {
    final apiKey = AppConfig.openAiApiKey;
    if (apiKey.isEmpty) return '🤖 AI Advice: Have a great match!';

    try {
      final content = await _sendCompletion([
        {
          'role': 'user',
          'content':
              'I just booked $location for $sport on $dateStr. Give me a short 2-sentence encouraging tip on venue preparation.',
        },
      ]);
      if (content == null || content.isEmpty) {
        return '🤖 AI Advice: Have a great match!';
      }
      return '🤖 AI Advice: ${cleanMarkdown(content)}';
    } catch (_) {
      return '🤖 AI Advice: Have a great match!';
    }
  }

  Future<String> sendCoachChat(List<Map<String, String>> messages) async {
    final apiKey = AppConfig.openAiApiKey;
    if (apiKey.isEmpty) {
      throw const OpenAiException('OpenAI API key is not configured.');
    }

    final response = await _client.post(
      _endpoint,
      headers: {
        'Content-Type': 'application/json; charset=utf-8',
        'Authorization': 'Bearer $apiKey',
      },
      body: jsonEncode({
        'model': 'gpt-4o-mini',
        'messages': messages,
      }),
    );

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw OpenAiException('API request failed with code: ${response.statusCode}');
    }

    final decoded = jsonDecode(response.body) as Map<String, dynamic>;
    final choices = decoded['choices'] as List<dynamic>?;
    if (choices == null || choices.isEmpty) {
      throw const OpenAiException('Failed to parse response.');
    }
    final first = choices.first as Map<String, dynamic>;
    final message = first['message'] as Map<String, dynamic>?;
    final content = message?['content']?.toString().trim();
    if (content == null || content.isEmpty) {
      throw const OpenAiException('Failed to parse response.');
    }
    return content;
  }

  Future<String?> _sendCompletion(List<Map<String, String>> messages) async {
    final response = await _client.post(
      _endpoint,
      headers: {
        'Content-Type': 'application/json; charset=utf-8',
        'Authorization': 'Bearer ${AppConfig.openAiApiKey}',
      },
      body: jsonEncode({
        'model': 'gpt-4o-mini',
        'messages': messages,
      }),
    );

    if (response.statusCode < 200 || response.statusCode >= 300) {
      return null;
    }

    final decoded = jsonDecode(response.body) as Map<String, dynamic>;
    final choices = decoded['choices'] as List<dynamic>?;
    if (choices == null || choices.isEmpty) return null;
    final first = choices.first as Map<String, dynamic>;
    final message = first['message'] as Map<String, dynamic>?;
    return message?['content']?.toString().trim();
  }
}

class OpenAiException implements Exception {
  const OpenAiException(this.message);
  final String message;

  @override
  String toString() => message;
}
