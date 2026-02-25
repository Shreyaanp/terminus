import 'package:uuid/uuid.dart';

enum HostType { ssh, vnc }

class Host {
  final String id;
  String label;
  String hostname;
  int port;
  String username;
  String? password;
  String? keyId;
  HostType type;
  String? macAddress;

  Host({
    String? id,
    required this.label,
    required this.hostname,
    required this.port,
    required this.username,
    this.password,
    this.keyId,
    this.type = HostType.ssh,
    this.macAddress,
  }) : id = id ?? const Uuid().v4();

  Map<String, dynamic> toMap() => {
        'id': id,
        'label': label,
        'hostname': hostname,
        'port': port,
        'username': username,
        'password': null, // passwords stored in secure storage
        'keyId': keyId,
        'type': type.name,
        'macAddress': macAddress,
      };

  factory Host.fromMap(Map<String, dynamic> map) => Host(
        id: map['id'],
        label: map['label'],
        hostname: map['hostname'],
        port: map['port'],
        username: map['username'],
        password: map['password'],
        keyId: map['keyId'],
        type: HostType.values.firstWhere((e) => e.name == map['type'],
            orElse: () => HostType.ssh),
        macAddress: map['macAddress'],
      );

  Host copyWith({
    String? label,
    String? hostname,
    int? port,
    String? username,
    String? password,
    String? keyId,
    HostType? type,
    String? macAddress,
  }) =>
      Host(
        id: id,
        label: label ?? this.label,
        hostname: hostname ?? this.hostname,
        port: port ?? this.port,
        username: username ?? this.username,
        password: password ?? this.password,
        keyId: keyId ?? this.keyId,
        type: type ?? this.type,
        macAddress: macAddress ?? this.macAddress,
      );
}
