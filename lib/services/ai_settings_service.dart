import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'ai_service.dart';
import 'ai_providers/claude_provider.dart';
import 'ai_providers/openai_provider.dart';
import 'ai_providers/gemini_provider.dart';
import 'ai_providers/ollama_provider.dart';
import 'ai_providers/on_device_gemma_provider.dart';
import 'on_device_model_service.dart';

class AiSettingsService {
  AiSettingsService._();

  static const _storage = FlutterSecureStorage();
  static const _providerKey = 'ai_provider';
  static const _modelKey = 'ai_model';
  static const _ollamaUrlKey = 'ai_ollama_url';

  static String _apiKeyKey(String providerId) => 'ai_apikey_$providerId';

  // ── Provider selection ──

  static Future<AiProviderType?> getActiveProvider() async {
    final prefs = await SharedPreferences.getInstance();
    final name = prefs.getString(_providerKey);
    if (name == null) return null;
    return AiProviderType.values.where((e) => e.name == name).firstOrNull;
  }

  static Future<void> setActiveProvider(AiProviderType type) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_providerKey, type.name);
  }

  // ── Model selection ──

  static Future<String?> getModel() async {
    final type = await getActiveProvider();
    // On-device Gemma doesn't use the generic model field —
    // return the active Gemma model ID instead.
    if (type == AiProviderType.onDeviceGemma) {
      return OnDeviceModelService.getActiveGemmaModelId();
    }
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_modelKey);
  }

  static Future<void> setModel(String model) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_modelKey, model);
  }

  // ── API keys (secure) ──

  static Future<String?> getApiKey(String providerId) async {
    return _storage.read(key: _apiKeyKey(providerId));
  }

  static Future<void> setApiKey(String providerId, String key) async {
    await _storage.write(key: _apiKeyKey(providerId), value: key);
  }

  static Future<void> deleteApiKey(String providerId) async {
    await _storage.delete(key: _apiKeyKey(providerId));
  }

  // ── Ollama URL ──

  static Future<String> getOllamaUrl() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_ollamaUrlKey) ?? 'http://localhost:11434';
  }

  static Future<void> setOllamaUrl(String url) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_ollamaUrlKey, url);
  }

  // ── Build active provider ──

  static Future<AiProvider?> buildActiveProvider() async {
    final type = await getActiveProvider();
    if (type == null) return null;

    switch (type) {
      case AiProviderType.claude:
        final key = await getApiKey('claude');
        if (key == null || key.isEmpty) return null;
        return ClaudeProvider(apiKey: key);
      case AiProviderType.openai:
        final key = await getApiKey('openai');
        if (key == null || key.isEmpty) return null;
        return OpenAiProvider(apiKey: key);
      case AiProviderType.gemini:
        final key = await getApiKey('gemini');
        if (key == null || key.isEmpty) return null;
        return GeminiProvider(apiKey: key);
      case AiProviderType.ollama:
        final url = await getOllamaUrl();
        return OllamaProvider(baseUrl: url);
      case AiProviderType.onDeviceGemma:
        final modelId = await OnDeviceModelService.getActiveGemmaModelId();
        if (modelId == null) return null;
        final downloaded =
            await OnDeviceModelService.isModelDownloaded(modelId);
        if (!downloaded) return null;
        return OnDeviceGemmaProvider(modelId: modelId);
    }
  }
}
