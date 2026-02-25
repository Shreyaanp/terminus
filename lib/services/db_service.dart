import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import '../models/host.dart';
import '../models/ssh_key.dart';
import '../models/chat_message.dart';

class DbService {
  static const _storage = FlutterSecureStorage();
  static Database? _db;

  static String _passwordKey(String hostId) => 'host_password_$hostId';

  static Future<Database> get db async {
    _db ??= await _initDb();
    return _db!;
  }

  static Future<Database> _initDb() async {
    final dbPath = await getDatabasesPath();
    return openDatabase(
      join(dbPath, 'terminus.db'),
      version: 2,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE hosts (
            id TEXT PRIMARY KEY,
            label TEXT NOT NULL,
            hostname TEXT NOT NULL,
            port INTEGER NOT NULL,
            username TEXT NOT NULL,
            password TEXT,
            keyId TEXT,
            type TEXT NOT NULL,
            macAddress TEXT
          )
        ''');
        await db.execute('''
          CREATE TABLE ssh_keys (
            id TEXT PRIMARY KEY,
            label TEXT NOT NULL,
            publicKey TEXT NOT NULL
          )
        ''');
        await db.execute('''
          CREATE TABLE chat_messages (
            id TEXT PRIMARY KEY,
            hostId TEXT NOT NULL,
            sessionId TEXT NOT NULL,
            role TEXT NOT NULL,
            content TEXT NOT NULL,
            timestamp INTEGER NOT NULL
          )
        ''');
        await db.execute(
            'CREATE INDEX idx_chat_host_session ON chat_messages(hostId, sessionId)');
      },
      onUpgrade: (db, oldVersion, newVersion) async {
        if (oldVersion < 2) {
          await db.execute('ALTER TABLE hosts ADD COLUMN macAddress TEXT');
          await db.execute('''
            CREATE TABLE chat_messages (
              id TEXT PRIMARY KEY,
              hostId TEXT NOT NULL,
              sessionId TEXT NOT NULL,
              role TEXT NOT NULL,
              content TEXT NOT NULL,
              timestamp INTEGER NOT NULL
            )
          ''');
          await db.execute(
              'CREATE INDEX idx_chat_host_session ON chat_messages(hostId, sessionId)');
        }
      },
    );
  }

  // ── Hosts ──────────────────────────────────────────────────────────────────

  static Future<List<Host>> getHosts() async {
    final d = await db;
    final rows = await d.query('hosts', orderBy: 'label ASC');
    final hosts = rows.map(Host.fromMap).toList();
    for (final host in hosts) {
      final securePassword = await _storage.read(key: _passwordKey(host.id));
      if (securePassword != null) {
        host.password = securePassword;
      } else if (host.password != null && host.password!.isNotEmpty) {
        // Migrate legacy plaintext password from SQLite to secure storage
        await _storage.write(key: _passwordKey(host.id), value: host.password!);
      }
    }
    return hosts;
  }

  static Future<void> saveHost(Host host) async {
    final d = await db;
    await d.insert('hosts', host.toMap(),
        conflictAlgorithm: ConflictAlgorithm.replace);
    // Store password in secure storage, not SQLite
    if (host.password != null && host.password!.isNotEmpty) {
      await _storage.write(key: _passwordKey(host.id), value: host.password!);
    } else {
      await _storage.delete(key: _passwordKey(host.id));
    }
  }

  static Future<void> deleteHost(String id) async {
    final d = await db;
    await d.delete('hosts', where: 'id = ?', whereArgs: [id]);
    await _storage.delete(key: _passwordKey(id));
  }

  // ── SSH Keys ───────────────────────────────────────────────────────────────

  static Future<List<SshKey>> getKeys() async {
    final d = await db;
    final rows = await d.query('ssh_keys', orderBy: 'label ASC');
    return rows.map(SshKey.fromMap).toList();
  }

  static Future<void> saveKey(SshKey key) async {
    final d = await db;
    await d.insert('ssh_keys', key.toMap(),
        conflictAlgorithm: ConflictAlgorithm.replace);
  }

  static Future<void> deleteKey(String id) async {
    final d = await db;
    await d.delete('ssh_keys', where: 'id = ?', whereArgs: [id]);
  }

  // ── Chat Messages ──────────────────────────────────────────────────────────

  static Future<List<ChatMessage>> getChatMessages(
      String hostId, String sessionId) async {
    final d = await db;
    final rows = await d.query(
      'chat_messages',
      where: 'hostId = ? AND sessionId = ?',
      whereArgs: [hostId, sessionId],
      orderBy: 'timestamp ASC',
    );
    return rows.map(ChatMessage.fromMap).toList();
  }

  static Future<void> saveChatMessage(ChatMessage msg) async {
    final d = await db;
    await d.insert('chat_messages', msg.toMap(),
        conflictAlgorithm: ConflictAlgorithm.replace);
  }

  static Future<void> deleteChatSession(
      String hostId, String sessionId) async {
    final d = await db;
    await d.delete('chat_messages',
        where: 'hostId = ? AND sessionId = ?',
        whereArgs: [hostId, sessionId]);
  }

  static Future<void> deleteAllChatsForHost(String hostId) async {
    final d = await db;
    await d.delete('chat_messages',
        where: 'hostId = ?', whereArgs: [hostId]);
  }
}
