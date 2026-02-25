import 'dart:async';
import 'dart:io';

class LocalShellSession {
  final Process process;

  LocalShellSession._(this.process);

  Stream<List<int>> get stdout => process.stdout;
  IOSink get stdin => process.stdin;

  void close() {
    process.kill();
  }

  static Future<LocalShellSession> start() async {
    final shell = Platform.isAndroid ? '/system/bin/sh' : '/bin/sh';
    final process = await Process.start(
      shell,
      [],
      environment: {
        'TERM': 'xterm-256color',
        'HOME': Platform.environment['HOME'] ?? '/data/data',
      },
      includeParentEnvironment: true,
    );
    return LocalShellSession._(process);
  }
}
