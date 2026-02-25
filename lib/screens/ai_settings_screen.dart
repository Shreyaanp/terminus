import 'package:flutter/material.dart';
import '../services/ai_service.dart';
import '../services/ai_settings_service.dart';
import '../theme/app_colors.dart';
import 'ollama_models_screen.dart';
import 'on_device_models_screen.dart';
import '../services/on_device_model_service.dart';

class AiSettingsScreen extends StatefulWidget {
  const AiSettingsScreen({super.key});

  @override
  State<AiSettingsScreen> createState() => _AiSettingsScreenState();
}

class _AiSettingsScreenState extends State<AiSettingsScreen> {
  AiProviderType? _activeProvider;
  final _claudeKey = TextEditingController();
  final _openaiKey = TextEditingController();
  final _geminiKey = TextEditingController();
  final _ollamaUrl = TextEditingController(text: 'http://localhost:11434');
  final _hfToken = TextEditingController();
  String? _selectedModel;
  bool _loading = true;
  bool _testing = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _claudeKey.dispose();
    _openaiKey.dispose();
    _geminiKey.dispose();
    _ollamaUrl.dispose();
    _hfToken.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final provider = await AiSettingsService.getActiveProvider();
    final model = await AiSettingsService.getModel();
    final claudeKey = await AiSettingsService.getApiKey('claude');
    final openaiKey = await AiSettingsService.getApiKey('openai');
    final geminiKey = await AiSettingsService.getApiKey('gemini');
    final ollamaUrl = await AiSettingsService.getOllamaUrl();
    final hfToken = await OnDeviceModelService.getHfToken();

    setState(() {
      _activeProvider = provider;
      _selectedModel = model;
      _claudeKey.text = claudeKey ?? '';
      _openaiKey.text = openaiKey ?? '';
      _geminiKey.text = geminiKey ?? '';
      _ollamaUrl.text = ollamaUrl;
      _hfToken.text = hfToken ?? '';
      _loading = false;
    });
  }

  Future<void> _testConnection() async {
    setState(() => _testing = true);
    final provider = await AiSettingsService.buildActiveProvider();
    if (provider == null) {
      _showSnack('No provider configured', isError: true);
      setState(() => _testing = false);
      return;
    }
    final ok = await provider.testConnection();
    _showSnack(ok ? 'Connection successful!' : 'Connection failed',
        isError: !ok);
    setState(() => _testing = false);
  }

  void _showSnack(String msg, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(msg),
      backgroundColor: isError ? AppColors.error : AppColors.primaryGreen,
    ));
  }

  Future<void> _selectProvider(AiProviderType type) async {
    await AiSettingsService.setActiveProvider(type);
    setState(() => _activeProvider = type);
  }

  Future<void> _saveApiKey(String providerId, String key) async {
    if (key.isEmpty) {
      await AiSettingsService.deleteApiKey(providerId);
    } else {
      await AiSettingsService.setApiKey(providerId, key);
    }
  }

  Future<void> _saveHfToken(String token) async {
    if (token.isEmpty) {
      await OnDeviceModelService.deleteHfToken();
    } else {
      await OnDeviceModelService.setHfToken(token);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.surface,
        title:
            const Text('AI Assistant', style: TextStyle(color: Colors.white)),
      ),
      body: _loading
          ? const Center(
              child: CircularProgressIndicator(color: AppColors.primary))
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                _sectionHeader('Provider'),
                _card([
                  _providerTile(AiProviderType.claude, 'Claude (Anthropic)'),
                  const Divider(color: AppColors.border, height: 1),
                  _providerTile(AiProviderType.openai, 'OpenAI'),
                  const Divider(color: AppColors.border, height: 1),
                  _providerTile(AiProviderType.gemini, 'Gemini (Google)'),
                  const Divider(color: AppColors.border, height: 1),
                  _providerTile(AiProviderType.ollama, 'Ollama (Local)'),
                  const Divider(color: AppColors.border, height: 1),
                  _providerTile(
                      AiProviderType.onDeviceGemma, 'On-Device (Gemma)'),
                ]),
                const SizedBox(height: 16),
                if (_activeProvider == AiProviderType.claude) ...[
                  _sectionHeader('Claude API Key'),
                  _apiKeyField(_claudeKey, 'sk-ant-...', 'claude'),
                ],
                if (_activeProvider == AiProviderType.openai) ...[
                  _sectionHeader('OpenAI API Key'),
                  _apiKeyField(_openaiKey, 'sk-...', 'openai'),
                ],
                if (_activeProvider == AiProviderType.gemini) ...[
                  _sectionHeader('Gemini API Key'),
                  _apiKeyField(_geminiKey, 'AIza...', 'gemini'),
                ],
                if (_activeProvider == AiProviderType.ollama) ...[
                  _sectionHeader('Ollama Server'),
                  _card([
                    Padding(
                      padding: const EdgeInsets.all(12),
                      child: TextField(
                        controller: _ollamaUrl,
                        style: const TextStyle(color: Colors.white),
                        decoration: InputDecoration(
                          labelText: 'Server URL',
                          labelStyle:
                              const TextStyle(color: AppColors.textTertiary),
                          hintText: 'http://192.168.1.x:11434',
                          hintStyle:
                              const TextStyle(color: AppColors.textMuted),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(8),
                            borderSide:
                                const BorderSide(color: AppColors.border),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(8),
                            borderSide:
                                const BorderSide(color: AppColors.primary),
                          ),
                          filled: true,
                          fillColor: AppColors.surfaceAlt,
                        ),
                        onChanged: (v) => AiSettingsService.setOllamaUrl(v),
                      ),
                    ),
                    const Divider(color: AppColors.border, height: 1),
                    ListTile(
                      title: const Text('Manage Models',
                          style: TextStyle(color: Colors.white)),
                      trailing: const Icon(Icons.chevron_right_rounded,
                          color: AppColors.textMuted),
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) =>
                              OllamaModelsScreen(baseUrl: _ollamaUrl.text),
                        ),
                      ),
                    ),
                  ]),
                ],
                if (_activeProvider == AiProviderType.onDeviceGemma) ...[
                  _sectionHeader('On-Device Gemma'),
                  _card([
                    ListTile(
                      title: const Text('Manage Models',
                          style: TextStyle(color: Colors.white)),
                      subtitle: const Text('Download Gemma, SmolLM models',
                          style: TextStyle(
                              color: AppColors.textMuted, fontSize: 12)),
                      trailing: const Icon(Icons.chevron_right_rounded,
                          color: AppColors.textMuted),
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const OnDeviceModelsScreen(
                              backend: OnDeviceBackend.gemma),
                        ),
                      ),
                    ),
                  ]),
                ],
                if (_activeProvider == AiProviderType.onDeviceGemma) ...[
                  const SizedBox(height: 12),
                  _sectionHeader('HuggingFace Token'),
                  _card([
                    Padding(
                      padding: const EdgeInsets.all(12),
                      child: TextField(
                        controller: _hfToken,
                        obscureText: true,
                        style: const TextStyle(color: Colors.white),
                        decoration: InputDecoration(
                          labelText: 'Token (for gated models)',
                          labelStyle:
                              const TextStyle(color: AppColors.textTertiary),
                          hintText: 'hf_...',
                          hintStyle:
                              const TextStyle(color: AppColors.textMuted),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(8),
                            borderSide:
                                const BorderSide(color: AppColors.border),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(8),
                            borderSide:
                                const BorderSide(color: AppColors.primary),
                          ),
                          filled: true,
                          fillColor: AppColors.surfaceAlt,
                        ),
                        onChanged: (v) => _saveHfToken(v),
                      ),
                    ),
                    const Padding(
                      padding: EdgeInsets.fromLTRB(12, 0, 12, 12),
                      child: Text(
                        'Required for Gemma models. Get one at huggingface.co/settings/tokens '
                        'and accept the Gemma license first.',
                        style:
                            TextStyle(color: AppColors.textMuted, fontSize: 11),
                      ),
                    ),
                  ]),
                ],
                if (_activeProvider != AiProviderType.onDeviceGemma) ...[
                const SizedBox(height: 16),
                _sectionHeader('Model'),
                _card([
                  Padding(
                    padding: const EdgeInsets.all(12),
                    child: TextField(
                      controller:
                          TextEditingController(text: _selectedModel ?? ''),
                      style: const TextStyle(color: Colors.white),
                      decoration: InputDecoration(
                        labelText: 'Model name',
                        labelStyle:
                            const TextStyle(color: AppColors.textTertiary),
                        hintText: _modelHint(),
                        hintStyle: const TextStyle(color: AppColors.textMuted),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8),
                          borderSide:
                              const BorderSide(color: AppColors.border),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8),
                          borderSide:
                              const BorderSide(color: AppColors.primary),
                        ),
                        filled: true,
                        fillColor: AppColors.surfaceAlt,
                      ),
                      onChanged: (v) {
                        _selectedModel = v;
                        AiSettingsService.setModel(v);
                      },
                    ),
                  ),
                ]),
                ],
                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: _testing ? null : _testConnection,
                    icon: _testing
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(
                                strokeWidth: 2, color: Colors.white),
                          )
                        : const Icon(Icons.wifi_tethering_rounded),
                    label: Text(_testing ? 'Testing...' : 'Test Connection'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10)),
                    ),
                  ),
                ),
              ],
            ),
    );
  }

  String _modelHint() {
    switch (_activeProvider) {
      case AiProviderType.claude:
        return 'claude-sonnet-4-20250514';
      case AiProviderType.openai:
        return 'gpt-4o-mini';
      case AiProviderType.gemini:
        return 'gemini-2.0-flash';
      case AiProviderType.ollama:
        return 'llama3.2:1b';
      case AiProviderType.onDeviceGemma:
        return 'gemma-3-1b-it';
      default:
        return 'Select a provider first';
    }
  }

  Widget _providerTile(AiProviderType type, String label) {
    final selected = _activeProvider == type;
    return ListTile(
      title: Text(label, style: const TextStyle(color: Colors.white)),
      trailing: selected
          ? const Icon(Icons.check_circle_rounded, color: AppColors.primary)
          : const Icon(Icons.radio_button_off_rounded,
              color: AppColors.textMuted),
      onTap: () => _selectProvider(type),
    );
  }

  Widget _apiKeyField(
      TextEditingController ctrl, String hint, String providerId) {
    return _card([
      Padding(
        padding: const EdgeInsets.all(12),
        child: TextField(
          controller: ctrl,
          obscureText: true,
          style: const TextStyle(color: Colors.white),
          decoration: InputDecoration(
            labelText: 'API Key',
            labelStyle: const TextStyle(color: AppColors.textTertiary),
            hintText: hint,
            hintStyle: const TextStyle(color: AppColors.textMuted),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: const BorderSide(color: AppColors.border),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: const BorderSide(color: AppColors.primary),
            ),
            filled: true,
            fillColor: AppColors.surfaceAlt,
          ),
          onChanged: (v) => _saveApiKey(providerId, v),
        ),
      ),
    ]);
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
