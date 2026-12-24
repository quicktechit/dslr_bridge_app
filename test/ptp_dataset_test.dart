import 'dart:typed_data';

import 'package:dslr_bridge/services/camera/ptp/ptp_dataset.dart';
import 'package:dslr_bridge/services/camera/ptp_ip/ptp_ip_packet.dart';
import 'package:flutter_test/flutter_test.dart';

Uint8List _ptpString(String value) {
  final b = BytesBuilder()..addByte(value.length + 1);
  for (final unit in value.codeUnits) {
    b.add(u16le(unit));
  }
  b.add(u16le(0));
  return b.toBytes();
}

void main() {
  test('parses PTP dates', () {
    expect(parsePtpDate('20240315T143022'), DateTime(2024, 3, 15, 14, 30, 22));
    expect(parsePtpDate('garbage'), isNull);
  });

  test('parses ObjectInfo name, size and capture date', () {
    final b = BytesBuilder()
      ..add(u32le(0x00010001)) // storage id
      ..add(u16le(0x3801)) // JPEG
      ..add(u16le(0)) // protection
      ..add(u32le(123456)) // compressed size
      ..add(Uint8List(40)) // thumb info .. sequence number
      ..add(_ptpString('IMG_0001.JPG'))
      ..add(_ptpString('20240315T143022'));

    final info = parseObjectInfo(b.toBytes());
    expect(info.name, 'IMG_0001.JPG');
    expect(info.size, 123456);
    expect(info.format, 0x3801);
    expect(info.dateTaken, DateTime(2024, 3, 15, 14, 30, 22));
  });

  test('parses handle arrays', () {
    final b = BytesBuilder()
      ..add(u32le(2))
      ..add(u32le(7))
      ..add(u32le(9));
    expect(parseObjectHandles(b.toBytes()), [7, 9]);
  });

  test('builds and parses PTP/IP packets', () {
    final bytes = PtpIpPacket.build(PtpIpType.ping, Uint8List(0));
    expect(bytes.length, 8);
    final packet = PtpIpPacket.parse(bytes);
    expect(packet.type, PtpIpType.ping);
    expect(packet.payload, isEmpty);
  });
}
