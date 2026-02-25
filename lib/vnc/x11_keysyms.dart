/// X11 keysym constants for VNC key events (RFC 6143 section 7.5.4).
class X11Keysyms {
  X11Keysyms._();

  /// Convert a single character to its X11 keysym.
  /// ASCII 0x20-0x7E maps directly to Unicode codepoint.
  /// Non-ASCII uses Unicode keysym encoding (0x01000000 + codepoint).
  static int fromChar(String char) {
    final codePoint = char.runes.first;
    if (codePoint <= 0x7E) return codePoint;
    return 0x01000000 + codePoint;
  }

  // Modifiers
  static const int shiftLeft = 0xffe1;
  static const int shiftRight = 0xffe2;
  static const int controlLeft = 0xffe3;
  static const int controlRight = 0xffe4;
  static const int metaLeft = 0xffe7;
  static const int metaRight = 0xffe8;
  static const int altLeft = 0xffe9;
  static const int altRight = 0xffea;

  // Navigation
  static const int backspace = 0xff08;
  static const int tab = 0xff09;
  static const int enter = 0xff0d;
  static const int escape = 0xff1b;
  static const int insert = 0xff63;
  static const int delete = 0xffff;
  static const int home = 0xff50;
  static const int end = 0xff57;
  static const int pageUp = 0xff55;
  static const int pageDown = 0xff56;

  // Arrows
  static const int arrowLeft = 0xff51;
  static const int arrowUp = 0xff52;
  static const int arrowRight = 0xff53;
  static const int arrowDown = 0xff54;

  // Function keys
  static const int f1 = 0xffbe;
  static const int f2 = 0xffbf;
  static const int f3 = 0xffc0;
  static const int f4 = 0xffc1;
  static const int f5 = 0xffc2;
  static const int f6 = 0xffc3;
  static const int f7 = 0xffc4;
  static const int f8 = 0xffc5;
  static const int f9 = 0xffc6;
  static const int f10 = 0xffc7;
  static const int f11 = 0xffc8;
  static const int f12 = 0xffc9;
}
