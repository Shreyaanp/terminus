import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../vnc/flutter_rfb.dart';
import '../models/host.dart';
import '../theme/app_colors.dart';
import '../widgets/vnc_keyboard_bar.dart';

class VncScreen extends StatefulWidget {
  final Host host;

  const VncScreen({super.key, required this.host});

  @override
  State<VncScreen> createState() => _VncScreenState();
}

class _VncScreenState extends State<VncScreen> {
  String? _error;
  bool _fullScreen = false;
  String? _vncPassword;
  bool _ready = false;
  bool _showKeyboard = false;
  bool _mouseMode = true; // true = mouse input, false = pan/zoom
  final _vncWidgetKey = GlobalKey<RemoteFrameBufferWidgetState>();

  @override
  void initState() {
    super.initState();
    // Allow landscape for VNC
    SystemChrome.setPreferredOrientations([
      DeviceOrientation.portraitUp,
      DeviceOrientation.landscapeLeft,
      DeviceOrientation.landscapeRight,
    ]);

    final password = widget.host.password;
    if (password != null && password.isNotEmpty) {
      _vncPassword = password;
      _ready = true;
    } else {
      WidgetsBinding.instance.addPostFrameCallback((_) => _promptPassword());
    }
  }

  @override
  void dispose() {
    // Restore portrait-only
    SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
    super.dispose();
  }

  Future<void> _promptPassword() async {
    final controller = TextEditingController();
    final password = await showDialog<String>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surface,
        title:
            const Text('VNC Password', style: TextStyle(color: Colors.white)),
        content: TextField(
          controller: controller,
          obscureText: true,
          autofocus: true,
          style: const TextStyle(color: Colors.white),
          decoration: const InputDecoration(
            hintText: 'Enter VNC password',
            hintStyle: TextStyle(color: AppColors.textMuted),
            enabledBorder: UnderlineInputBorder(
              borderSide: BorderSide(color: AppColors.border),
            ),
            focusedBorder: UnderlineInputBorder(
              borderSide: BorderSide(color: AppColors.primary),
            ),
          ),
          onSubmitted: (v) => Navigator.pop(ctx, v),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, controller.text),
            child: const Text('Connect',
                style: TextStyle(color: AppColors.primary)),
          ),
        ],
      ),
    );

    if (!mounted) return;

    if (password == null || password.isEmpty) {
      Navigator.pop(context);
      return;
    }

    setState(() {
      _vncPassword = password;
      _ready = true;
    });
  }

  void _onVncError(Object error) {
    debugPrint('VNC error: $error');
    if (mounted) {
      setState(() => _error = error.toString());
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: _fullScreen
          ? null
          : AppBar(
              backgroundColor: AppColors.surface,
              title: Text(
                '${widget.host.label} — VNC',
                style: const TextStyle(color: Colors.white, fontSize: 15),
              ),
              actions: [
                // Mouse / Pan mode toggle
                IconButton(
                  icon: Icon(
                    _mouseMode
                        ? Icons.mouse_rounded
                        : Icons.pan_tool_rounded,
                    color: _mouseMode
                        ? AppColors.primary
                        : AppColors.textSecondary,
                  ),
                  tooltip: _mouseMode ? 'Mouse Mode' : 'Pan Mode',
                  onPressed: () =>
                      setState(() => _mouseMode = !_mouseMode),
                ),
                // Keyboard toggle
                IconButton(
                  icon: Icon(
                    _showKeyboard
                        ? Icons.keyboard_hide_rounded
                        : Icons.keyboard_rounded,
                    color: AppColors.textSecondary,
                  ),
                  tooltip: 'Toggle Keyboard',
                  onPressed: () =>
                      setState(() => _showKeyboard = !_showKeyboard),
                ),
                // Fullscreen
                IconButton(
                  icon: const Icon(Icons.fullscreen_rounded,
                      color: AppColors.textSecondary),
                  tooltip: 'Fullscreen',
                  onPressed: () => setState(() => _fullScreen = true),
                ),
              ],
            ),
      body: Column(
        children: [
          Expanded(child: _buildBody()),
          if (_showKeyboard && _ready && _error == null)
            VncKeyboardBar(vncKey: _vncWidgetKey),
        ],
      ),
    );
  }

  Widget _buildBody() {
    if (_error != null) return _buildError();
    if (!_ready) return _buildConnecting();
    return _buildViewer();
  }

  Widget _buildConnecting() {
    return const Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          CircularProgressIndicator(color: AppColors.primary),
          SizedBox(height: 16),
          Text('Connecting to VNC...',
              style: TextStyle(color: AppColors.textTertiary)),
        ],
      ),
    );
  }

  Widget _buildError() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.error_rounded, color: AppColors.error, size: 48),
            const SizedBox(height: 16),
            Text(
              _error!,
              style: const TextStyle(color: AppColors.textSecondary),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            ElevatedButton.icon(
              icon: const Icon(Icons.refresh),
              label: const Text('Retry'),
              onPressed: () {
                setState(() {
                  _error = null;
                  _ready = true;
                });
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildViewer() {
    final vncWidget = RemoteFrameBufferWidget(
      key: _vncWidgetKey,
      hostName: widget.host.hostname,
      port: widget.host.type == HostType.vnc ? widget.host.port : 5900,
      password: _vncPassword,
      onError: _onVncError,
      connectingWidget: _buildConnecting(),
    );

    if (_mouseMode) {
      // Mouse mode — gestures go to VNC (tap, drag, right-click)
      return GestureDetector(
        onDoubleTap: () => setState(() => _fullScreen = !_fullScreen),
        child: vncWidget,
      );
    } else {
      // Pan/zoom mode — InteractiveViewer handles gestures
      return GestureDetector(
        onDoubleTap: () => setState(() => _fullScreen = !_fullScreen),
        child: InteractiveViewer(
          constrained: false,
          minScale: 0.3,
          maxScale: 5.0,
          child: vncWidget,
        ),
      );
    }
  }
}
