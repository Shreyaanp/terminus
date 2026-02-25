import 'dart:io';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

enum OnDeviceBackend { gemma }

class OnDeviceModelInfo {
  final String id;
  final String displayName;
  final String downloadUrl;
  final String fileName;
  final int fileSizeBytes;
  final OnDeviceBackend backend;
  final bool requiresAuth;

  const OnDeviceModelInfo({
    required this.id,
    required this.displayName,
    required this.downloadUrl,
    required this.fileName,
    required this.fileSizeBytes,
    required this.backend,
    this.requiresAuth = false,
  });

  String get fileSizeDisplay {
    if (fileSizeBytes >= 1024 * 1024 * 1024) {
      return '${(fileSizeBytes / (1024 * 1024 * 1024)).toStringAsFixed(1)} GB';
    }
    return '${(fileSizeBytes / (1024 * 1024)).toStringAsFixed(0)} MB';
  }
}

class OnDeviceModelService {
  OnDeviceModelService._();

  static const _storage = FlutterSecureStorage();
  static const _downloadedKey = 'on_device_downloaded_models';
  static const _activeGemmaKey = 'on_device_gemma_active';
  static const _hfTokenKey = 'hf_token';

  // ── Model Catalog ──

  static const List<OnDeviceModelInfo> catalog = [
    // flutter_gemma models (MediaPipe .task format)
    // Gemma models are gated — need HF token + Gemma license accepted
    OnDeviceModelInfo(
      id: 'gemma-3-1b-it',
      displayName: 'Gemma 3 1B IT (int4)',
      downloadUrl:
          'https://huggingface.co/litert-community/Gemma3-1B-IT/resolve/main/gemma3-1b-it-int4.task',
      fileName: 'gemma3-1b-it-int4.task',
      fileSizeBytes: 555000000,
      backend: OnDeviceBackend.gemma,
      requiresAuth: true,
    ),
    OnDeviceModelInfo(
      id: 'gemma-3-270m-it',
      displayName: 'Gemma 3 270M IT (q8)',
      downloadUrl:
          'https://huggingface.co/litert-community/gemma-3-270m-it/resolve/main/gemma3-270m-it-q8.task',
      fileName: 'gemma3-270m-it-q8.task',
      fileSizeBytes: 304000000,
      backend: OnDeviceBackend.gemma,
      requiresAuth: true,
    ),
  ];

  // ── HuggingFace Token ──

  static Future<String?> getHfToken() async {
    return _storage.read(key: _hfTokenKey);
  }

  static Future<void> setHfToken(String token) async {
    await _storage.write(key: _hfTokenKey, value: token.trim());
  }

  static Future<void> deleteHfToken() async {
    await _storage.delete(key: _hfTokenKey);
  }

  // ── Storage paths ──

  static Future<Directory> get modelsDir async {
    final appDir = await getApplicationDocumentsDirectory();
    final dir = Directory('${appDir.path}/on_device_models');
    if (!await dir.exists()) await dir.create(recursive: true);
    return dir;
  }

  static Future<String> modelFilePath(String fileName) async {
    final dir = await modelsDir;
    return '${dir.path}/$fileName';
  }

  // ── Downloaded model tracking ──

  static Future<Set<String>> getDownloadedModelIds() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_downloadedKey) ?? '';
    if (raw.isEmpty) return {};
    return raw.split(',').toSet();
  }

  static Future<void> _saveDownloadedIds(Set<String> ids) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_downloadedKey, ids.join(','));
  }

  static Future<void> markModelDownloaded(String modelId) async {
    final ids = await getDownloadedModelIds();
    ids.add(modelId);
    await _saveDownloadedIds(ids);
  }

  static Future<bool> isModelDownloaded(String modelId) async {
    final ids = await getDownloadedModelIds();
    if (!ids.contains(modelId)) return false;
    final info = catalog.where((m) => m.id == modelId).firstOrNull;
    if (info == null) return false;
    final path = await modelFilePath(info.fileName);
    return File(path).existsSync();
  }

  // ── Active model selection ──

  static Future<String?> getActiveGemmaModelId() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_activeGemmaKey);
  }

  static Future<void> setActiveGemmaModelId(String modelId) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_activeGemmaKey, modelId);
  }

  // ── Download with progress ──

  static Stream<double> downloadModel(OnDeviceModelInfo model) async* {
    final path = await modelFilePath(model.fileName);
    final file = File(path);

    if (await file.exists()) {
      yield 1.0;
      await markModelDownloaded(model.id);
      return;
    }

    String? authHeader;
    if (model.requiresAuth) {
      final token = await getHfToken();
      if (token == null || token.isEmpty) {
        throw Exception(
            'HuggingFace token required. Go to AI Settings → '
            'HuggingFace Token and enter your token. '
            'Get one at huggingface.co/settings/tokens');
      }
      authHeader = 'Bearer $token';
    }

    final client = http.Client();
    try {
      // HuggingFace returns 302 redirects to CDN for large files.
      // Handle redirects manually to avoid issues with streamed responses.
      final request = http.Request('GET', Uri.parse(model.downloadUrl));
      request.followRedirects = false;
      if (authHeader != null) {
        request.headers['Authorization'] = authHeader;
      }

      var response = await client.send(request);

      // Follow redirects manually (HuggingFace → CDN)
      int redirectCount = 0;
      while ((response.statusCode == 301 ||
              response.statusCode == 302 ||
              response.statusCode == 307) &&
          redirectCount < 5) {
        final location = response.headers['location'];
        if (location == null) break;

        // Drain the redirect response body
        await response.stream.drain<void>();

        final redirectUri = Uri.parse(location);
        final redirectRequest = http.Request('GET', redirectUri);
        // Don't send auth header to CDN (different domain)
        redirectRequest.followRedirects = false;
        response = await client.send(redirectRequest);
        redirectCount++;
      }

      if (response.statusCode == 401 || response.statusCode == 403) {
        await response.stream.drain<void>();
        throw Exception(
            'Access denied (${response.statusCode}). '
            'Make sure you have:\n'
            '1. A valid HuggingFace token\n'
            '2. Accepted the Gemma license at huggingface.co');
      }

      if (response.statusCode != 200) {
        await response.stream.drain<void>();
        throw Exception('Download failed: HTTP ${response.statusCode}');
      }

      final totalBytes = response.contentLength ?? model.fileSizeBytes;
      int receivedBytes = 0;

      final sink = file.openWrite();
      try {
        await for (final chunk in response.stream) {
          sink.add(chunk);
          receivedBytes += chunk.length;
          yield totalBytes > 0 ? receivedBytes / totalBytes : 0.0;
        }
        await sink.flush();
      } catch (e) {
        await sink.close();
        if (await file.exists()) await file.delete();
        rethrow;
      }
      await sink.close();

      await markModelDownloaded(model.id);
    } finally {
      client.close();
    }
  }

  // ── Import model from a local file (e.g. Downloads folder) ──

  static Future<void> importModelFromFile(
      OnDeviceModelInfo model, String sourcePath) async {
    final destPath = await modelFilePath(model.fileName);
    final destFile = File(destPath);
    final sourceFile = File(sourcePath);

    if (!await sourceFile.exists()) {
      throw Exception('Source file not found: $sourcePath');
    }

    // Copy to models directory
    await sourceFile.copy(destFile.path);
    await markModelDownloaded(model.id);
  }

  // ── Delete model ──

  static Future<void> deleteModel(String modelId) async {
    final info = catalog.where((m) => m.id == modelId).firstOrNull;
    if (info == null) return;
    final path = await modelFilePath(info.fileName);
    final file = File(path);
    if (await file.exists()) await file.delete();

    final ids = await getDownloadedModelIds();
    ids.remove(modelId);
    await _saveDownloadedIds(ids);

    final prefs = await SharedPreferences.getInstance();
    if (await getActiveGemmaModelId() == modelId) {
      await prefs.remove(_activeGemmaKey);
    }
  }
}
