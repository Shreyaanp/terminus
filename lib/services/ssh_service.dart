import 'dart:async';
import 'package:dartssh2/dartssh2.dart';
import '../models/host.dart';
import 'key_service.dart';

class SshSession {
  final SSHClient client;
  final SSHSession shell;

  SshSession({required this.client, required this.shell});
}

typedef LogCallback = void Function(String message);

class SshService {
  static Future<SshSession> connect(Host host, {LogCallback? onLog}) async {
    final log = onLog ?? (_) {};

    log('[1/5] Connecting to ${host.hostname}:${host.port}...');
    final SSHSocket socket;
    try {
      socket = await SSHSocket.connect(host.hostname, host.port,
          timeout: const Duration(seconds: 10));
      log('[1/5] TCP connection established');
    } catch (e) {
      log('[1/5] FAILED — TCP connection error: $e');
      rethrow;
    }

    List<SSHKeyPair>? identities;
    SSHPasswordRequestHandler? passwordHandler;

    if (host.keyId != null) {
      log('[2/5] Auth mode: SSH key (keyId=${host.keyId})');
      final keypair = await KeyService.getKeyPair(host.keyId!);
      if (keypair == null) {
        log('[2/5] FAILED — SSH key not found in secure storage');
        throw Exception('SSH key not found: ${host.keyId}');
      }
      identities = keypair;
      log('[2/5] SSH key loaded');
    } else {
      log('[2/5] Auth mode: password (user=${host.username})');
      final password = host.password ?? '';
      passwordHandler = () async => password;
    }

    log('[3/5] Creating SSH client (user=${host.username})...');
    final client = SSHClient(
      socket,
      username: host.username,
      identities: identities,
      onPasswordRequest: passwordHandler,
      // Accept any host key for now — a future sprint adds known_hosts
      disableHostkeyVerification: true,
    );

    log('[4/5] Waiting for authentication...');
    try {
      await client.authenticated;
      log('[4/5] Authenticated successfully');
    } catch (e) {
      log('[4/5] FAILED — Authentication error: $e');
      rethrow;
    }

    log('[5/5] Opening shell (xterm-256color)...');
    try {
      final shell = await client.shell(
        pty: const SSHPtyConfig(
          type: 'xterm-256color',
          width: 80,
          height: 24,
        ),
      );
      log('[5/5] Shell opened — connected!\n');
      return SshSession(client: client, shell: shell);
    } catch (e) {
      log('[5/5] FAILED — Shell error: $e');
      rethrow;
    }
  }

  static Future<SftpClient> openSftp(SSHClient client) {
    return client.sftp();
  }

  /// Open a local port forward for VNC tunneling.
  /// Maps localhost:[localPort] → remoteHost:[remotePort] through SSH.
  static Future<SSHForwardChannel> openPortForward(
    SSHClient client, {
    required String remoteHost,
    required int remotePort,
    String localHost = 'localhost',
    int localPort = 0,
  }) {
    return client.forwardLocal(
      remoteHost,
      remotePort,
      localHost: localHost,
      localPort: localPort,
    );
  }
}
