import 'dart:async';
import 'dart:collection';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import '../../../core/constants/app_constants.dart';
import '../ptp/ptp_constants.dart';
import '../ptp/ptp_transport.dart';
import 'ptp_ip_packet.dart';

/// PTP/IP over TCP (port 15740): a command channel for operations and an
/// event channel that must stay open for the camera to keep the session alive.
class PtpIpTransport implements PtpTransport {
  PtpIpTransport._(
    this._command,
    this._commandReader,
    this._event,
  );

  final Socket _command;
  final _PacketReader _commandReader;
  final Socket _event;

  int _transactionId = 0;

  /// Performs the PTP/IP handshake:
  /// 1. command channel -> InitCommandRequest (GUID + app name)
  /// 2. event channel   -> InitEventRequest (connection number from the ack)
  static Future<PtpIpTransport> connect({
    required String host,
    int port = AppConstants.ptpIpPort,
    Duration timeout = const Duration(seconds: 8),
  }) async {
    final command = await Socket.connect(host, port, timeout: timeout);
    command.setOption(SocketOption.tcpNoDelay, true);
    final commandReader = _PacketReader(command);
    Socket? event;
    try {
      command.add(
        PtpIpPacket.build(
          PtpIpType.initCommandRequest,
          _initCommandPayload(_randomGuid(), AppConstants.ptpFriendlyName),
        ),
      );
      final ack = await commandReader.next(timeout: timeout);
      if (ack.type == PtpIpType.initFail) {
        throw const PtpIpException(
          'The camera refused the connection. Is another device connected to it?',
        );
      }
      if (ack.type != PtpIpType.initCommandAck || ack.payload.length < 4) {
        throw const PtpIpException('Unexpected reply from the camera.');
      }
      final connectionNumber =
          ByteData.sublistView(ack.payload).getUint32(0, Endian.little);

      event = await Socket.connect(host, port, timeout: timeout);
      event.setOption(SocketOption.tcpNoDelay, true);
      final eventReader = _PacketReader(event);
      event.add(
        PtpIpPacket.build(
          PtpIpType.initEventRequest,
          u32le(connectionNumber),
        ),
      );
      final eventAck = await eventReader.next(timeout: timeout);
      if (eventAck.type != PtpIpType.initEventAck) {
        throw const PtpIpException('The camera did not open its event channel.');
      }
      eventReader.startDraining();

      return PtpIpTransport._(command, commandReader, event);
    } catch (_) {
      command.destroy();
      event?.destroy();
      rethrow;
    }
  }

  @override
  Future<PtpResult> transact(
    int opCode,
    List<int> params, {
    String? saveToPath,
    Uint8List? payload,
    TransferProgress? onProgress,
  }) async {
    // OpenSession always uses transaction id 0; the rest count up from 1.
    final txId = opCode == PtpOp.openSession ? 0 : ++_transactionId;
    final hasDataOut = payload != null && payload.isNotEmpty;

    final request = BytesBuilder()
      ..add(u32le(hasDataOut ? 2 : 1)) // data phase info: 1=no data/from camera, 2=data from host
      ..add(u16le(opCode))
      ..add(u32le(txId));
    for (final p in params) {
      request.add(u32le(p));
    }
    _command.add(
      PtpIpPacket.build(PtpIpType.operationRequest, request.toBytes()),
    );

    if (hasDataOut) {
      final startData = BytesBuilder()
        ..add(u32le(txId))
        ..add(u64le(payload.length));
      _command.add(
        PtpIpPacket.build(PtpIpType.startData, startData.toBytes()),
      );

      final endData = BytesBuilder()
        ..add(u32le(txId))
        ..add(payload);
      _command.add(
        PtpIpPacket.build(PtpIpType.endData, endData.toBytes()),
      );
    }

    IOSink? sink = saveToPath == null ? null : File(saveToPath).openWrite();
    final memory = saveToPath == null ? BytesBuilder(copy: false) : null;
    var total = 0;
    var received = 0;

    try {
      while (true) {
        final packet = await _commandReader.next(
          timeout: const Duration(seconds: 30),
        );
        final payload = packet.payload;

        switch (packet.type) {
          case PtpIpType.startData:
            // uint32 txId, uint64 total length
            if (payload.length >= 12) {
              total = ByteData.sublistView(payload)
                  .getUint64(4, Endian.little);
            }
          case PtpIpType.data:
          case PtpIpType.endData:
            final chunk = Uint8List.sublistView(payload, 4);
            final out = sink;
            if (out != null) {
              out.add(chunk);
            } else {
              memory!.add(chunk);
            }
            received += chunk.length;
            onProgress?.call(received, total);
          case PtpIpType.operationResponse:
            final view = ByteData.sublistView(payload);
            final code = view.getUint16(0, Endian.little);
            final responseParams = <int>[
              for (var o = 6; o + 4 <= payload.length; o += 4)
                view.getUint32(o, Endian.little),
            ];
            await sink?.flush();
            await sink?.close();
            sink = null;
            return PtpResult(
              responseCode: code,
              params: responseParams,
              data: memory?.takeBytes(),
            );
          case PtpIpType.cancel:
            throw const PtpIpException('The camera cancelled the transfer.');
          default:
            break; // events etc. are ignored on the command channel
        }
      }
    } catch (_) {
      try {
        await sink?.close();
      } catch (_) {
        // Ignore.
      }
      rethrow;
    }
  }

  @override
  Future<void> close() async {
    _command.destroy();
    _event.destroy();
  }

  static Uint8List _randomGuid() {
    final random = Random.secure();
    return Uint8List.fromList(List<int>.generate(16, (_) => random.nextInt(256)));
  }

  static Uint8List _initCommandPayload(Uint8List guid, String name) {
    final b = BytesBuilder()..add(guid);
    for (final unit in name.codeUnits) {
      b.add(u16le(unit));
    }
    b
      ..add(u16le(0)) // string terminator
      ..add(u32le(0x00010000)); // protocol version 1.0
    return b.toBytes();
  }
}

/// Reassembles PTP/IP packets from the TCP byte stream.
class _PacketReader {
  _PacketReader(this._socket) {
    _socket.listen(
      _onData,
      onError: (Object error) => _fail(error),
      onDone: () => _fail(const SocketException('The camera closed the connection.')),
      cancelOnError: true,
    );
  }

  final Socket _socket;
  final Queue<Uint8List> _chunks = Queue<Uint8List>();
  final Queue<PtpIpPacket> _ready = Queue<PtpIpPacket>();
  final List<Completer<PtpIpPacket>> _waiters = [];
  int _available = 0;
  bool _draining = false;
  Object? _error;

  /// After the handshake the event channel only needs to be kept open.
  void startDraining() {
    _draining = true;
    _ready.clear();
  }

  Future<PtpIpPacket> next({required Duration timeout}) {
    if (_ready.isNotEmpty) return Future.value(_ready.removeFirst());
    final error = _error;
    if (error != null) return Future<PtpIpPacket>.error(error);
    final completer = Completer<PtpIpPacket>();
    _waiters.add(completer);
    return completer.future.timeout(
      timeout,
      onTimeout: () {
        _waiters.remove(completer);
        throw TimeoutException('The camera did not respond.');
      },
    );
  }

  void _onData(Uint8List data) {
    _chunks.add(data);
    _available += data.length;
    while (_available >= 4) {
      final length = _peekLength();
      if (length < 8) {
        _fail(const PtpIpException('Corrupted data from the camera.'));
        return;
      }
      if (_available < length) return;
      _dispatch(PtpIpPacket.parse(_take(length)));
    }
  }

  int _peekLength() {
    final head = Uint8List(4);
    var n = 0;
    for (final chunk in _chunks) {
      for (var i = 0; i < chunk.length && n < 4; i++) {
        head[n++] = chunk[i];
      }
      if (n == 4) break;
    }
    return ByteData.sublistView(head).getUint32(0, Endian.little);
  }

  Uint8List _take(int count) {
    final out = Uint8List(count);
    var offset = 0;
    while (offset < count) {
      final chunk = _chunks.removeFirst();
      final need = count - offset;
      if (chunk.length <= need) {
        out.setRange(offset, offset + chunk.length, chunk);
        offset += chunk.length;
      } else {
        out.setRange(offset, count, chunk);
        _chunks.addFirst(Uint8List.sublistView(chunk, need));
        offset = count;
      }
    }
    _available -= count;
    return out;
  }

  void _dispatch(PtpIpPacket packet) {
    if (packet.type == PtpIpType.ping) {
      try {
        _socket.add(PtpIpPacket.build(PtpIpType.pong, Uint8List(0)));
      } catch (_) {
        // Socket already closed.
      }
      return;
    }
    if (_draining) return;
    if (_waiters.isNotEmpty) {
      _waiters.removeAt(0).complete(packet);
    } else {
      _ready.add(packet);
    }
  }

  void _fail(Object error) {
    _error ??= error;
    final waiting = List<Completer<PtpIpPacket>>.of(_waiters);
    _waiters.clear();
    for (final w in waiting) {
      if (!w.isCompleted) w.completeError(error);
    }
  }
}
