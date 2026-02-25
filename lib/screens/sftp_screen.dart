import 'package:flutter/material.dart';
import 'package:dartssh2/dartssh2.dart';
import '../models/host.dart';
import '../services/ssh_service.dart';
import '../theme/app_colors.dart';

class SftpScreen extends StatefulWidget {
  final Host host;
  final SSHClient? client;

  const SftpScreen({super.key, required this.host, this.client});

  @override
  State<SftpScreen> createState() => _SftpScreenState();
}

class _SftpScreenState extends State<SftpScreen> {
  SSHClient? _client;
  SftpClient? _sftp;
  List<SftpName> _files = [];
  String _currentPath = '/';
  bool _loading = true;
  String? _error;
  bool _ownClient = false;

  @override
  void initState() {
    super.initState();
    _initialize();
  }

  Future<void> _initialize() async {
    try {
      if (widget.client != null) {
        _client = widget.client;
      } else {
        final session = await SshService.connect(widget.host);
        _client = session.client;
        _ownClient = true;
      }
      _sftp = await SshService.openSftp(_client!);
      await _listDir('/');
    } catch (e) {
      if (mounted) setState(() { _error = e.toString(); _loading = false; });
    }
  }

  Future<void> _listDir(String path) async {
    setState(() { _loading = true; _error = null; });
    try {
      final dir = await _sftp!.listdir(path);
      dir.sort((a, b) {
        final aIsDir = a.attr.type == SftpFileType.directory;
        final bIsDir = b.attr.type == SftpFileType.directory;
        if (aIsDir != bIsDir) return aIsDir ? -1 : 1;
        return a.filename.compareTo(b.filename);
      });
      setState(() {
        _files = dir.where((f) => f.filename != '.').toList();
        _currentPath = path;
        _loading = false;
      });
    } catch (e) {
      setState(() { _error = e.toString(); _loading = false; });
    }
  }

  void _navigate(SftpName entry) {
    if (entry.attr.type == SftpFileType.directory) {
      final target = entry.filename == '..'
          ? _parentPath()
          : '$_currentPath/${entry.filename}'.replaceAll('//', '/');
      _listDir(target);
    }
  }

  String _parentPath() {
    if (_currentPath == '/') return '/';
    final parts = _currentPath.split('/')..removeLast();
    return parts.isEmpty ? '/' : parts.join('/');
  }

  @override
  void dispose() {
    _sftp?.close();
    if (_ownClient) _client?.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.surface,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(widget.host.label,
                style: const TextStyle(color: Colors.white, fontSize: 14)),
            Text(_currentPath,
                style: const TextStyle(color: AppColors.textTertiary, fontSize: 11)),
          ],
        ),
      ),
      body: _loading
          ? const Center(
              child: CircularProgressIndicator(color: AppColors.primary))
          : _error != null
              ? Center(
                  child: Text(_error!,
                      style: const TextStyle(color: AppColors.error)))
              : ListView.builder(
                  itemCount: _files.length,
                  itemBuilder: (ctx, i) {
                    final f = _files[i];
                    final isDir = f.attr.type == SftpFileType.directory;
                    return ListTile(
                      leading: Icon(
                        isDir
                            ? Icons.folder_rounded
                            : Icons.insert_drive_file_rounded,
                        color: isDir
                            ? AppColors.warning
                            : AppColors.textTertiary,
                      ),
                      title: Text(f.filename,
                          style: const TextStyle(color: Colors.white)),
                      subtitle: isDir
                          ? null
                          : Text(
                              _formatSize(f.attr.size ?? 0),
                              style: const TextStyle(
                                  color: AppColors.textMuted, fontSize: 12),
                            ),
                      onTap: () => _navigate(f),
                    );
                  },
                ),
    );
  }

  String _formatSize(int bytes) {
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }
}
