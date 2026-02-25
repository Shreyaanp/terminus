import 'package:flutter/material.dart';
import 'package:xterm/xterm.dart';
import '../models/keyboard_key.dart';
import '../theme/app_colors.dart';

class KeyboardBar extends StatelessWidget {
  final Terminal terminal;
  final KeyboardLayout layout;
  final VoidCallback? onConfigure;

  const KeyboardBar({
    super.key,
    required this.terminal,
    required this.layout,
    this.onConfigure,
  });

  void _send(String seq) => terminal.paste(seq);

  @override
  Widget build(BuildContext context) {
    return Container(
      color: AppColors.surface,
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: [
            ...layout.keys.map((k) => _KeyChip(
                  label: k.label,
                  onTap: () => _send(k.sequence),
                )),
            if (onConfigure != null)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 3),
                child: GestureDetector(
                  onTap: onConfigure,
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceAlt,
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: const Icon(Icons.add_rounded,
                        color: AppColors.textMuted, size: 16),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _KeyChip extends StatelessWidget {
  final String label;
  final VoidCallback onTap;

  const _KeyChip({required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 3),
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: AppColors.surfaceAlt,
            borderRadius: BorderRadius.circular(6),
            border: Border.all(color: AppColors.border),
          ),
          child: Text(
            label,
            style:
                const TextStyle(color: AppColors.textSecondary, fontSize: 12),
          ),
        ),
      ),
    );
  }
}
