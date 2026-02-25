import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:xterm/xterm.dart';
import '../services/local_shell_service.dart';
import '../services/settings_service.dart';
import '../services/keyboard_service.dart';
import '../models/keyboard_key.dart';
import '../theme/app_colors.dart';
import '../widgets/keyboard_bar.dart';
import 'keyboard_settings_screen.dart';

class LocalTerminalScreen extends StatefulWidget {
  const LocalTerminalScreen({super.key});

  @override
  State<LocalTerminalScreen> createState() => _LocalTerminalScreenState();
}

class _LocalTerminalScreenState extends State<LocalTerminalScreen> {
  late Terminal _terminal;
  late TerminalController _controller;
  LocalShellSession? _session;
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
    _startShell();
  }

  Future<void> _loadSettings() async {
    final fontSize = await SettingsService.getFontSize();
    final theme = await SettingsService.getTheme();
    if (mounted) {
      setState(() {
        _fontSize = fontSize;
        _termTheme = theme == 'light'
            ? TerminalThemes.whiteOnBlack
            : TerminalThemes.defaultTheme;
      });
    }
  }

  Future<void> _loadKeyLayout() async {
    final layout = await KeyboardService.getEffectiveLayout(null);
    if (mounted) setState(() => _keyLayout = layout);
  }

  Future<void> _startShell() async {
    try {
      final session = await LocalShellSession.start();
      _session = session;

      session.stdout.listen(
        (data) => _terminal.write(String.fromCharCodes(data)),
        onDone: () {
          if (mounted) setState(() => _error = 'Shell exited');
        },
        onError: (e) {
          if (mounted) setState(() => _error = e.toString());
        },
      );

      _terminal.onOutput = (data) {
        session.stdin.add(utf8.encode(data));
      };

      if (mounted) setState(() => _connecting = false);
    } catch (e) {
      if (mounted) {
        setState(() {
          _connecting = false;
          _error = e.toString();
        });
      }
    }
  }

  @override
  void dispose() {
    _session?.close();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: AppColors.surface,
        title: const Text(
          'Local Terminal',
          style: TextStyle(color: Colors.white, fontSize: 15),
        ),
      ),
      body: _connecting
          ? const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  CircularProgressIndicator(color: AppColors.primary),
                  SizedBox(height: 16),
                  Text('Starting shell...',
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
                            _startShell();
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
                            builder: (_) => const KeyboardSettingsScreen(),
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
