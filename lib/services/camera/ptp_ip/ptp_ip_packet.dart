import 'dart:typed_data';

/// PTP/IP packet types (CIPA DC-005).
class PtpIpType {
  PtpIpType._();

  static const int initCommandRequest = 1;
  static const int initCommandAck = 2;
  static const int initEventRequest = 3;
  static const int initEventAck = 4;
  static const int initFail = 5;
  static const int operationRequest = 6;
  static const int operationResponse = 7;
  static const int event = 8;
  static const int startData = 9;
  static const int data = 10;
  static const int cancel = 11;
  static const int endData = 12;
  static const int ping = 13;
  static const int pong = 14;
}

class PtpIpException implements Exception {
  const PtpIpException(this.message);

  final String message;

  @override
  String toString() => message;
}

class PtpIpPacket {
  const PtpIpPacket(this.type, this.payload);

  final int type;
  final Uint8List payload;

  /// Wire format: uint32 length (incl. header), uint32 type, payload.
  static Uint8List build(int type, Uint8List payload) {
    final out = Uint8List(8 + payload.length);
    final view = ByteData.sublistView(out);
    view.setUint32(0, out.length, Endian.little);
    view.setUint32(4, type, Endian.little);
    out.setRange(8, out.length, payload);
    return out;
  }

  static PtpIpPacket parse(Uint8List bytes) {
    final view = ByteData.sublistView(bytes);
    return PtpIpPacket(
      view.getUint32(4, Endian.little),
      Uint8List.sublistView(bytes, 8),
    );
  }
}

Uint8List u16le(int value) {
  final d = ByteData(2)..setUint16(0, value, Endian.little);
  return d.buffer.asUint8List();
}

Uint8List u32le(int value) {
  final d = ByteData(4)..setUint32(0, value, Endian.little);
  return d.buffer.asUint8List();
}

Uint8List u64le(int value) {
  final d = ByteData(8)..setUint64(0, value, Endian.little);
  return d.buffer.asUint8List();
}
