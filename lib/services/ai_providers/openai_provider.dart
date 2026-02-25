import 'package:openai_dart/openai_dart.dart';
import '../ai_service.dart';

class OpenAiProvider implements AiProvider {
  final String apiKey;

  OpenAiProvider({required this.apiKey});

  @override
  String get id => 'openai';

  @override
  String get displayName => 'OpenAI';

  @override
  Stream<String> streamCompletion({
    required List<AiMessage> messages,
    required String model,
  }) async* {
    final client = OpenAIClient(apiKey: apiKey);
    try {
      final chatMessages = messages.map((m) {
        switch (m.role) {
          case 'system':
            return ChatCompletionMessage.system(content: m.content);
          case 'assistant':
            return ChatCompletionMessage.assistant(content: m.content);
          default:
            return ChatCompletionMessage.user(
              content: ChatCompletionUserMessageContent.string(m.content),
            );
        }
      }).toList();

      final stream = client.createChatCompletionStream(
        request: CreateChatCompletionRequest(
          model: ChatCompletionModel.modelId(model),
          messages: chatMessages,
        ),
      );

      await for (final event in stream) {
        final choice = event.choices?.firstOrNull;
        if (choice != null) {
          final content = choice.delta?.content;
          if (content != null) yield content;
        }
      }
    } finally {
      client.endSession();
    }
  }

  @override
  Future<List<String>> listModels() async {
    final client = OpenAIClient(apiKey: apiKey);
    try {
      final response = await client.listModels();
      final models = response.data
          .where((m) => m.id.startsWith('gpt-'))
          .map((m) => m.id)
          .toList()
        ..sort();
      return models.isEmpty
          ? ['gpt-4o-mini', 'gpt-4o', 'gpt-4.1-mini']
          : models;
    } catch (_) {
      return ['gpt-4o-mini', 'gpt-4o', 'gpt-4.1-mini'];
    } finally {
      client.endSession();
    }
  }

  @override
  Future<bool> testConnection() async {
    final client = OpenAIClient(apiKey: apiKey);
    try {
      await client.listModels();
      return true;
    } catch (_) {
      return false;
    } finally {
      client.endSession();
    }
  }
}
