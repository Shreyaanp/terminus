// Shared types and abstract interface for AI providers.

class AiMessage {
  final String role; // 'system', 'user', 'assistant'
  final String content;

  const AiMessage({required this.role, required this.content});

  Map<String, dynamic> toJson() => {'role': role, 'content': content};

  factory AiMessage.fromJson(Map<String, dynamic> json) => AiMessage(
        role: json['role'] as String,
        content: json['content'] as String,
      );
}

/// Abstract provider contract.
abstract class AiProvider {
  String get id;
  String get displayName;

  /// Stream completion tokens for the given messages.
  Stream<String> streamCompletion({
    required List<AiMessage> messages,
    required String model,
  });

  /// List available models from this provider.
  Future<List<String>> listModels();

  /// Test whether the provider is reachable / key is valid.
  Future<bool> testConnection();
}

/// Which provider is active.
enum AiProviderType { claude, openai, gemini, ollama, onDeviceGemma }
