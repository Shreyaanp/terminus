import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:dartssh2/dartssh2.dart';
import '../models/ssh_key.dart';
import 'db_service.dart';

class KeyService {
  static const _storage = FlutterSecureStorage();

  static String _privateKeyStorageKey(String keyId) => 'sshkey_$keyId';

  /// Generate a new Ed25519 key pair, store it, and return the [SshKey] model.
  static Future<SshKey> generateKey(String label) async {
    // dartssh2 doesn't have a generate method — use pointycastle via Ed25519KeyPair
    // We'll create a placeholder and let the user import keys for now.
    // For generation, we use the OpenSSH keypair format via Ed25519.
    throw UnsupportedError(
      'Key generation requires additional setup. Please import an existing key.',
    );
  }

  /// Import an existing PEM private key string.
  static Future<SshKey> importKey(String label, String privatePem) async {
    // Parse to validate the key
    final pairs = SSHKeyPair.fromPem(privatePem);
    if (pairs.isEmpty) {
      throw Exception('No valid key found in PEM');
    }
    final keyPair = pairs.first;

    // Extract public key string
    final publicKey = keyPair.toPublicKey().toString();

    final sshKey = SshKey(label: label, publicKey: publicKey);

    await _storage.write(
      key: _privateKeyStorageKey(sshKey.id),
      value: privatePem,
    );

    await DbService.saveKey(sshKey);
    return sshKey;
  }

  /// Retrieve the list of SSH key pairs for a given key ID.
  static Future<List<SSHKeyPair>?> getKeyPair(String keyId) async {
    final pem = await _storage.read(key: _privateKeyStorageKey(keyId));
    if (pem == null) return null;
    return SSHKeyPair.fromPem(pem);
  }

  static Future<void> deleteKey(String keyId) async {
    await _storage.delete(key: _privateKeyStorageKey(keyId));
    await DbService.deleteKey(keyId);
  }
}
