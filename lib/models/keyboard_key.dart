import 'dart:convert';

class KeyboardKey {
  final String id;
  final String label;
  final String sequence;

  const KeyboardKey({
    required this.id,
    required this.label,
    required this.sequence,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'label': label,
        'sequence': sequence,
      };

  factory KeyboardKey.fromJson(Map<String, dynamic> json) => KeyboardKey(
        id: json['id'] as String,
        label: json['label'] as String,
        sequence: json['sequence'] as String,
      );
}

class KeyboardLayout {
  final List<KeyboardKey> keys;

  const KeyboardLayout({required this.keys});

  String toJsonString() => jsonEncode(keys.map((k) => k.toJson()).toList());

  factory KeyboardLayout.fromJsonString(String jsonStr) {
    final list = (jsonDecode(jsonStr) as List)
        .map((e) => KeyboardKey.fromJson(e as Map<String, dynamic>))
        .toList();
    return KeyboardLayout(keys: list);
  }

  factory KeyboardLayout.defaultLayout() => const KeyboardLayout(keys: [
        KeyboardKey(id: 'esc', label: 'ESC', sequence: '\x1b'),
        KeyboardKey(id: 'tab', label: 'TAB', sequence: '\t'),
        KeyboardKey(id: 'ctrl_c', label: 'CTRL+C', sequence: '\x03'),
        KeyboardKey(id: 'ctrl_d', label: 'CTRL+D', sequence: '\x04'),
        KeyboardKey(id: 'ctrl_z', label: 'CTRL+Z', sequence: '\x1a'),
        KeyboardKey(id: 'up', label: '\u2191', sequence: '\x1b[A'),
        KeyboardKey(id: 'down', label: '\u2193', sequence: '\x1b[B'),
        KeyboardKey(id: 'left', label: '\u2190', sequence: '\x1b[D'),
        KeyboardKey(id: 'right', label: '\u2192', sequence: '\x1b[C'),
        KeyboardKey(id: 'pgup', label: 'PgUp', sequence: '\x1b[5~'),
        KeyboardKey(id: 'pgdn', label: 'PgDn', sequence: '\x1b[6~'),
        KeyboardKey(id: 'home', label: 'Home', sequence: '\x1b[H'),
        KeyboardKey(id: 'end', label: 'End', sequence: '\x1b[F'),
      ]);
}

/// All available keys users can pick from.
class KeyPalette {
  KeyPalette._();

  static const List<KeyboardKey> all = [
    // Special keys
    KeyboardKey(id: 'esc', label: 'ESC', sequence: '\x1b'),
    KeyboardKey(id: 'tab', label: 'TAB', sequence: '\t'),
    KeyboardKey(id: 'enter', label: 'ENTER', sequence: '\r'),

    // Ctrl combos
    KeyboardKey(id: 'ctrl_a', label: 'CTRL+A', sequence: '\x01'),
    KeyboardKey(id: 'ctrl_b', label: 'CTRL+B', sequence: '\x02'),
    KeyboardKey(id: 'ctrl_c', label: 'CTRL+C', sequence: '\x03'),
    KeyboardKey(id: 'ctrl_d', label: 'CTRL+D', sequence: '\x04'),
    KeyboardKey(id: 'ctrl_e', label: 'CTRL+E', sequence: '\x05'),
    KeyboardKey(id: 'ctrl_f', label: 'CTRL+F', sequence: '\x06'),
    KeyboardKey(id: 'ctrl_g', label: 'CTRL+G', sequence: '\x07'),
    KeyboardKey(id: 'ctrl_h', label: 'CTRL+H', sequence: '\x08'),
    KeyboardKey(id: 'ctrl_k', label: 'CTRL+K', sequence: '\x0b'),
    KeyboardKey(id: 'ctrl_l', label: 'CTRL+L', sequence: '\x0c'),
    KeyboardKey(id: 'ctrl_n', label: 'CTRL+N', sequence: '\x0e'),
    KeyboardKey(id: 'ctrl_o', label: 'CTRL+O', sequence: '\x0f'),
    KeyboardKey(id: 'ctrl_p', label: 'CTRL+P', sequence: '\x10'),
    KeyboardKey(id: 'ctrl_r', label: 'CTRL+R', sequence: '\x12'),
    KeyboardKey(id: 'ctrl_s', label: 'CTRL+S', sequence: '\x13'),
    KeyboardKey(id: 'ctrl_t', label: 'CTRL+T', sequence: '\x14'),
    KeyboardKey(id: 'ctrl_u', label: 'CTRL+U', sequence: '\x15'),
    KeyboardKey(id: 'ctrl_w', label: 'CTRL+W', sequence: '\x17'),
    KeyboardKey(id: 'ctrl_x', label: 'CTRL+X', sequence: '\x18'),
    KeyboardKey(id: 'ctrl_y', label: 'CTRL+Y', sequence: '\x19'),
    KeyboardKey(id: 'ctrl_z', label: 'CTRL+Z', sequence: '\x1a'),

    // Navigation
    KeyboardKey(id: 'up', label: '\u2191', sequence: '\x1b[A'),
    KeyboardKey(id: 'down', label: '\u2193', sequence: '\x1b[B'),
    KeyboardKey(id: 'left', label: '\u2190', sequence: '\x1b[D'),
    KeyboardKey(id: 'right', label: '\u2192', sequence: '\x1b[C'),
    KeyboardKey(id: 'home', label: 'Home', sequence: '\x1b[H'),
    KeyboardKey(id: 'end', label: 'End', sequence: '\x1b[F'),
    KeyboardKey(id: 'pgup', label: 'PgUp', sequence: '\x1b[5~'),
    KeyboardKey(id: 'pgdn', label: 'PgDn', sequence: '\x1b[6~'),
    KeyboardKey(id: 'insert', label: 'Ins', sequence: '\x1b[2~'),
    KeyboardKey(id: 'delete', label: 'Del', sequence: '\x1b[3~'),

    // Function keys
    KeyboardKey(id: 'f1', label: 'F1', sequence: '\x1bOP'),
    KeyboardKey(id: 'f2', label: 'F2', sequence: '\x1bOQ'),
    KeyboardKey(id: 'f3', label: 'F3', sequence: '\x1bOR'),
    KeyboardKey(id: 'f4', label: 'F4', sequence: '\x1bOS'),
    KeyboardKey(id: 'f5', label: 'F5', sequence: '\x1b[15~'),
    KeyboardKey(id: 'f6', label: 'F6', sequence: '\x1b[17~'),
    KeyboardKey(id: 'f7', label: 'F7', sequence: '\x1b[18~'),
    KeyboardKey(id: 'f8', label: 'F8', sequence: '\x1b[19~'),
    KeyboardKey(id: 'f9', label: 'F9', sequence: '\x1b[20~'),
    KeyboardKey(id: 'f10', label: 'F10', sequence: '\x1b[21~'),
    KeyboardKey(id: 'f11', label: 'F11', sequence: '\x1b[23~'),
    KeyboardKey(id: 'f12', label: 'F12', sequence: '\x1b[24~'),

    // Special chars
    KeyboardKey(id: 'pipe', label: '|', sequence: '|'),
    KeyboardKey(id: 'tilde', label: '~', sequence: '~'),
    KeyboardKey(id: 'backtick', label: '`', sequence: '`'),
    KeyboardKey(id: 'lbracket', label: '[', sequence: '['),
    KeyboardKey(id: 'rbracket', label: ']', sequence: ']'),
    KeyboardKey(id: 'lbrace', label: '{', sequence: '{'),
    KeyboardKey(id: 'rbrace', label: '}', sequence: '}'),
    KeyboardKey(id: 'backslash', label: '\\', sequence: '\\'),
    KeyboardKey(id: 'slash', label: '/', sequence: '/'),
    KeyboardKey(id: 'ampersand', label: '&', sequence: '&'),
    KeyboardKey(id: 'dollar', label: '\$', sequence: '\$'),
    KeyboardKey(id: 'at', label: '@', sequence: '@'),
    KeyboardKey(id: 'hash', label: '#', sequence: '#'),
    KeyboardKey(id: 'underscore', label: '_', sequence: '_'),
    KeyboardKey(id: 'dash', label: '-', sequence: '-'),
    KeyboardKey(id: 'equals', label: '=', sequence: '='),
  ];
}
