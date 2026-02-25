import 'package:uuid/uuid.dart';

class ChatMessage {
  final String id;
  final String hostId;
  final String sessionId;
  final String role; // 'system', 'user', 'assistant'
  final String content;
  final DateTime timestamp;

  ChatMessage({
    String? id,
    required this.hostId,
    required this.sessionId,
    required this.role,
    required this.content,
    DateTime? timestamp,
  })  : id = id ?? const Uuid().v4(),
        timestamp = timestamp ?? DateTime.now();

  Map<String, dynamic> toMap() => {
        'id': id,
        'hostId': hostId,
        'sessionId': sessionId,
        'role': role,
        'content': content,
        'timestamp': timestamp.millisecondsSinceEpoch,
      };

  factory ChatMessage.fromMap(Map<String, dynamic> map) => ChatMessage(
        id: map['id'] as String,
        hostId: map['hostId'] as String,
        sessionId: map['sessionId'] as String,
        role: map['role'] as String,
        content: map['content'] as String,
        timestamp:
            DateTime.fromMillisecondsSinceEpoch(map['timestamp'] as int),
      );
}
