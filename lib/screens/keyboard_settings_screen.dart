import 'package:flutter/material.dart';
import '../models/keyboard_key.dart';
import '../services/keyboard_service.dart';
import '../theme/app_colors.dart';

class KeyboardSettingsScreen extends StatefulWidget {
  final String? hostId;

  const KeyboardSettingsScreen({super.key, this.hostId});

  @override
  State<KeyboardSettingsScreen> createState() => _KeyboardSettingsScreenState();
}

class _KeyboardSettingsScreenState extends State<KeyboardSettingsScreen> {
  List<KeyboardKey> _keys = [];
  bool _isHostSpecific = false;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    if (widget.hostId != null) {
      final hostLayout = await KeyboardService.getHostLayout(widget.hostId!);
      if (hostLayout != null) {
        _isHostSpecific = true;
        _keys = List.of(hostLayout.keys);
      } else {
        _isHostSpecific = false;
        final global = await KeyboardService.getGlobalLayout();
        _keys = List.of(global.keys);
      }
    } else {
      final global = await KeyboardService.getGlobalLayout();
      _keys = List.of(global.keys);
    }
    setState(() => _loading = false);
  }

  Future<void> _save() async {
    final layout = KeyboardLayout(keys: _keys);
    if (widget.hostId != null && _isHostSpecific) {
      await KeyboardService.saveHostLayout(widget.hostId!, layout);
    } else {
      await KeyboardService.saveGlobalLayout(layout);
    }
    if (mounted) Navigator.pop(context);
  }

  void _addKey() {
    final existing = _keys.map((k) => k.id).toSet();
    final available =
        KeyPalette.all.where((k) => !existing.contains(k.id)).toList();
    if (available.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('All available keys are already added'),
          backgroundColor: AppColors.border,
        ),
      );
      return;
    }
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (ctx) => _KeyPicker(
        available: available,
        onPick: (key) {
          Navigator.pop(ctx);
          setState(() => _keys.add(key));
        },
      ),
    );
  }

  void _removeKey(int index) {
    setState(() => _keys.removeAt(index));
  }

  void _resetToDefault() {
    setState(() => _keys = List.of(KeyboardLayout.defaultLayout().keys));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.surface,
        title: Text(
          widget.hostId != null ? 'Host Keyboard' : 'Global Keyboard',
          style: const TextStyle(color: Colors.white),
        ),
        actions: [
          TextButton(
            onPressed: _save,
            child: const Text('Save',
                style: TextStyle(
                    color: AppColors.primary, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
      body: _loading
          ? const Center(
              child: CircularProgressIndicator(color: AppColors.primary))
          : Column(
              children: [
                if (widget.hostId != null)
                  SwitchListTile(
                    title: const Text('Use host-specific layout',
                        style: TextStyle(color: Colors.white)),
                    subtitle: Text(
                      _isHostSpecific
                          ? 'This host has its own keyboard layout'
                          : 'Using global keyboard layout',
                      style:
                          const TextStyle(color: AppColors.textMuted, fontSize: 12),
                    ),
                    value: _isHostSpecific,
                    activeThumbColor: AppColors.primary,
                    onChanged: (v) async {
                      if (!v) {
                        await KeyboardService.clearHostLayout(widget.hostId!);
                        final global = await KeyboardService.getGlobalLayout();
                        setState(() {
                          _isHostSpecific = false;
                          _keys = List.of(global.keys);
                        });
                      } else {
                        setState(() => _isHostSpecific = true);
                      }
                    },
                  ),
                Expanded(
                  child: ReorderableListView.builder(
                    padding: const EdgeInsets.all(12),
                    itemCount: _keys.length,
                    onReorder: (oldIndex, newIndex) {
                      setState(() {
                        if (newIndex > oldIndex) newIndex--;
                        final item = _keys.removeAt(oldIndex);
                        _keys.insert(newIndex, item);
                      });
                    },
                    itemBuilder: (ctx, i) {
                      final key = _keys[i];
                      return Container(
                        key: ValueKey(key.id),
                        margin: const EdgeInsets.only(bottom: 6),
                        decoration: BoxDecoration(
                          color: AppColors.surface,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: AppColors.border),
                        ),
                        child: ListTile(
                          leading: const Icon(Icons.drag_handle_rounded,
                              color: AppColors.textMuted),
                          title: Text(key.label,
                              style: const TextStyle(color: Colors.white)),
                          subtitle: Text(
                            _describeSequence(key.sequence),
                            style: const TextStyle(
                                color: AppColors.textMuted, fontSize: 11),
                          ),
                          trailing: IconButton(
                            icon: const Icon(Icons.remove_circle_outline,
                                color: AppColors.error, size: 20),
                            onPressed: () => _removeKey(i),
                          ),
                        ),
                      );
                    },
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(12),
                  child: Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: _addKey,
                          icon: const Icon(Icons.add_rounded),
                          label: const Text('Add Key'),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppColors.primary,
                            side: const BorderSide(color: AppColors.border),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      OutlinedButton(
                        onPressed: _resetToDefault,
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.textTertiary,
                          side: const BorderSide(color: AppColors.border),
                        ),
                        child: const Text('Reset'),
                      ),
                    ],
                  ),
                ),
              ],
            ),
    );
  }

  String _describeSequence(String seq) {
    if (seq.length == 1 && seq.codeUnitAt(0) >= 0x20) return 'Char: $seq';
    if (seq.startsWith('\x1b[')) return 'ANSI: ${seq.substring(2)}';
    if (seq.startsWith('\x1bO')) return 'SS3: ${seq.substring(2)}';
    if (seq == '\x1b') return 'Escape';
    if (seq == '\t') return 'Tab';
    if (seq == '\r') return 'Enter';
    final code = seq.codeUnitAt(0);
    if (code >= 1 && code <= 26) {
      return 'Ctrl+${String.fromCharCode(code + 64)}';
    }
    return 'Raw: ${seq.codeUnits.map((c) => '0x${c.toRadixString(16)}').join(' ')}';
  }
}

class _KeyPicker extends StatelessWidget {
  final List<KeyboardKey> available;
  final ValueChanged<KeyboardKey> onPick;

  const _KeyPicker({required this.available, required this.onPick});

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Padding(
          padding: EdgeInsets.all(16),
          child: Text('Add Key',
              style: TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.bold)),
        ),
        const Divider(color: AppColors.border, height: 1),
        Flexible(
          child: GridView.builder(
            shrinkWrap: true,
            padding: const EdgeInsets.all(12),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 4,
              mainAxisSpacing: 8,
              crossAxisSpacing: 8,
              childAspectRatio: 2.2,
            ),
            itemCount: available.length,
            itemBuilder: (ctx, i) {
              final key = available[i];
              return GestureDetector(
                onTap: () => onPick(key),
                child: Container(
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: AppColors.surfaceAlt,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Text(
                    key.label,
                    style: const TextStyle(
                        color: AppColors.textSecondary, fontSize: 12),
                    textAlign: TextAlign.center,
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}
