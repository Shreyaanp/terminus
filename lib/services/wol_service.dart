import 'dart:io';
import 'package:wake_on_lan/wake_on_lan.dart';

class WolService {
  WolService._();

  /// Send a Wake-on-LAN magic packet.
  static Future<void> wake(String mac, {String? broadcastIp}) async {
    final macAddress = MACAddress(mac);
    final broadcast = IPAddress(broadcastIp ?? '255.255.255.255');
    await WakeOnLAN(broadcast, macAddress).wake();
  }

  /// Try to ping a host to check if it's up.
  static Future<bool> ping(String hostname, {int timeoutSecs = 3}) async {
    try {
      final result = await Process.run(
        'ping',
        ['-c', '1', '-W', '$timeoutSecs', hostname],
      );
      return result.exitCode == 0;
    } catch (_) {
      return false;
    }
  }
}
