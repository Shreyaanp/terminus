import 'package:ollama_dart/ollama_dart.dart';
import '../ai_service.dart';

class OllamaProvider implements AiProvider {
  final String baseUrl;

  OllamaProvider({required this.baseUrl});

  @override
  String get id => 'ollama';

  @override
  String get displayName => 'Ollama (Local)';

  OllamaClient _client() => OllamaClient(baseUrl: baseUrl);

  @override
  Stream<String> streamCompletion({
    required List<AiMessage> messages,
    required String model,
  }) async* {
    final client = _client();
    final stream = client.generateChatCompletionStream(
      request: GenerateChatCompletionRequest(
        model: model,
        messages: messages.map((m) {
          final role = switch (m.role) {
            'system' => MessageRole.system,
            'assistant' => MessageRole.assistant,
            _ => MessageRole.user,
          };
          return Message(role: role, content: m.content);
        }).toList(),
      ),
    );

    await for (final event in stream) {
      final content = event.message.content;
      if (content.isNotEmpty) yield content;
    }
  }

  @override
  Future<List<String>> listModels() async {
    final client = _client();
    final response = await client.listModels();
    return response.models
            ?.map((m) => m.model ?? '')
            .where((m) => m.isNotEmpty)
            .toList() ??
        [];
  }

  @override
  Future<bool> testConnection() async {
    try {
      final client = _client();
      await client.listModels();
      return true;
    } catch (_) {
      return false;
    }
  }

  /// Pull a model from Ollama registry.
  Stream<double> pullModel(String name) async* {
    final client = _client();
    final stream = client.pullModelStream(
      request: PullModelRequest(model: name),
    );
    await for (final event in stream) {
      final total = event.total;
      final completed = event.completed;
      if (total != null && total > 0 && completed != null) {
        yield completed / total;
      }
    }
  }

  /// Delete a model.
  Future<void> deleteModel(String name) async {
    final client = _client();
    await client.deleteModel(request: DeleteModelRequest(model: name));
  }
}
