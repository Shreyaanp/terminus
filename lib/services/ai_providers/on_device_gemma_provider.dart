import 'package:flutter/foundation.dart';
import 'package:flutter_gemma/flutter_gemma.dart';
import '../ai_service.dart';
import '../on_device_model_service.dart';

class OnDeviceGemmaProvider implements AiProvider {
  final String modelId;
  InferenceModel? _model;
  bool _loading = false;

  OnDeviceGemmaProvider({required this.modelId});

  @override
  String get id => 'onDeviceGemma';

  @override
  String get displayName => 'On-Device (Gemma)';

  Future<void> _ensureModelLoaded() async {
    if (_model != null) return;
    if (_loading) {
      while (_loading) {
        await Future.delayed(const Duration(milliseconds: 100));
      }
      return;
    }
    _loading = true;
    try {
      final info =
          OnDeviceModelService.catalog.firstWhere((m) => m.id == modelId);
      final filePath = await OnDeviceModelService.modelFilePath(info.fileName);

      // Install from local file
      await FlutterGemma.installModel(
        modelType: ModelType.gemmaIt,
      ).fromFile(filePath).install();

      // Load model with GPU acceleration
      _model = await FlutterGemma.getActiveModel(
        maxTokens: 2048,
        preferredBackend: PreferredBackend.gpu,
      );
    } finally {
      _loading = false;
    }
  }

  @override
  Stream<String> streamCompletion({
    required List<AiMessage> messages,
    required String model,
  }) async* {
    await _ensureModelLoaded();
    if (_model == null) throw Exception('Failed to load Gemma model');

    final session = await _model!.createSession(
      temperature: 0.7,
      topK: 40,
    );

    try {
      for (final msg in messages) {
        switch (msg.role) {
          case 'system':
            await session
                .addQueryChunk(Message.systemInfo(text: msg.content));
          case 'user':
            await session.addQueryChunk(
                Message.text(text: msg.content, isUser: true));
          case 'assistant':
            await session.addQueryChunk(
                Message.text(text: msg.content, isUser: false));
        }
      }

      await for (final token in session.getResponseAsync()) {
        if (token.isNotEmpty) yield token;
      }
    } finally {
      await session.close();
    }
  }

  @override
  Future<List<String>> listModels() async {
    final downloaded = await OnDeviceModelService.getDownloadedModelIds();
    return OnDeviceModelService.catalog
        .where((m) =>
            m.backend == OnDeviceBackend.gemma && downloaded.contains(m.id))
        .map((m) => m.id)
        .toList();
  }

  @override
  Future<bool> testConnection() async {
    try {
      await _ensureModelLoaded();
      return _model != null;
    } catch (e) {
      debugPrint('Gemma test failed: $e');
      return false;
    }
  }

  Future<void> dispose() async {
    await _model?.close();
    _model = null;
  }
}
