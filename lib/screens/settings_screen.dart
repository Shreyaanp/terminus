import 'package:flutter/material.dart';
import '../services/settings_service.dart';
import '../theme/app_colors.dart';
import 'keyboard_settings_screen.dart';
import 'ai_settings_screen.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  double _fontSize = 14.0;
  String _theme = 'dark';
  int _defaultPort = 22;
  bool _loaded = false;
  late TextEditingController _portController;

  @override
  void initState() {
    super.initState();
    _portController = TextEditingController(text: _defaultPort.toString());
    _loadSettings();
  }

  @override
  void dispose() {
    _portController.dispose();
    super.dispose();
  }

  Future<void> _loadSettings() async {
    final fontSize = await SettingsService.getFontSize();
    final theme = await SettingsService.getTheme();
    final port = await SettingsService.getDefaultPort();
    setState(() {
      _fontSize = fontSize;
      _theme = theme;
      _defaultPort = port;
      _portController.text = port.toString();
      _loaded = true;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.surface,
        title: const Text('Settings', style: TextStyle(color: Colors.white)),
      ),
      body: !_loaded
          ? const Center(
              child: CircularProgressIndicator(color: AppColors.primary))
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                _sectionHeader('Terminal'),
                _card([
                  ListTile(
                    title: const Text('Font Size',
                        style: TextStyle(color: Colors.white)),
                    subtitle: Slider(
                      value: _fontSize,
                      min: 10,
                      max: 22,
                      divisions: 12,
                      activeColor: AppColors.primary,
                      label: _fontSize.toStringAsFixed(0),
                      onChanged: (v) {
                        setState(() => _fontSize = v);
                        SettingsService.setFontSize(v);
                      },
                    ),
                    trailing: Text(
                      _fontSize.toStringAsFixed(0),
                      style: const TextStyle(color: AppColors.textTertiary),
                    ),
                  ),
                  const Divider(color: AppColors.border, height: 1),
                  ListTile(
                    title: const Text('Color Theme',
                        style: TextStyle(color: Colors.white)),
                    trailing: DropdownButton<String>(
                      value: _theme,
                      dropdownColor: AppColors.surfaceAlt,
                      style: const TextStyle(color: Colors.white),
                      underline: const SizedBox(),
                      items: const [
                        DropdownMenuItem(value: 'dark', child: Text('Dark')),
                        DropdownMenuItem(
                            value: 'dracula', child: Text('Dracula')),
                        DropdownMenuItem(
                            value: 'solarized', child: Text('Solarized')),
                        DropdownMenuItem(value: 'light', child: Text('Light')),
                      ],
                      onChanged: (v) {
                        setState(() => _theme = v!);
                        SettingsService.setTheme(v!);
                      },
                    ),
                  ),
                  const Divider(color: AppColors.border, height: 1),
                  ListTile(
                    title: const Text('Keyboard Layout',
                        style: TextStyle(color: Colors.white)),
                    trailing: const Icon(Icons.chevron_right_rounded,
                        color: AppColors.textMuted),
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const KeyboardSettingsScreen(),
                      ),
                    ),
                  ),
                ]),
                const SizedBox(height: 16),
                _sectionHeader('Defaults'),
                _card([
                  ListTile(
                    title: const Text('Default SSH Port',
                        style: TextStyle(color: Colors.white)),
                    trailing: SizedBox(
                      width: 60,
                      child: TextField(
                        controller: _portController,
                        style: const TextStyle(color: Colors.white),
                        keyboardType: TextInputType.number,
                        textAlign: TextAlign.center,
                        decoration: const InputDecoration(
                          border: InputBorder.none,
                          contentPadding: EdgeInsets.zero,
                        ),
                        onChanged: (v) {
                          final port = int.tryParse(v) ?? 22;
                          setState(() => _defaultPort = port);
                          SettingsService.setDefaultPort(port);
                        },
                      ),
                    ),
                  ),
                ]),
                const SizedBox(height: 16),
                _sectionHeader('AI Assistant'),
                _card([
                  ListTile(
                    title: const Text('AI Settings',
                        style: TextStyle(color: Colors.white)),
                    subtitle: const Text('Configure API keys & providers',
                        style: TextStyle(
                            color: AppColors.textMuted, fontSize: 12)),
                    trailing: const Icon(Icons.chevron_right_rounded,
                        color: AppColors.textMuted),
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                          builder: (_) => const AiSettingsScreen()),
                    ),
                  ),
                ]),
                const SizedBox(height: 16),
                _sectionHeader('About'),
                _card([
                  const ListTile(
                    title:
                        Text('Version', style: TextStyle(color: Colors.white)),
                    trailing: Text('1.0.0',
                        style: TextStyle(color: AppColors.textTertiary)),
                  ),
                  const Divider(color: AppColors.border, height: 1),
                  const ListTile(
                    title: Text('Built with Flutter + dartssh2',
                        style:
                            TextStyle(color: AppColors.textTertiary, fontSize: 12)),
                  ),
                ]),
              ],
            ),
    );
  }

  Widget _sectionHeader(String title) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Text(
          title.toUpperCase(),
          style: const TextStyle(
              color: AppColors.textMuted,
              fontSize: 11,
              letterSpacing: 1.2,
              fontWeight: FontWeight.bold),
        ),
      );

  Widget _card(List<Widget> children) => Container(
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.border),
        ),
        child: Column(children: children),
      );
}
