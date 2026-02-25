import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:xterm/xterm.dart';
import '../models/host.dart';
import '../services/ssh_service.dart';
import '../services/settings_service.dart';
import '../services/keyboard_service.dart';
import '../models/keyboard_key.dart';
import '../theme/app_colors.dart';
import '../widgets/keyboard_bar.dart';
import '../widgets/ai_chat_panel.dart';
import 'sftp_screen.dart';
import 'keyboard_settings_screen.dart';

class TerminalScreen extends StatefulWidget {
  final Host host;

  const TerminalScreen({super.key, required this.host});

  @override
  State<TerminalScreen> createState() => _TerminalScreenState();
}

class _TerminalScreenState extends State<TerminalScreen> {
  late Terminal _terminal;
  late TerminalController _controller;
  SshSession? _session;
  bool _connecting = true;
  String? _error;
  double _fontSize = 14.0;
  TerminalTheme _termTheme = TerminalThemes.defaultTheme;
  KeyboardLayout _keyLayout = KeyboardLayout.defaultLayout();

  @override
  void initState() {
    super.initState();
    _terminal = Terminal(maxLines: 10000);
    _controller = TerminalController();
    _loadSettings();
    _loadKeyLayout();
    _connectSsh();
  }

  Future<void> _loadSettings() async {
    final fontSize = await SettingsService.getFontSize();
    final theme = await SettingsService.getTheme();
    if (mounted) {
      setState(() {
        _fontSize = fontSize;
        _termTheme = _resolveTheme(theme);
      });
    }
  }

  Future<void> _loadKeyLayout() async {
    final layout =
        await KeyboardService.getEffectiveLayout(widget.host.id);
    if (mounted) setState(() => _keyLayout = layout);
  }

  static TerminalTheme _resolveTheme(String name) {
    switch (name) {
      case 'light':
        return TerminalThemes.whiteOnBlack;
      default:
        return TerminalThemes.defaultTheme;
    }
  }

  void _log(String message) {
    debugPrint('SSH: $message');
  }

  Future<void> _connectSsh() async {
    _log('Host: ${widget.host.username}@${widget.host.hostname}:${widget.host.port}');
    _log('Type: ${widget.host.type.name} | Key: ${widget.host.keyId ?? "none"}');
    _log('---');

    try {
      final session = await SshService.connect(widget.host, onLog: _log);
      _session = session;

      // Pipe SSH stdout → terminal
      session.shell.stdout.listen(
        (data) => _terminal.write(String.fromCharCodes(data)),
        onDone: () {
          if (mounted) {
            _log('Shell stream done — connection closed');
            setState(() => _error = 'Connection closed');
          }
        },
        onError: (e) {
          _log('Shell stream error: $e');
          if (mounted) setState(() => _error = e.toString());
        },
      );

      // Pipe terminal input → SSH stdin (UTF-8 encoded)
      _terminal.onOutput = (data) {
        session.shell.stdin.add(utf8.encode(data));
      };

      if (mounted) setState(() => _connecting = false);
    } catch (e, stack) {
      _log('EXCEPTION: $e');
      _log('STACK: ${stack.toString().split('\n').take(5).join('\n')}');
      if (mounted) {
        setState(() {
          _connecting = false;
          _error = e.toString();
        });
      }
    }
  }

  void _openAiChat() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => DraggableScrollableSheet(
        initialChildSize: 0.55,
        minChildSize: 0.3,
        maxChildSize: 0.9,
        builder: (ctx, scrollController) => AiChatPanel(
          host: widget.host,
          terminal: _terminal,
        ),
      ),
    );
  }

  @override
  void dispose() {
    _session?.shell.close();
    _session?.client.close();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      floatingActionButton: (!_connecting && _error == null)
          ? FloatingActionButton.small(
              onPressed: _openAiChat,
              backgroundColor: AppColors.primary,
              child: const Icon(Icons.smart_toy_rounded, size: 20),
            )
          : null,
      floatingActionButtonLocation: FloatingActionButtonLocation.endFloat,
      appBar: AppBar(
        backgroundColor: AppColors.surface,
        title: Text(
          widget.host.label,
          style: const TextStyle(color: Colors.white, fontSize: 15),
        ),
        actions: [
          if (_session != null)
            IconButton(
              icon: const Icon(Icons.folder_open_rounded, color: AppColors.textSecondary),
              tooltip: 'SFTP',
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => SftpScreen(
                    host: widget.host,
                    client: _session!.client,
                  ),
                ),
              ),
            ),
        ],
      ),
      body: _connecting
          ? const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  CircularProgressIndicator(color: AppColors.primary),
                  SizedBox(height: 16),
                  Text('Connecting...',
                      style: TextStyle(color: AppColors.textTertiary)),
                ],
              ),
            )
          : _error != null
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24.0),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.error_rounded,
                            color: AppColors.error, size: 48),
                        const SizedBox(height: 16),
                        Text(
                          _error!,
                          style: const TextStyle(color: AppColors.textSecondary),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 16),
                        ElevatedButton(
                          onPressed: () {
                            setState(() {
                              _error = null;
                              _connecting = true;
                            });
                            _connectSsh();
                          },
                          child: const Text('Retry'),
                        ),
                      ],
                    ),
                  ),
                )
              : Column(
                  children: [
                    Expanded(
                      child: TerminalView(
                        _terminal,
                        controller: _controller,
                        theme: _termTheme,
                        textStyle: TerminalStyle(fontSize: _fontSize),
                        padding: const EdgeInsets.all(4),
                      ),
                    ),
                    KeyboardBar(
                      terminal: _terminal,
                      layout: _keyLayout,
                      onConfigure: () async {
                        await Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => KeyboardSettingsScreen(
                              hostId: widget.host.id,
                            ),
                          ),
                        );
                        _loadKeyLayout();
                      },
                    ),
                  ],
                ),
    );
  }
}
