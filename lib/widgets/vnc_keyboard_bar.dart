import 'package:flutter/material.dart';
import '../vnc/remote_frame_buffer_widget.dart';
import '../vnc/remote_frame_buffer_gesture_detector.dart';
import '../vnc/x11_keysyms.dart';
import '../theme/app_colors.dart';

class VncKeyboardBar extends StatefulWidget {
  final GlobalKey<RemoteFrameBufferWidgetState> vncKey;

  const VncKeyboardBar({super.key, required this.vncKey});

  @override
  State<VncKeyboardBar> createState() => _VncKeyboardBarState();
}

class _VncKeyboardBarState extends State<VncKeyboardBar> {
  bool _ctrlActive = false;
  bool _altActive = false;
  bool _shiftActive = false;

  final _textController = TextEditingController();
  final _textFocus = FocusNode();
  String _previousText = '';

  @override
  void dispose() {
    _textController.dispose();
    _textFocus.dispose();
    super.dispose();
  }

  RemoteFrameBufferWidgetState? get _vnc => widget.vncKey.currentState;

  void _sendKeyWithModifiers(int keysym) {
    final state = _vnc;
    if (state == null) return;

    if (_ctrlActive) {
      state.sendKeyEvent(down: true, key: X11Keysyms.controlLeft);
    }
    if (_altActive) {
      state.sendKeyEvent(down: true, key: X11Keysyms.altLeft);
    }
    if (_shiftActive) {
      state.sendKeyEvent(down: true, key: X11Keysyms.shiftLeft);
    }

    state.sendKeyEvent(down: true, key: keysym);
    state.sendKeyEvent(down: false, key: keysym);

    if (_shiftActive) {
      state.sendKeyEvent(down: false, key: X11Keysyms.shiftLeft);
    }
    if (_altActive) {
      state.sendKeyEvent(down: false, key: X11Keysyms.altLeft);
    }
    if (_ctrlActive) {
      state.sendKeyEvent(down: false, key: X11Keysyms.controlLeft);
    }

    // Auto-release modifiers after one keypress
    if (_ctrlActive || _altActive || _shiftActive) {
      setState(() {
        _ctrlActive = false;
        _altActive = false;
        _shiftActive = false;
      });
    }
  }

  void _sendSpecialKey(int keysym) => _sendKeyWithModifiers(keysym);

  void _sendRightClick() {
    final state = _vnc;
    if (state == null) return;
    final x = lastKnownPointerPosition.dx.toInt();
    final y = lastKnownPointerPosition.dy.toInt();
    state.sendPointerEvent(button3Down: true, x: x, y: y);
    Future.delayed(const Duration(milliseconds: 50), () {
      state.sendPointerEvent(x: x, y: y);
    });
  }

  void _sendCtrlAltDel() {
    final state = _vnc;
    if (state == null) return;
    state.sendKeyEvent(down: true, key: X11Keysyms.controlLeft);
    state.sendKeyEvent(down: true, key: X11Keysyms.altLeft);
    state.sendKeyEvent(down: true, key: X11Keysyms.delete);
    state.sendKeyEvent(down: false, key: X11Keysyms.delete);
    state.sendKeyEvent(down: false, key: X11Keysyms.altLeft);
    state.sendKeyEvent(down: false, key: X11Keysyms.controlLeft);
  }

  void _onTextChanged(String newText) {
    if (newText.length > _previousText.length) {
      final added = newText.substring(_previousText.length);
      for (final char in added.runes) {
        _sendKeyWithModifiers(X11Keysyms.fromChar(String.fromCharCode(char)));
      }
    } else if (newText.length < _previousText.length) {
      final deleted = _previousText.length - newText.length;
      for (int i = 0; i < deleted; i++) {
        _sendKeyWithModifiers(X11Keysyms.backspace);
      }
    }
    _previousText = newText;
  }

  void _showFunctionKeys() {
    final fKeys = <MapEntry<String, int>>[
      MapEntry('F1', X11Keysyms.f1),
      MapEntry('F2', X11Keysyms.f2),
      MapEntry('F3', X11Keysyms.f3),
      MapEntry('F4', X11Keysyms.f4),
      MapEntry('F5', X11Keysyms.f5),
      MapEntry('F6', X11Keysyms.f6),
      MapEntry('F7', X11Keysyms.f7),
      MapEntry('F8', X11Keysyms.f8),
      MapEntry('F9', X11Keysyms.f9),
      MapEntry('F10', X11Keysyms.f10),
      MapEntry('F11', X11Keysyms.f11),
      MapEntry('F12', X11Keysyms.f12),
    ];

    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Wrap(
            spacing: 8,
            runSpacing: 8,
            children: fKeys
                .map((e) => _KeyChip(
                      label: e.key,
                      onTap: () {
                        Navigator.pop(ctx);
                        _sendSpecialKey(e.value);
                      },
                    ))
                .toList(),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Container(
        decoration: const BoxDecoration(
          color: AppColors.surface,
          border: Border(
            top: BorderSide(color: AppColors.border, width: 0.5),
          ),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Special keys row
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
              child: Row(
                children: [
                  // Modifier toggles
                  _ModifierChip(
                    label: 'Ctrl',
                    active: _ctrlActive,
                    onTap: () => setState(() => _ctrlActive = !_ctrlActive),
                  ),
                  _ModifierChip(
                    label: 'Alt',
                    active: _altActive,
                    onTap: () => setState(() => _altActive = !_altActive),
                  ),
                  _ModifierChip(
                    label: 'Shift',
                    active: _shiftActive,
                    onTap: () => setState(() => _shiftActive = !_shiftActive),
                  ),
                  const _Separator(),
                  // Common keys
                  _KeyChip(
                      label: 'Esc',
                      onTap: () => _sendSpecialKey(X11Keysyms.escape)),
                  _KeyChip(
                      label: 'Tab',
                      onTap: () => _sendSpecialKey(X11Keysyms.tab)),
                  const _Separator(),
                  // Arrow keys
                  _KeyChip(
                      label: '\u2190',
                      onTap: () => _sendSpecialKey(X11Keysyms.arrowLeft)),
                  _KeyChip(
                      label: '\u2191',
                      onTap: () => _sendSpecialKey(X11Keysyms.arrowUp)),
                  _KeyChip(
                      label: '\u2193',
                      onTap: () => _sendSpecialKey(X11Keysyms.arrowDown)),
                  _KeyChip(
                      label: '\u2192',
                      onTap: () => _sendSpecialKey(X11Keysyms.arrowRight)),
                  const _Separator(),
                  // Navigation
                  _KeyChip(
                      label: 'PgUp',
                      onTap: () => _sendSpecialKey(X11Keysyms.pageUp)),
                  _KeyChip(
                      label: 'PgDn',
                      onTap: () => _sendSpecialKey(X11Keysyms.pageDown)),
                  _KeyChip(
                      label: 'Home',
                      onTap: () => _sendSpecialKey(X11Keysyms.home)),
                  _KeyChip(
                      label: 'End',
                      onTap: () => _sendSpecialKey(X11Keysyms.end)),
                  _KeyChip(
                      label: 'Del',
                      onTap: () => _sendSpecialKey(X11Keysyms.delete)),
                  const _Separator(),
                  // Actions
                  _KeyChip(label: 'R-Click', onTap: _sendRightClick),
                  _KeyChip(label: 'C+A+D', onTap: _sendCtrlAltDel),
                  _KeyChip(label: 'Fn', onTap: _showFunctionKeys),
                ],
              ),
            ),
            // Text input for soft keyboard capture
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 0, 8, 8),
              child: SizedBox(
                height: 32,
                child: TextField(
                  controller: _textController,
                  focusNode: _textFocus,
                  autofocus: false,
                  style: const TextStyle(color: Colors.white, fontSize: 13),
                  decoration: InputDecoration(
                    prefixIcon: const Icon(Icons.keyboard_rounded,
                        color: AppColors.textMuted, size: 16),
                    prefixIconConstraints:
                        const BoxConstraints(minWidth: 32, minHeight: 0),
                    hintText: 'Tap to type...',
                    hintStyle: const TextStyle(
                        color: AppColors.textMuted, fontSize: 12),
                    contentPadding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 0),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(6),
                      borderSide: const BorderSide(
                          color: AppColors.border, width: 0.5),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(6),
                      borderSide: const BorderSide(
                          color: AppColors.primary, width: 0.5),
                    ),
                    filled: true,
                    fillColor: AppColors.surfaceAlt,
                    isDense: true,
                  ),
                  onChanged: _onTextChanged,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ModifierChip extends StatelessWidget {
  final String label;
  final bool active;
  final VoidCallback onTap;

  const _ModifierChip({
    required this.label,
    required this.active,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 3),
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: active ? AppColors.primary : AppColors.surfaceAlt,
            borderRadius: BorderRadius.circular(6),
            border: Border.all(
              color: active ? AppColors.primary : AppColors.border,
            ),
          ),
          child: Text(
            label,
            style: TextStyle(
              color: active ? Colors.white : AppColors.textSecondary,
              fontSize: 12,
              fontWeight: active ? FontWeight.bold : FontWeight.normal,
            ),
          ),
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
            style: const TextStyle(
                color: AppColors.textSecondary, fontSize: 12),
          ),
        ),
      ),
    );
  }
}

class _Separator extends StatelessWidget {
  const _Separator();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 1,
      height: 20,
      margin: const EdgeInsets.symmetric(horizontal: 4),
      color: AppColors.border,
    );
  }
}
