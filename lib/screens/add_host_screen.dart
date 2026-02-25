import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../models/host.dart';
import '../models/ssh_key.dart';
import '../services/db_service.dart';
import '../theme/app_colors.dart';

class AddHostScreen extends StatefulWidget {
  final Host? existing;

  const AddHostScreen({super.key, this.existing});

  @override
  State<AddHostScreen> createState() => _AddHostScreenState();
}

class _AddHostScreenState extends State<AddHostScreen> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _label;
  late TextEditingController _hostname;
  late TextEditingController _port;
  late TextEditingController _username;
  late TextEditingController _password;
  late TextEditingController _macAddress;
  HostType _type = HostType.ssh;
  String? _selectedKeyId;
  List<SshKey> _keys = [];
  bool _useKey = false;

  @override
  void initState() {
    super.initState();
    final h = widget.existing;
    _label = TextEditingController(text: h?.label ?? '');
    _hostname = TextEditingController(text: h?.hostname ?? '');
    _port = TextEditingController(
      text: h != null ? h.port.toString() : (_type == HostType.vnc ? '5900' : '22'),
    );
    _username = TextEditingController(text: h?.username ?? '');
    _password = TextEditingController(text: h?.password ?? '');
    _macAddress = TextEditingController(text: h?.macAddress ?? '');
    _type = h?.type ?? HostType.ssh;
    _selectedKeyId = h?.keyId;
    _useKey = h?.keyId != null;
    _loadKeys();
  }

  Future<void> _loadKeys() async {
    final keys = await DbService.getKeys();
    setState(() => _keys = keys);
  }

  @override
  void dispose() {
    _label.dispose();
    _hostname.dispose();
    _port.dispose();
    _username.dispose();
    _password.dispose();
    _macAddress.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final host = Host(
      id: widget.existing?.id,
      label: _label.text.trim(),
      hostname: _hostname.text.trim(),
      port: int.parse(_port.text.trim()),
      username: _username.text.trim(),
      password: _useKey ? null : _password.text,
      keyId: _useKey ? _selectedKeyId : null,
      type: _type,
      macAddress: _macAddress.text.trim().isEmpty
          ? null
          : _macAddress.text.trim(),
    );
    await DbService.saveHost(host);
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.surface,
        title: Text(
          widget.existing == null ? 'New Host' : 'Edit Host',
          style: const TextStyle(color: Colors.white),
        ),
        actions: [
          TextButton(
            onPressed: _save,
            child: const Text('Save',
                style: TextStyle(
                    color: AppColors.primary, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _section('Type'),
              Row(
                children: HostType.values.map((t) {
                  final selected = _type == t;
                  return Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(t.name.toUpperCase()),
                      selected: selected,
                      selectedColor: AppColors.buttonGreen,
                      labelStyle: TextStyle(
                          color: selected ? Colors.white : AppColors.textTertiary),
                      onSelected: (v) {
                        if (v) {
                          setState(() {
                            _type = t;
                            _port.text = t == HostType.ssh ? '22' : '5900';
                            if (t == HostType.vnc) _useKey = false;
                          });
                        }
                      },
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 16),
              _section('Connection'),
              _field('Label', _label, hint: 'My Server'),
              _field('Hostname / IP', _hostname, hint: '192.168.1.1'),
              _field('Port', _port,
                  hint: '22',
                  keyboard: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly]),
              _field('Username', _username, hint: 'root'),
              const SizedBox(height: 16),
              _section('Authentication'),
              if (_type == HostType.ssh) ...[
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Use SSH Key',
                      style: TextStyle(color: Colors.white)),
                  value: _useKey,
                  activeThumbColor: AppColors.primary,
                  onChanged: (v) => setState(() => _useKey = v),
                ),
                if (_useKey)
                  _keys.isEmpty
                      ? const Text('No keys found. Add one in Key Manager.',
                          style: TextStyle(color: AppColors.warning))
                      : DropdownButtonFormField<String>(
                          initialValue: _selectedKeyId,
                          dropdownColor: AppColors.surfaceAlt,
                          style: const TextStyle(color: Colors.white),
                          decoration: _inputDecoration('Select Key'),
                          items: _keys
                              .map((k) => DropdownMenuItem(
                                    value: k.id,
                                    child: Text(k.label),
                                  ))
                              .toList(),
                          onChanged: (v) =>
                              setState(() => _selectedKeyId = v),
                          validator: (v) =>
                              v == null ? 'Select a key' : null,
                        )
                else
                  _field('Password', _password,
                      hint: '••••••••', obscure: true),
              ] else ...[
                _field('VNC Password', _password,
                    hint: '••••••••', obscure: true),
              ],
              const SizedBox(height: 16),
              _section('Wake-on-LAN (Optional)'),
              _optionalField('MAC Address', _macAddress,
                  hint: 'AA:BB:CC:DD:EE:FF'),
            ],
          ),
        ),
      ),
    );
  }

  Widget _section(String title) => Padding(
        padding: const EdgeInsets.only(bottom: 8, top: 4),
        child: Text(title.toUpperCase(),
            style: const TextStyle(
                color: AppColors.textMuted,
                fontSize: 11,
                letterSpacing: 1.2,
                fontWeight: FontWeight.bold)),
      );

  Widget _optionalField(String label, TextEditingController ctrl,
          {String? hint}) =>
      Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: TextFormField(
          controller: ctrl,
          style: const TextStyle(color: Colors.white),
          decoration: _inputDecoration(label).copyWith(hintText: hint),
        ),
      );

  Widget _field(
    String label,
    TextEditingController ctrl, {
    String? hint,
    bool obscure = false,
    TextInputType? keyboard,
    List<TextInputFormatter>? inputFormatters,
  }) =>
      Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: TextFormField(
          controller: ctrl,
          obscureText: obscure,
          keyboardType: keyboard,
          inputFormatters: inputFormatters,
          style: const TextStyle(color: Colors.white),
          decoration: _inputDecoration(label).copyWith(hintText: hint),
          validator: (v) =>
              (v == null || v.trim().isEmpty) ? '$label is required' : null,
        ),
      );

  InputDecoration _inputDecoration(String label) => InputDecoration(
        labelText: label,
        labelStyle: const TextStyle(color: AppColors.textTertiary),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(color: AppColors.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(color: AppColors.primary),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(color: AppColors.error),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(color: AppColors.error),
        ),
        filled: true,
        fillColor: AppColors.surface,
      );
}
