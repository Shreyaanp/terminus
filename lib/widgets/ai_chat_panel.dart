import 'package:flutter/material.dart';
import 'package:uuid/uuid.dart';
import 'package:xterm/xterm.dart';
import '../models/chat_message.dart';
import '../models/host.dart';
import '../services/ai_service.dart';
import '../services/ai_settings_service.dart';
import '../services/db_service.dart';
import '../theme/app_colors.dart';

class AiChatPanel extends StatefulWidget {
  final Host host;
  final Terminal terminal;

  const AiChatPanel({
    super.key,
    required this.host,
    required this.terminal,
  });

  @override
  State<AiChatPanel> createState() => _AiChatPanelState();
}

class _AiChatPanelState extends State<AiChatPanel> {
  final _inputController = TextEditingController();
  final _scrollController = ScrollController();
  final _sessionId = const Uuid().v4();
  final List<ChatMessage> _messages = [];
  AiProvider? _provider;
  String? _model;
  bool _loading = true;
  bool _streaming = false;
  String _streamBuffer = '';

  @override
  void initState() {
    super.initState();
    _loadProvider();
    _loadHistory();
  }

  @override
  void dispose() {
    _inputController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _loadProvider() async {
    final provider = await AiSettingsService.buildActiveProvider();
    final model = await AiSettingsService.getModel();
    if (mounted) {
      setState(() {
        _provider = provider;
        _model = model;
        _loading = false;
      });
    }
  }

  Future<void> _loadHistory() async {
    final messages =
        await DbService.getChatMessages(widget.host.id, _sessionId);
    if (mounted && messages.isNotEmpty) {
      setState(() => _messages.addAll(messages));
    }
  }

  String _getTerminalContext() {
    final buffer = widget.terminal.buffer;
    final lines = <String>[];
    final start = (buffer.lines.length - 50).clamp(0, buffer.lines.length);
    for (int i = start; i < buffer.lines.length; i++) {
      final line = buffer.lines[i];
      lines.add(line.getText());
    }
    return lines.join('\n').trimRight();
  }

  List<AiMessage> _buildMessages(String userPrompt) {
    final termContext = _getTerminalContext();
    final aiMessages = <AiMessage>[
      AiMessage(
        role: 'system',
        content: '''You are a terminal assistant for an SSH session.
Host: ${widget.host.label} (${widget.host.username}@${widget.host.hostname})
Connection type: ${widget.host.type.name}

Current terminal output (last 50 lines):
```
$termContext
```

Help the user with commands, troubleshooting, and system administration.
When suggesting commands, wrap them in a code block with ```bash markers.
Keep responses concise and practical.''',
      ),
    ];

    for (final msg in _messages) {
      if (msg.role != 'system') {
        aiMessages.add(AiMessage(role: msg.role, content: msg.content));
      }
    }

    aiMessages.add(AiMessage(role: 'user', content: userPrompt));
    return aiMessages;
  }

  Future<void> _send() async {
    final text = _inputController.text.trim();
    if (text.isEmpty || _provider == null || _model == null) return;

    _inputController.clear();

    final userMsg = ChatMessage(
      hostId: widget.host.id,
      sessionId: _sessionId,
      role: 'user',
      content: text,
    );
    setState(() => _messages.add(userMsg));
    await DbService.saveChatMessage(userMsg);
    _scrollToBottom();

    setState(() {
      _streaming = true;
      _streamBuffer = '';
    });

    try {
      final aiMessages = _buildMessages(text);
      await for (final token
          in _provider!.streamCompletion(messages: aiMessages, model: _model!)) {
        if (!mounted) return;
        setState(() => _streamBuffer += token);
        _scrollToBottom();
      }

      final assistantMsg = ChatMessage(
        hostId: widget.host.id,
        sessionId: _sessionId,
        role: 'assistant',
        content: _streamBuffer,
      );
      setState(() {
        _messages.add(assistantMsg);
        _streamBuffer = '';
        _streaming = false;
      });
      await DbService.saveChatMessage(assistantMsg);
    } catch (e) {
      if (mounted) {
        setState(() {
          _streamBuffer = '';
          _streaming = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text('AI error: $e'),
          backgroundColor: AppColors.error,
        ));
      }
    }
  }

  void _runCommand(String command) {
    widget.terminal.paste('$command\n');
    Navigator.pop(context);
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 150),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      child: Column(
        children: [
          // Handle bar
          Container(
            margin: const EdgeInsets.only(top: 8),
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: AppColors.border,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          // Header
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Row(
              children: [
                const Icon(Icons.smart_toy_rounded,
                    color: AppColors.primary, size: 20),
                const SizedBox(width: 8),
                const Text('AI Assistant',
                    style: TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.bold)),
                const Spacer(),
                if (_provider == null && !_loading)
                  const Text('No provider configured',
                      style: TextStyle(
                          color: AppColors.warning, fontSize: 11)),
              ],
            ),
          ),
          const Divider(color: AppColors.border, height: 1),
          // Messages
          Expanded(
            child: _loading
                ? const Center(
                    child:
                        CircularProgressIndicator(color: AppColors.primary))
                : ListView.builder(
                    controller: _scrollController,
                    padding: const EdgeInsets.all(12),
                    itemCount: _messages.length + (_streaming ? 1 : 0),
                    itemBuilder: (ctx, i) {
                      if (i < _messages.length) {
                        return _ChatBubble(
                          message: _messages[i],
                          onRunCommand: _runCommand,
                        );
                      }
                      // Streaming message
                      return _ChatBubble(
                        message: ChatMessage(
                          hostId: widget.host.id,
                          sessionId: _sessionId,
                          role: 'assistant',
                          content: _streamBuffer,
                        ),
                        onRunCommand: _runCommand,
                        isStreaming: true,
                      );
                    },
                  ),
          ),
          // Input
          Container(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
            decoration: const BoxDecoration(
              color: AppColors.surface,
              border: Border(top: BorderSide(color: AppColors.border)),
            ),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _inputController,
                    style: const TextStyle(color: Colors.white),
                    minLines: 1,
                    maxLines: 3,
                    decoration: InputDecoration(
                      hintText: 'Ask about commands, errors...',
                      hintStyle:
                          const TextStyle(color: AppColors.textMuted),
                      contentPadding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 10),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(20),
                        borderSide:
                            const BorderSide(color: AppColors.border),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(20),
                        borderSide:
                            const BorderSide(color: AppColors.primary),
                      ),
                      filled: true,
                      fillColor: AppColors.surfaceAlt,
                    ),
                    onSubmitted: (_) => _send(),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton(
                  onPressed: _streaming ? null : _send,
                  icon: Icon(
                    Icons.send_rounded,
                    color:
                        _streaming ? AppColors.textMuted : AppColors.primary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ChatBubble extends StatelessWidget {
  final ChatMessage message;
  final void Function(String command) onRunCommand;
  final bool isStreaming;

  const _ChatBubble({
    required this.message,
    required this.onRunCommand,
    this.isStreaming = false,
  });

  @override
  Widget build(BuildContext context) {
    final isUser = message.role == 'user';
    return Align(
      alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.all(12),
        constraints:
            BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.8),
        decoration: BoxDecoration(
          color: isUser ? AppColors.primary.withAlpha(40) : AppColors.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isUser
                ? AppColors.primary.withAlpha(80)
                : AppColors.border,
          ),
        ),
        child: _buildContent(),
      ),
    );
  }

  Widget _buildContent() {
    final text = message.content;
    if (text.isEmpty && isStreaming) {
      return const SizedBox(
        height: 16,
        width: 16,
        child:
            CircularProgressIndicator(strokeWidth: 2, color: AppColors.primary),
      );
    }

    // Parse code blocks for "Run" buttons
    final parts = _parseCodeBlocks(text);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: parts,
    );
  }

  List<Widget> _parseCodeBlocks(String text) {
    final widgets = <Widget>[];
    final codeBlockPattern = RegExp(r'```(?:bash|sh|shell)?\n([\s\S]*?)```');
    int lastEnd = 0;

    for (final match in codeBlockPattern.allMatches(text)) {
      // Text before code block
      if (match.start > lastEnd) {
        widgets.add(Text(
          text.substring(lastEnd, match.start).trim(),
          style: const TextStyle(color: AppColors.textSecondary, fontSize: 14),
        ));
      }

      final code = match.group(1)?.trim() ?? '';
      widgets.add(Container(
        margin: const EdgeInsets.symmetric(vertical: 6),
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: AppColors.surfaceAlt,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: AppColors.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              code,
              style: const TextStyle(
                color: AppColors.primaryGreen,
                fontFamily: 'monospace',
                fontSize: 13,
              ),
            ),
            const SizedBox(height: 6),
            Align(
              alignment: Alignment.centerRight,
              child: GestureDetector(
                onTap: () => onRunCommand(code),
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: AppColors.primaryGreen.withAlpha(40),
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(
                        color: AppColors.primaryGreen.withAlpha(80)),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.play_arrow_rounded,
                          color: AppColors.primaryGreen, size: 14),
                      SizedBox(width: 4),
                      Text('Run',
                          style: TextStyle(
                              color: AppColors.primaryGreen, fontSize: 12)),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ));

      lastEnd = match.end;
    }

    // Remaining text after last code block
    if (lastEnd < text.length) {
      final remaining = text.substring(lastEnd).trim();
      if (remaining.isNotEmpty) {
        widgets.add(Text(
          remaining,
          style:
              const TextStyle(color: AppColors.textSecondary, fontSize: 14),
        ));
      }
    }

    if (widgets.isEmpty) {
      widgets.add(Text(
        text,
        style: const TextStyle(color: AppColors.textSecondary, fontSize: 14),
      ));
    }

    return widgets;
  }
}
