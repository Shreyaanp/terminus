import 'package:flutter/material.dart';
import '../services/ai_providers/ollama_provider.dart';
import '../theme/app_colors.dart';

class OllamaModelsScreen extends StatefulWidget {
  final String baseUrl;

  const OllamaModelsScreen({super.key, required this.baseUrl});

  @override
  State<OllamaModelsScreen> createState() => _OllamaModelsScreenState();
}

class _OllamaModelsScreenState extends State<OllamaModelsScreen> {
  late OllamaProvider _provider;
  List<String> _models = [];
  bool _loading = true;
  String? _error;
  String? _pullingModel;
  double _pullProgress = 0;

  @override
  void initState() {
    super.initState();
    _provider = OllamaProvider(baseUrl: widget.baseUrl);
    _loadModels();
  }

  Future<void> _loadModels() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final models = await _provider.listModels();
      setState(() {
        _models = models;
        _loading = false;
      });
    } catch (e) {
      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

  Future<void> _pullModel() async {
    final controller = TextEditingController();
    final model = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surface,
        title:
            const Text('Pull Model', style: TextStyle(color: Colors.white)),
        content: TextField(
          controller: controller,
          autofocus: true,
          style: const TextStyle(color: Colors.white),
          decoration: const InputDecoration(
            hintText: 'e.g. llama3.2:1b',
            hintStyle: TextStyle(color: AppColors.textMuted),
            enabledBorder: UnderlineInputBorder(
                borderSide: BorderSide(color: AppColors.border)),
            focusedBorder: UnderlineInputBorder(
                borderSide: BorderSide(color: AppColors.primary)),
          ),
          onSubmitted: (v) => Navigator.pop(ctx, v.trim()),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel')),
          TextButton(
              onPressed: () => Navigator.pop(ctx, controller.text.trim()),
              child: const Text('Pull',
                  style: TextStyle(color: AppColors.primary))),
        ],
      ),
    );

    if (model == null || model.isEmpty) return;

    setState(() {
      _pullingModel = model;
      _pullProgress = 0;
    });

    try {
      await for (final progress in _provider.pullModel(model)) {
        if (mounted) setState(() => _pullProgress = progress);
      }
      _loadModels();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text('Pull failed: $e'),
          backgroundColor: AppColors.error,
        ));
      }
    } finally {
      if (mounted) setState(() => _pullingModel = null);
    }
  }

  Future<void> _deleteModel(String name) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surface,
        title: const Text('Delete Model',
            style: TextStyle(color: Colors.white)),
        content: Text('Delete "$name"? This cannot be undone.',
            style: const TextStyle(color: AppColors.textSecondary)),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel')),
          TextButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Delete',
                  style: TextStyle(color: AppColors.error))),
        ],
      ),
    );
    if (confirmed != true) return;

    try {
      await _provider.deleteModel(name);
      _loadModels();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text('Delete failed: $e'),
          backgroundColor: AppColors.error,
        ));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.surface,
        title: const Text('Ollama Models',
            style: TextStyle(color: Colors.white)),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded, color: AppColors.textSecondary),
            onPressed: _loadModels,
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _pullingModel != null ? null : _pullModel,
        backgroundColor: AppColors.primary,
        child: const Icon(Icons.download_rounded),
      ),
      body: Column(
        children: [
          if (_pullingModel != null)
            Container(
              padding: const EdgeInsets.all(16),
              color: AppColors.surface,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Pulling $_pullingModel...',
                      style: const TextStyle(color: Colors.white)),
                  const SizedBox(height: 8),
                  LinearProgressIndicator(
                    value: _pullProgress,
                    backgroundColor: AppColors.border,
                    valueColor:
                        const AlwaysStoppedAnimation(AppColors.primary),
                  ),
                  const SizedBox(height: 4),
                  Text('${(_pullProgress * 100).toStringAsFixed(1)}%',
                      style: const TextStyle(
                          color: AppColors.textMuted, fontSize: 12)),
                ],
              ),
            ),
          Expanded(child: _buildBody()),
        ],
      ),
    );
  }

  Widget _buildBody() {
    if (_loading) {
      return const Center(
          child: CircularProgressIndicator(color: AppColors.primary));
    }
    if (_error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.error_rounded, color: AppColors.error, size: 48),
              const SizedBox(height: 16),
              Text(_error!,
                  style: const TextStyle(color: AppColors.textSecondary),
                  textAlign: TextAlign.center),
              const SizedBox(height: 16),
              ElevatedButton(
                  onPressed: _loadModels, child: const Text('Retry')),
            ],
          ),
        ),
      );
    }
    if (_models.isEmpty) {
      return const Center(
        child: Text('No models installed.\nTap + to pull one.',
            style: TextStyle(color: AppColors.textMuted),
            textAlign: TextAlign.center),
      );
    }
    return ListView.builder(
      padding: const EdgeInsets.all(12),
      itemCount: _models.length,
      itemBuilder: (ctx, i) {
        final model = _models[i];
        return Container(
          margin: const EdgeInsets.only(bottom: 8),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: AppColors.border),
          ),
          child: ListTile(
            leading: const Icon(Icons.smart_toy_rounded,
                color: AppColors.primary),
            title:
                Text(model, style: const TextStyle(color: Colors.white)),
            trailing: IconButton(
              icon: const Icon(Icons.delete_rounded,
                  color: AppColors.error, size: 20),
              onPressed: () => _deleteModel(model),
            ),
          ),
        );
      },
    );
  }
}
