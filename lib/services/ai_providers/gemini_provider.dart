import 'dart:convert';
import 'package:http/http.dart' as http;
import '../ai_service.dart';

class GeminiProvider implements AiProvider {
  final String apiKey;

  GeminiProvider({required this.apiKey});

  @override
  String get id => 'gemini';

  @override
  String get displayName => 'Gemini (Google)';

  static const _baseUrl = 'https://generativelanguage.googleapis.com/v1beta';

  @override
  Stream<String> streamCompletion({
    required List<AiMessage> messages,
    required String model,
  }) async* {
    // Build Gemini request format
    String? systemInstruction;
    final contents = <Map<String, dynamic>>[];

    for (final msg in messages) {
      if (msg.role == 'system') {
        systemInstruction = msg.content;
      } else {
        contents.add({
          'role': msg.role == 'assistant' ? 'model' : 'user',
          'parts': [
            {'text': msg.content}
          ],
        });
      }
    }

    final body = <String, dynamic>{
      'contents': contents,
      if (systemInstruction != null)
        'system_instruction': {
          'parts': [
            {'text': systemInstruction}
          ]
        },
      'generationConfig': {'maxOutputTokens': 2048},
    };

    final url = '$_baseUrl/models/$model:streamGenerateContent?alt=sse&key=$apiKey';
    final request = http.Request('POST', Uri.parse(url))
      ..headers['Content-Type'] = 'application/json'
      ..body = jsonEncode(body);

    final response = await http.Client().send(request);

    if (response.statusCode != 200) {
      final errorBody = await response.stream.bytesToString();
      throw Exception('Gemini API error ${response.statusCode}: $errorBody');
    }

    // SSE stream
    final stream = response.stream
        .transform(utf8.decoder)
        .transform(const LineSplitter());

    await for (final line in stream) {
      if (!line.startsWith('data: ')) continue;
      final data = line.substring(6).trim();
      if (data.isEmpty || data == '[DONE]') continue;
      try {
        final json = jsonDecode(data) as Map<String, dynamic>;
        final candidates = json['candidates'] as List?;
        if (candidates == null || candidates.isEmpty) continue;
        final parts = (candidates[0] as Map<String, dynamic>)['content']
            ?['parts'] as List?;
        if (parts == null || parts.isEmpty) continue;
        final text = (parts[0] as Map<String, dynamic>)['text'] as String?;
        if (text != null) yield text;
      } catch (_) {
        // skip malformed SSE chunks
      }
    }
  }

  @override
  Future<List<String>> listModels() async {
    try {
      final response =
          await http.get(Uri.parse('$_baseUrl/models?key=$apiKey'));
      if (response.statusCode != 200) throw Exception('Failed');
      final json = jsonDecode(response.body) as Map<String, dynamic>;
      final models = (json['models'] as List)
          .map((m) => (m as Map<String, dynamic>)['name'] as String)
          .where((n) =>
              n.contains('gemini') && n.contains('generateContent'))
          .map((n) => n.replaceFirst('models/', ''))
          .toList();
      return models.isEmpty
          ? ['gemini-2.0-flash', 'gemini-2.5-flash']
          : models;
    } catch (_) {
      return ['gemini-2.0-flash', 'gemini-2.5-flash'];
    }
  }

  @override
  Future<bool> testConnection() async {
    try {
      final response = await http
          .get(Uri.parse('$_baseUrl/models?key=$apiKey'));
      return response.statusCode == 200;
    } catch (_) {
      return false;
    }
  }
}
