import 'dart:convert';

import 'package:http/http.dart' as http;

import '../config/app_config.dart';
import 'open_ai_service.dart';

/// Fetches live Google News headlines for a sport via SerpApi (`google_news_light`).
class NewsService {
  NewsService({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;

  Future<String> fetchGoogleNewsForSport(String sportName) async {
    final cleanSport = sportName.replaceAll(RegExp(r'[^a-zA-Z0-9 ]'), '').trim();
    final apiKey = AppConfig.serpApiKey;
    if (apiKey.isEmpty) {
      return '📰 Google News ($cleanSport):\n• SerpApi key not configured.';
    }

    final query = '$cleanSport news';
    final uri = Uri.https('serpapi.com', '/search.json', {
      'engine': 'google_news_light',
      'q': query,
      'api_key': apiKey,
    });

    try {
      final response = await _client.get(uri);
      if (response.statusCode < 200 || response.statusCode >= 300) {
        return '📰 Live Google News ($cleanSport):\n• Search service busy. Please try again.';
      }

      final json = jsonDecode(response.body) as Map<String, dynamic>;
      final newsResults = json['news_results'] as List<dynamic>?;
      if (newsResults == null || newsResults.isEmpty) {
        return '📰 Live Google News ($cleanSport):\n• No recent news articles found for $cleanSport.';
      }

      final article = newsResults.first as Map<String, dynamic>;
      final title = cleanMarkdown(article['title']?.toString() ?? '');
      final source = (article['source']?.toString() ?? 'Google News').trim();
      final date = (article['date']?.toString() ?? 'Recent').trim();

      return '📰 Live Google News ($cleanSport):\n\n• "$title"\n   — 📰 Source: $source ($date)';
    } catch (_) {
      return '📰 Google News ($cleanSport):\n• Unable to fetch live news feed. Please check internet connection.';
    }
  }
}
