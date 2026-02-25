import 'package:anthropic_sdk_dart/anthropic_sdk_dart.dart';
import '../ai_service.dart';

class ClaudeProvider implements AiProvider {
  final String apiKey;

  ClaudeProvider({required this.apiKey});

  @override
  String get id => 'claude';

  @override
  String get displayName => 'Claude (Anthropic)';

  @override
  Stream<String> streamCompletion({
    required List<AiMessage> messages,
    required String model,
  }) async* {
    final client = AnthropicClient(apiKey: apiKey);
    try {
      String? systemPrompt;
      final conversationMessages = <Message>[];
      for (final msg in messages) {
        if (msg.role == 'system') {
          systemPrompt = msg.content;
        } else {
          conversationMessages.add(Message(
            role: msg.role == 'user' ? MessageRole.user : MessageRole.assistant,
            content: MessageContent.text(msg.content),
          ));
        }
      }

      final stream = client.createMessageStream(
        request: CreateMessageRequest(
          model: Model.modelId(model),
          maxTokens: 2048,
          system: systemPrompt != null
              ? CreateMessageRequestSystem.text(systemPrompt)
              : null,
          messages: conversationMessages,
        ),
      );

      await for (final event in stream) {
        // Use map to extract text deltas from content block delta events
        String? text;
        event.map(
          messageStart: (_) {},
          messageDelta: (_) {},
          messageStop: (_) {},
          contentBlockStart: (_) {},
          contentBlockDelta: (e) {
            e.delta.map(
              textDelta: (d) => text = d.text,
              inputJsonDelta: (_) {},
            );
          },
          contentBlockStop: (_) {},
          ping: (_) {},
          error: (_) {},
        );
        if (text != null) yield text!;
      }
    } finally {
      client.endSession();
    }
  }

  @override
  Future<List<String>> listModels() async {
    return [
      'claude-sonnet-4-20250514',
      'claude-haiku-4-20250414',
    ];
  }

  @override
  Future<bool> testConnection() async {
    final client = AnthropicClient(apiKey: apiKey);
    try {
      await client.createMessage(
        request: CreateMessageRequest(
          model: Model.modelId('claude-haiku-4-20250414'),
          maxTokens: 10,
          messages: [
            Message(
              role: MessageRole.user,
              content: MessageContent.text('Hi'),
            ),
          ],
        ),
      );
      return true;
    } catch (_) {
      return false;
    } finally {
      client.endSession();
    }
  }
}
