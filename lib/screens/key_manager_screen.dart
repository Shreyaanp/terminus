import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import '../models/ssh_key.dart';
import '../services/db_service.dart';
import '../services/key_service.dart';
import '../theme/app_colors.dart';

class KeyManagerScreen extends StatefulWidget {
  const KeyManagerScreen({super.key});

  @override
  State<KeyManagerScreen> createState() => _KeyManagerScreenState();
}

class _KeyManagerScreenState extends State<KeyManagerScreen> {
  List<SshKey> _keys = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final keys = await DbService.getKeys();
    setState(() { _keys = keys; _loading = false; });
  }

  Future<void> _generateKey() async {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Key generation not yet supported. Please import an existing key.'),
        backgroundColor: AppColors.border,
      ),
    );
  }

  Future<void> _importKey() async {
    final result = await FilePicker.platform.pickFiles(type: FileType.any);
    if (result == null || result.files.isEmpty) return;
    final file = result.files.first;
    final bytes = file.bytes;
    if (bytes == null) return;
    final pem = String.fromCharCodes(bytes);
    final label = await _promptLabel('Import Key', defaultLabel: file.name);
    if (label == null) return;
    setState(() => _loading = true);
    try {
      await KeyService.importKey(label, pem);
    } catch (e) {
      if (mounted) {
        setState(() => _loading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Import failed: $e'),
            backgroundColor: AppColors.error,
          ),
        );
        return;
      }
    }
    _load();
  }

  Future<void> _confirmDeleteKey(SshKey key) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surface,
        title: const Text('Delete Key', style: TextStyle(color: Colors.white)),
        content: Text('Delete "${key.label}"? This cannot be undone.',
            style: const TextStyle(color: AppColors.textSecondary)),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel')),
          TextButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Delete', style: TextStyle(color: AppColors.error))),
        ],
      ),
    );
    if (confirmed == true) {
      await KeyService.deleteKey(key.id);
      _load();
    }
  }

  Future<String?> _promptLabel(String title, {String? defaultLabel}) {
    final ctrl = TextEditingController(text: defaultLabel ?? '');
    return showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surface,
        title: Text(title, style: const TextStyle(color: Colors.white)),
        content: TextField(
          controller: ctrl,
          style: const TextStyle(color: Colors.white),
          decoration: const InputDecoration(
            hintText: 'Key label',
            hintStyle: TextStyle(color: AppColors.textMuted),
            enabledBorder: UnderlineInputBorder(
                borderSide: BorderSide(color: AppColors.border)),
            focusedBorder: UnderlineInputBorder(
                borderSide: BorderSide(color: AppColors.primary)),
          ),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel')),
          TextButton(
              onPressed: () => Navigator.pop(ctx, ctrl.text.trim()),
              child: const Text('OK',
                  style: TextStyle(color: AppColors.primary))),
        ],
      ),
    );
  }

  Future<void> _showPublicKey(SshKey key) async {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surface,
        title: Text(key.label, style: const TextStyle(color: Colors.white)),
        content: SingleChildScrollView(
          child: SelectableText(
            key.publicKey,
            style: const TextStyle(
                color: AppColors.textSecondary, fontFamily: 'monospace', fontSize: 11),
          ),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Close')),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.surface,
        title: const Text('Key Manager',
            style: TextStyle(color: Colors.white)),
        actions: [
          PopupMenuButton<String>(
            color: AppColors.surfaceAlt,
            onSelected: (v) {
              if (v == 'generate') _generateKey();
              if (v == 'import') _importKey();
            },
            itemBuilder: (_) => [
              const PopupMenuItem(
                  value: 'generate',
                  child: Text('Generate Ed25519 Key',
                      style: TextStyle(color: AppColors.textTertiary))),
              const PopupMenuItem(
                  value: 'import',
                  child: Text('Import PEM Key',
                      style: TextStyle(color: Colors.white))),
            ],
            child: const Padding(
              padding: EdgeInsets.symmetric(horizontal: 16),
              child: Icon(Icons.add_rounded, color: Colors.white),
            ),
          ),
        ],
      ),
      body: _loading
          ? const Center(
              child: CircularProgressIndicator(color: AppColors.primary))
          : _keys.isEmpty
              ? const Center(
                  child: Text('No keys yet. Tap + to generate or import.',
                      style: TextStyle(color: AppColors.textMuted)))
              : ListView.builder(
                  itemCount: _keys.length,
                  padding: const EdgeInsets.all(12),
                  itemBuilder: (ctx, i) {
                    final key = _keys[i];
                    return Container(
                      margin: const EdgeInsets.only(bottom: 8),
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: ListTile(
                        leading: const Icon(Icons.vpn_key_rounded,
                            color: AppColors.warning),
                        title: Text(key.label,
                            style: const TextStyle(color: Colors.white)),
                        subtitle: Text(
                          key.publicKey.length > 40
                              ? '${key.publicKey.substring(0, 40)}…'
                              : key.publicKey,
                          style: const TextStyle(
                              color: AppColors.textMuted, fontSize: 11),
                        ),
                        trailing: IconButton(
                          icon: const Icon(Icons.delete_rounded,
                              color: AppColors.error, size: 20),
                          onPressed: () => _confirmDeleteKey(key),
                        ),
                        onTap: () => _showPublicKey(key),
                      ),
                    );
                  },
                ),
    );
  }
}
