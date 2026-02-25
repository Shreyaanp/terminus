import 'dart:convert';
import 'dart:typed_data';

import 'package:freezed_annotation/freezed_annotation.dart';

part 'protocol_version_handshake_message.freezed.dart';

/// List of known protocol versions.
///
/// See: https://www.rfc-editor.org/rfc/rfc6143.html#section-6
/// See: https://www.rfc-editor.org/rfc/rfc6143.html#section-7.1.1
@freezed
class RemoteFrameBufferProtocolVersion with _$RemoteFrameBufferProtocolVersion {
  const factory RemoteFrameBufferProtocolVersion.unknown({
    required final ByteData bytes,
  }) = RemoteFrameBufferProtocolVersionUnknown;
  const factory RemoteFrameBufferProtocolVersion.v3_3() =
      RemoteFrameBufferProtocolVersion_3_3;
  const factory RemoteFrameBufferProtocolVersion.v3_7() =
      RemoteFrameBufferProtocolVersion_3_7;
  const factory RemoteFrameBufferProtocolVersion.v3_8() =
      RemoteFrameBufferProtocolVersion_3_8;
}

/// Protocol version handshake message.
///
/// See: https://www.rfc-editor.org/rfc/rfc6143.html#section-7.1.1
@freezed
class RemoteFrameBufferProtocolVersionHandshakeMessage
    with _$RemoteFrameBufferProtocolVersionHandshakeMessage {
  static const int length = 12;

  const factory RemoteFrameBufferProtocolVersionHandshakeMessage({
    required final RemoteFrameBufferProtocolVersion version,
  }) = _RemoteFrameBufferProtocolVersionHandshakeMessage;

  /// Parse [bytes].
  factory RemoteFrameBufferProtocolVersionHandshakeMessage.fromBytes({
    required final ByteData bytes,
  }) {
    assert(bytes.lengthInBytes == 12);
    final String versionString =
        String.fromCharCodes(bytes.buffer.asUint8List(bytes.offsetInBytes));
    // Parse major.minor from "RFB MMM.mmm\n"
    // Position 4-6 = major (e.g. "003"), position 8-10 = minor (e.g. "008")
    // macOS Screen Sharing sends "RFB 003.889\n" — treat minor >= 8 as v3.8
    final int? major = int.tryParse(versionString.substring(4, 7));
    final int? minor = int.tryParse(versionString.substring(8, 11));

    if (major == 3) {
      if (minor != null && minor >= 8) {
        // Covers 3.8, 3.889 (macOS), and any future 3.x where x >= 8
        return const RemoteFrameBufferProtocolVersionHandshakeMessage(
          version: RemoteFrameBufferProtocolVersion.v3_8(),
        );
      }
      switch (minor) {
        case 3:
          return const RemoteFrameBufferProtocolVersionHandshakeMessage(
            version: RemoteFrameBufferProtocolVersion.v3_3(),
          );
        case 7:
          return const RemoteFrameBufferProtocolVersionHandshakeMessage(
            version: RemoteFrameBufferProtocolVersion.v3_7(),
          );
        default:
          return RemoteFrameBufferProtocolVersionHandshakeMessage(
            version: RemoteFrameBufferProtocolVersion.unknown(bytes: bytes),
          );
      }
    }
    return RemoteFrameBufferProtocolVersionHandshakeMessage(
      version: RemoteFrameBufferProtocolVersion.unknown(bytes: bytes),
    );
  }

  const RemoteFrameBufferProtocolVersionHandshakeMessage._();

  /// Convert this message to a [ByteData].
  ByteData toBytes() => version.map(
        unknown: (final _) =>
            throw Exception('Cannot send an unknown protocol version'),
        v3_3: (final _) => ByteData.sublistView(ascii.encode('RFB 003.003\n')),
        v3_7: (final _) => ByteData.sublistView(ascii.encode('RFB 003.007\n')),
        v3_8: (final _) => ByteData.sublistView(ascii.encode('RFB 003.008\n')),
      );
}
