import 'dart:typed_data';

/// Little-endian reader for PTP datasets.
class PtpReader {
  PtpReader(Uint8List bytes)
      : _data = ByteData.sublistView(bytes),
        _length = bytes.length;

  final ByteData _data;
  final int _length;
  int _offset = 0;

  int get remaining => _length - _offset;

  int readUint8() {
    final v = _data.getUint8(_offset);
    _offset += 1;
    return v;
  }

  int readUint16() {
    final v = _data.getUint16(_offset, Endian.little);
    _offset += 2;
    return v;
  }

  int readUint32() {
    final v = _data.getUint32(_offset, Endian.little);
    _offset += 4;
    return v;
  }

  void skip(int bytes) => _offset += bytes;

  /// PTP string: 1 byte char count, then UTF-16LE including a null terminator.
  String readString() {
    if (remaining < 1) return '';
    final chars = readUint8();
    if (chars == 0) return '';
    final units = <int>[];
    for (var i = 0; i < chars && remaining >= 2; i++) {
      units.add(readUint16());
    }
    if (units.isNotEmpty && units.last == 0) units.removeLast();
    return String.fromCharCodes(units);
  }

  /// PTP array of uint32: 4 byte count followed by the values.
  List<int> readUint32Array() {
    final count = readUint32();
    final out = <int>[];
    for (var i = 0; i < count && remaining >= 4; i++) {
      out.add(readUint32());
    }
    return out;
  }
}

class PtpObjectInfo {
  const PtpObjectInfo({
    required this.name,
    required this.size,
    required this.format,
    this.dateTaken,
  });

  final String name;
  final int size;
  final int format;
  final DateTime? dateTaken;
}

List<int> parseObjectHandles(Uint8List bytes) =>
    PtpReader(bytes).readUint32Array();

/// Parses the ObjectInfo dataset (PTP spec, table 23).
PtpObjectInfo parseObjectInfo(Uint8List bytes) {
  final r = PtpReader(bytes);
  r.skip(4); // StorageID
  final format = r.readUint16(); // ObjectFormatCode
  r.skip(2); // ProtectionStatus
  final size = r.readUint32(); // ObjectCompressedSize
  // ThumbFormat .. SequenceNumber: 40 bytes, Filename starts at offset 52.
  r.skip(40);
  final name = r.readString();
  final captured = r.readString();
  return PtpObjectInfo(
    name: name,
    size: size,
    format: format,
    dateTaken: parsePtpDate(captured),
  );
}

/// PTP dates look like `20240315T143022`, optionally with `.s` and a zone.
DateTime? parsePtpDate(String value) {
  if (value.length < 15 || value[8] != 'T') return null;
  final year = int.tryParse(value.substring(0, 4));
  final month = int.tryParse(value.substring(4, 6));
  final day = int.tryParse(value.substring(6, 8));
  final hour = int.tryParse(value.substring(9, 11));
  final minute = int.tryParse(value.substring(11, 13));
  final second = int.tryParse(value.substring(13, 15));
  if (year == null ||
      month == null ||
      day == null ||
      hour == null ||
      minute == null ||
      second == null) {
    return null;
  }
  if (value.endsWith('Z')) {
    return DateTime.utc(year, month, day, hour, minute, second).toLocal();
  }
  return DateTime(year, month, day, hour, minute, second);
}
