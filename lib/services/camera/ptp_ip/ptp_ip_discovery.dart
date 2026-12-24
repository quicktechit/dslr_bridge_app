import 'dart:convert';
import 'dart:io';

import '../../../core/constants/app_constants.dart';
import '../../network_info_service.dart';

/// Finds a PTP/IP camera on the current network.
///
/// Strategy (cheapest first):
/// 1. SSDP multicast + Wi-Fi gateway guesses + common camera hotspot IPs
/// 2. If nothing answers, probe every host of the phone's /24 subnet
///
/// A candidate only counts if it accepts a TCP connection on port 15740.
/// Users can always type the camera IP by hand.
class PtpIpDiscovery {
  PtpIpDiscovery(this._network);

  final NetworkInfoService _network;

  Future<List<String>> discover() async {
    final locals = await _network.localAddresses();
    final own = locals.map((l) => l.ip).toSet();

    final candidates = <String>{
      ...const ['192.168.1.1', '192.168.0.1', '192.168.122.1', '192.168.1.2'],
    };
    for (final local in locals) {
      final parts = local.ip.split('.');
      if (parts.length == 4) {
        candidates.add('${parts[0]}.${parts[1]}.${parts[2]}.1');
      }
    }
    candidates.addAll(await _ssdpScan());
    candidates.removeAll(own);

    var found = await _probeAll(candidates.toList());
    if (found.isNotEmpty) return found;

    // Slow path: sweep the whole /24 of each interface.
    for (final local in locals) {
      final parts = local.ip.split('.');
      if (parts.length != 4) continue;
      final prefix = '${parts[0]}.${parts[1]}.${parts[2]}';
      final hosts = [
        for (var i = 1; i < 255; i++) '$prefix.$i',
      ]..removeWhere(own.contains);
      found = await _probeAll(hosts);
      if (found.isNotEmpty) return found;
    }
    return const [];
  }

  Future<List<String>> _probeAll(List<String> hosts) async {
    const batchSize = 64;
    final found = <String>[];
    for (var i = 0; i < hosts.length; i += batchSize) {
      final batch = hosts.sublist(
        i,
        i + batchSize > hosts.length ? hosts.length : i + batchSize,
      );
      final results = await Future.wait(batch.map(_probe));
      for (var j = 0; j < batch.length; j++) {
        if (results[j]) found.add(batch[j]);
      }
    }
    return found;
  }

  Future<bool> _probe(String host) async {
    try {
      final socket = await Socket.connect(
        host,
        AppConstants.ptpIpPort,
        timeout: const Duration(milliseconds: 1200),
      );
      socket.destroy();
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<Set<String>> _ssdpScan() async {
    final found = <String>{};
    RawDatagramSocket? socket;
    try {
      final bound = await RawDatagramSocket.bind(InternetAddress.anyIPv4, 0);
      socket = bound;
      bound.broadcastEnabled = true;
      final subscription = bound.listen((event) {
        if (event == RawSocketEvent.read) {
          final datagram = bound.receive();
          if (datagram != null) found.add(datagram.address.address);
        }
      });
      final message = utf8.encode(
        'M-SEARCH * HTTP/1.1\r\n'
        'HOST: 239.255.255.250:1900\r\n'
        'MAN: "ssdp:discover"\r\n'
        'MX: 2\r\n'
        'ST: ssdp:all\r\n\r\n',
      );
      bound.send(message, InternetAddress('239.255.255.250'), 1900);
      await Future<void>.delayed(const Duration(seconds: 2));
      await subscription.cancel();
    } catch (_) {
      // Multicast can be blocked; the other strategies still work.
    } finally {
      socket?.close();
    }
    return found;
  }
}
