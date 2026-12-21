import 'dart:async';
import 'dart:convert';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:http/http.dart' as http;

class GeminiMovieRecommendation {
  final String title;
  final String? year;

  const GeminiMovieRecommendation({
    required this.title,
    this.year,
  });
}

class GeminiSearchResult {
  final List<String> filters;
  final List<GeminiMovieRecommendation> recommendations;

  const GeminiSearchResult({
    required this.filters,
    required this.recommendations,
  });
}

class GeminiSearchException implements Exception {
  final String message;

  const GeminiSearchException(this.message);

  @override
  String toString() => message;
}

class GeminiSearchService {
  static String get _apiKey => (dotenv.env['GEMINI_API_KEY'] ?? '')
      .trim()
      .replaceAll('"', '')
      .replaceAll("'", '');
  static const String _model = 'gemini-3.5-flash-lite';
  static const Duration _timeout = Duration(seconds: 20);

  Future<GeminiSearchResult> discoverMovies(String userPrompt) async {
    final trimmedPrompt = userPrompt.trim();
    if (trimmedPrompt.isEmpty) {
      throw const GeminiSearchException('Please describe what you want to watch.');
    }

    if (_apiKey.isEmpty) {
      throw const GeminiSearchException(
        'Missing GEMINI_API_KEY in .env configuration.',
      );
    }

    final uri = Uri.parse(
      'https://generativelanguage.googleapis.com/v1beta/models/$_model:generateContent',
    );

    const systemPrompt = '''
You are a movie recommendation engine. Based on the user's mood, feelings, storyline hint, or similar-movie request:
1. Infer 2 to 4 short filter tags (such as genre, mood, era, or tone).
2. Recommend 6 to 8 real, well-known feature films that best match.

Return ONLY valid JSON matching this exact schema:
{
  "filters": ["Tag1", "Tag2"],
  "recommendations": [
    {"title": "Exact Movie Title", "year": "YYYY"}
  ]
}
''';

    final body = jsonEncode({
      'systemInstruction': {
        'parts': [
          {'text': systemPrompt},
        ],
      },
      'contents': [
        {
          'role': 'user',
          'parts': [
            {'text': trimmedPrompt},
          ],
        },
      ],
      'generationConfig': {
        'temperature': 0.6,
        'responseMimeType': 'application/json',
      },
    });

    try {
      final response = await http
          .post(
            uri,
            headers: {
              'Content-Type': 'application/json',
              'x-goog-api-key': _apiKey,
            },
            body: body,
          )
          .timeout(_timeout);

      if (response.statusCode == 429) {
        throw const GeminiSearchException(
          'AI rate limit reached. Please wait a moment and try again.',
        );
      }

      if (response.statusCode != 200) {
        String apiError = 'AI search failed (${response.statusCode}).';
        try {
          final Map<String, dynamic> errJson = jsonDecode(response.body);
          final msg = errJson['error']?['message']?.toString().trim();
          if (msg != null && msg.isNotEmpty) {
            apiError = 'AI search failed (${response.statusCode}): $msg';
          }
        } catch (_) {}
        throw GeminiSearchException(apiError);
      }

      final Map<String, dynamic> decoded = jsonDecode(response.body);
      final candidates = decoded['candidates'] as List<dynamic>?;
      if (candidates == null || candidates.isEmpty) {
        throw const GeminiSearchException('No recommendations returned.');
      }

      final content = candidates.first['content'] as Map<String, dynamic>?;
      final parts = content?['parts'] as List<dynamic>?;
      final rawText = parts?.first['text'] as String?;

      if (rawText == null || rawText.trim().isEmpty) {
        throw const GeminiSearchException('Empty AI response.');
      }

      final cleanJson = rawText
          .replaceAll(RegExp(r'^```json\s*'), '')
          .replaceAll(RegExp(r'^```\s*'), '')
          .replaceAll(RegExp(r'\s*```$'), '')
          .trim();

      final Map<String, dynamic> parsed = jsonDecode(cleanJson);

      final filters = (parsed['filters'] as List<dynamic>? ?? const [])
          .map((e) => e.toString().trim())
          .where((e) => e.isNotEmpty)
          .take(5)
          .toList();

      final recs = (parsed['recommendations'] as List<dynamic>? ?? const [])
          .whereType<Map<String, dynamic>>()
          .map(
            (item) => GeminiMovieRecommendation(
              title: (item['title'] ?? '').toString().trim(),
              year: item['year']?.toString().trim(),
            ),
          )
          .where((r) => r.title.isNotEmpty && r.title.length <= 120)
          .toList();

      if (recs.isEmpty) {
        throw const GeminiSearchException(
          'Could not find matching movies. Try describing it differently.',
        );
      }

      return GeminiSearchResult(filters: filters, recommendations: recs);
    } on GeminiSearchException {
      rethrow;
    } on TimeoutException {
      throw const GeminiSearchException(
        'AI request timed out. Check your connection and try again.',
      );
    } catch (_) {
      throw const GeminiSearchException(
        'Unable to run AI search right now. Check your connection.',
      );
    }
  }
}
