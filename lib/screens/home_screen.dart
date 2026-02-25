import 'package:flutter/material.dart';
import '../models/host.dart';
import '../services/db_service.dart';
import '../services/wol_service.dart';
import '../theme/app_colors.dart';
import 'terminal_screen.dart';
import 'vnc_screen.dart';
import 'add_host_screen.dart';
import 'key_manager_screen.dart';
import 'settings_screen.dart';
import 'local_terminal_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  List<Host> _hosts = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadHosts();
  }

  Future<void> _loadHosts() async {
    final hosts = await DbService.getHosts();
    setState(() {
      _hosts = hosts;
      _loading = false;
    });
  }

  void _connect(Host host) {
    if (host.type == HostType.ssh) {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => TerminalScreen(host: host)),
      ).then((_) => _loadHosts());
    } else {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => VncScreen(host: host)),
      ).then((_) => _loadHosts());
    }
  }

  Future<void> _deleteHost(Host host) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Host'),
        content: Text('Delete "${host.label}"?'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel')),
          TextButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Delete', style: TextStyle(color: Colors.red))),
        ],
      ),
    );
    if (confirmed == true) {
      await DbService.deleteHost(host.id);
      _loadHosts();
    }
  }

  Future<void> _wakeHost(Host host) async {
    if (host.macAddress == null || host.macAddress!.isEmpty) return;
    try {
      await WolService.wake(host.macAddress!);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text('Wake packet sent to ${host.label}'),
          backgroundColor: AppColors.primaryGreen,
        ));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text('Wake failed: $e'),
          backgroundColor: AppColors.error,
        ));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.surface,
        title: const Text(
          'Terminus',
          style: TextStyle(
            color: AppColors.textPrimary,
            fontWeight: FontWeight.bold,
            letterSpacing: 1.5,
          ),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.terminal_rounded, color: AppColors.textSecondary),
            tooltip: 'Local Terminal',
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const LocalTerminalScreen()),
            ),
          ),
          IconButton(
            icon: const Icon(Icons.vpn_key_rounded, color: AppColors.textSecondary),
            tooltip: 'Key Manager',
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const KeyManagerScreen()),
            ),
          ),
          IconButton(
            icon: const Icon(Icons.settings_rounded, color: AppColors.textSecondary),
            tooltip: 'Settings',
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const SettingsScreen()),
            ),
          ),
        ],
      ),
      body: _loading
          ? const Center(
              child: CircularProgressIndicator(color: AppColors.primary))
          : _hosts.isEmpty
              ? _buildEmpty()
              : _buildHostList(),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () async {
          await Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const AddHostScreen()),
          );
          _loadHosts();
        },
        backgroundColor: AppColors.buttonGreen,
        icon: const Icon(Icons.add),
        label: const Text('New Host'),
      ),
    );
  }

  Widget _buildEmpty() {
    return const Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.terminal_rounded, size: 72, color: AppColors.border),
          SizedBox(height: 16),
          Text(
            'No hosts yet',
            style: TextStyle(color: AppColors.textMuted, fontSize: 18),
          ),
          SizedBox(height: 8),
          Text(
            'Tap + to add your first SSH or VNC host',
            style: TextStyle(color: AppColors.textDisabled, fontSize: 14),
          ),
        ],
      ),
    );
  }

  Widget _buildHostList() {
    return ListView.builder(
      padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 12),
      itemCount: _hosts.length,
      itemBuilder: (ctx, i) {
        final host = _hosts[i];
        return _HostTile(
          host: host,
          onTap: () => _connect(host),
          onWake: host.macAddress != null ? () => _wakeHost(host) : null,
          onEdit: () async {
            await Navigator.push(
              context,
              MaterialPageRoute(
                  builder: (_) => AddHostScreen(existing: host)),
            );
            _loadHosts();
          },
          onDelete: () => _deleteHost(host),
        );
      },
    );
  }
}

class _HostTile extends StatelessWidget {
  final Host host;
  final VoidCallback onTap;
  final VoidCallback? onWake;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const _HostTile({
    required this.host,
    required this.onTap,
    this.onWake,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final isVnc = host.type == HostType.vnc;
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 4),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: ListTile(
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        leading: Container(
          width: 42,
          height: 42,
          decoration: BoxDecoration(
            color: isVnc
                ? AppColors.vncIconBg.withAlpha(204)
                : AppColors.sshIconBg.withAlpha(204),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(
            isVnc ? Icons.desktop_windows_rounded : Icons.terminal_rounded,
            color: isVnc ? AppColors.vncIcon : AppColors.sshIcon,
            size: 22,
          ),
        ),
        title: Text(
          host.label,
          style: const TextStyle(
              color: AppColors.textPrimary, fontWeight: FontWeight.w600),
        ),
        subtitle: Text(
          '${host.username}@${host.hostname}:${host.port}',
          style: const TextStyle(color: AppColors.textTertiary, fontSize: 12),
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (onWake != null)
              IconButton(
                icon: const Icon(Icons.power_settings_new_rounded,
                    size: 18, color: AppColors.warning),
                tooltip: 'Wake',
                onPressed: onWake,
              ),
            IconButton(
              icon: const Icon(Icons.edit_rounded,
                  size: 18, color: AppColors.textMuted),
              onPressed: onEdit,
            ),
            IconButton(
              icon: const Icon(Icons.delete_rounded,
                  size: 18, color: AppColors.error),
              onPressed: onDelete,
            ),
          ],
        ),
        onTap: onTap,
      ),
    );
  }
}
