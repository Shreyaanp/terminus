import 'package:uuid/uuid.dart';

class SshKey {
  final String id;
  String label;
  String publicKey;
  // Private key stored securely via flutter_secure_storage, keyed by id

  SshKey({
    String? id,
    required this.label,
    required this.publicKey,
  }) : id = id ?? const Uuid().v4();

  Map<String, dynamic> toMap() => {
        'id': id,
        'label': label,
        'publicKey': publicKey,
      };

  factory SshKey.fromMap(Map<String, dynamic> map) => SshKey(
        id: map['id'],
        label: map['label'],
        publicKey: map['publicKey'],
      );
}
