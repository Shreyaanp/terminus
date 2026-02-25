import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import '../services/on_device_model_service.dart';
import '../theme/app_colors.dart';

class OnDeviceModelsScreen extends StatefulWidget {
  final OnDeviceBackend backend;

  const OnDeviceModelsScreen({super.key, required this.backend});

  @override
  State<OnDeviceModelsScreen> createState() => _OnDeviceModelsScreenState();
}

class _OnDeviceModelsScreenState extends State<OnDeviceModelsScreen> {
  Set<String> _downloadedIds = {};
  String? _activeModelId;
  bool _loading = true;
  String? _downloadingModelId;
  double _downloadProgress = 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  List<OnDeviceModelInfo> get _models => OnDeviceModelService.catalog
      .where((m) => m.backend == widget.backend)
      .toList();

  Future<void> _load() async {
    final downloaded = await OnDeviceModelService.getDownloadedModelIds();
    final activeId = await OnDeviceModelService.getActiveGemmaModelId();
    setState(() {
      _downloadedIds = downloaded;
      _activeModelId = activeId;
      _loading = false;
    });
  }

  Future<void> _downloadModel(OnDeviceModelInfo model) async {
    setState(() {
      _downloadingModelId = model.id;
      _downloadProgress = 0;
    });

    try {
      await for (final progress
          in OnDeviceModelService.downloadModel(model)) {
        if (mounted) setState(() => _downloadProgress = progress);
      }
      await _load();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text('$e'),
          backgroundColor: AppColors.error,
        ));
      }
    } finally {
      if (mounted) setState(() => _downloadingModelId = null);
    }
  }

  Future<void> _importFromFile(OnDeviceModelInfo model) async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.any,
      dialogTitle: 'Select ${model.displayName} (.task file)',
    );

    if (result == null || result.files.single.path == null) return;

    try {
      await OnDeviceModelService.importModelFromFile(
          model, result.files.single.path!);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text('Imported ${model.displayName}'),
          backgroundColor: AppColors.primaryGreen,
        ));
      }
      await _load();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text('Import failed: $e'),
          backgroundColor: AppColors.error,
        ));
      }
    }
  }

  Future<void> _deleteModel(OnDeviceModelInfo model) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surface,
        title: const Text('Delete Model',
            style: TextStyle(color: Colors.white)),
        content: Text(
          'Delete "${model.displayName}" (${model.fileSizeDisplay})?\nThis cannot be undone.',
          style: const TextStyle(color: AppColors.textSecondary),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child:
                const Text('Delete', style: TextStyle(color: AppColors.error)),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    await OnDeviceModelService.deleteModel(model.id);
    await _load();
  }

  Future<void> _setActiveModel(String modelId) async {
    await OnDeviceModelService.setActiveGemmaModelId(modelId);
    setState(() => _activeModelId = modelId);
  }

  void _showGetOptions(OnDeviceModelInfo model) {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              margin: const EdgeInsets.only(top: 8),
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: AppColors.border,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Text(model.displayName,
                  style: const TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.bold)),
            ),
            ListTile(
              leading:
                  const Icon(Icons.folder_open_rounded, color: AppColors.primary),
              title: const Text('Import from file',
                  style: TextStyle(color: Colors.white)),
              subtitle: const Text(
                'Pick a .task file from Downloads or storage',
                style: TextStyle(color: AppColors.textMuted, fontSize: 12),
              ),
              onTap: () {
                Navigator.pop(ctx);
                _importFromFile(model);
              },
            ),
            ListTile(
              leading: const Icon(Icons.cloud_download_rounded,
                  color: AppColors.primary),
              title: const Text('Download from HuggingFace',
                  style: TextStyle(color: Colors.white)),
              subtitle: Text(
                '${model.fileSizeDisplay}${model.requiresAuth ? ' · Requires HF token' : ''}',
                style:
                    const TextStyle(color: AppColors.textMuted, fontSize: 12),
              ),
              onTap: () {
                Navigator.pop(ctx);
                _downloadModel(model);
              },
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    const title = 'On-Device Models';

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.surface,
        title: Text(title, style: const TextStyle(color: Colors.white)),
      ),
      body: _loading
          ? const Center(
              child: CircularProgressIndicator(color: AppColors.primary))
          : Column(
              children: [
                if (_downloadingModelId != null) _buildProgressBanner(),
                Expanded(child: _buildModelList()),
              ],
            ),
    );
  }

  Widget _buildProgressBanner() {
    final model = _models.firstWhere((m) => m.id == _downloadingModelId);
    return Container(
      padding: const EdgeInsets.all(16),
      color: AppColors.surface,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Downloading ${model.displayName}...',
              style: const TextStyle(color: Colors.white)),
          const SizedBox(height: 8),
          LinearProgressIndicator(
            value: _downloadProgress,
            backgroundColor: AppColors.border,
            valueColor: const AlwaysStoppedAnimation(AppColors.primary),
          ),
          const SizedBox(height: 4),
          Text(
            '${(_downloadProgress * 100).toStringAsFixed(1)}%',
            style: const TextStyle(color: AppColors.textMuted, fontSize: 12),
          ),
        ],
      ),
    );
  }

  Widget _buildModelList() {
    return ListView.builder(
      padding: const EdgeInsets.all(12),
      itemCount: _models.length,
      itemBuilder: (ctx, i) {
        final model = _models[i];
        final isDownloaded = _downloadedIds.contains(model.id);
        final isActive = _activeModelId == model.id;
        final isDownloading = _downloadingModelId == model.id;

        return Container(
          margin: const EdgeInsets.only(bottom: 8),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: isActive ? AppColors.primary : AppColors.border,
            ),
          ),
          child: ListTile(
            leading: Icon(
              isDownloaded
                  ? Icons.smart_toy_rounded
                  : Icons.cloud_download_rounded,
              color: isDownloaded ? AppColors.primary : AppColors.textMuted,
            ),
            title: Text(model.displayName,
                style: const TextStyle(color: Colors.white)),
            subtitle: Text(
              '${model.fileSizeDisplay}'
              '${model.requiresAuth ? ' · Gated' : ''}'
              '${isActive ? ' · Active' : ''}',
              style: TextStyle(
                color: isActive ? AppColors.primaryGreen : AppColors.textMuted,
                fontSize: 12,
              ),
            ),
            trailing: isDownloaded
                ? Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (!isActive)
                        IconButton(
                          icon: const Icon(Icons.check_circle_outline,
                              color: AppColors.textMuted, size: 20),
                          onPressed: () => _setActiveModel(model.id),
                          tooltip: 'Set as active',
                        ),
                      if (isActive)
                        const Padding(
                          padding: EdgeInsets.only(right: 8),
                          child: Icon(Icons.check_circle_rounded,
                              color: AppColors.primary, size: 20),
                        ),
                      IconButton(
                        icon: const Icon(Icons.delete_rounded,
                            color: AppColors.error, size: 20),
                        onPressed: () => _deleteModel(model),
                      ),
                    ],
                  )
                : IconButton(
                    icon: isDownloading
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                                strokeWidth: 2, color: AppColors.primary),
                          )
                        : const Icon(Icons.download_rounded,
                            color: AppColors.primary),
                    onPressed:
                        isDownloading ? null : () => _showGetOptions(model),
                  ),
          ),
        );
      },
    );
  }
}
