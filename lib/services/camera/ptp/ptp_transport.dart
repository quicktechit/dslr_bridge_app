import 'dart:typed_data';

import 'ptp_constants.dart';

typedef TransferProgress = void Function(int received, int total);

class PtpResult {
  const PtpResult({
    required this.responseCode,
    this.params = const [],
    this.data,
  });

  final int responseCode;
  final List<int> params;

  /// Data-phase payload. Null when the data was streamed straight to a file.
  final Uint8List? data;

  bool get ok => responseCode == PtpResponse.ok;
}

class PtpException implements Exception {
  const PtpException(this.responseCode, this.operation);

  final int responseCode;
  final String operation;

  @override
  String toString() {
    final hex = '0x${responseCode.toRadixString(16).toUpperCase()}';
    return '$operation failed: ${PtpResponse.describe(responseCode)} ($hex)';
  }
}

/// Moves PTP transactions to the camera. PTP/IP implements this with TCP
/// sockets, Android USB with a native bulk-transfer bridge.
abstract class PtpTransport {
  /// Runs one transaction. When [saveToPath] is set the data phase is written
  /// to that file instead of being returned in memory.
  Future<PtpResult> transact(
    int opCode,
    List<int> params, {
    String? saveToPath,
    Uint8List? payload,
    TransferProgress? onProgress,
  });

  Future<void> close();
}
