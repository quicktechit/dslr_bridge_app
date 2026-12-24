import 'dart:io';

class LocalAddress {
  const LocalAddress(this.interfaceName, this.ip);

  final String interfaceName;
  final String ip;

  /// Higher = more likely to be the interface a camera can reach.
  int get priority {
    final n = interfaceName.toLowerCase();
    if (n.startsWith('ap') || n.startsWith('swlan') || n.contains('bridge')) {
      return 3; // phone hotspot
    }
    if (n.startsWith('wlan') || n == 'en0' || n.startsWith('eth')) return 2;
    if (n.startsWith('rmnet') || n.startsWith('pdp_ip')) return 0; // cellular
    return 1;
  }

  @override
  String toString() => '$ip ($interfaceName)';
}

class NetworkInfoService {
  /// IPv4 addresses of this phone, best candidate first.
  Future<List<LocalAddress>> localAddresses() async {
    try {
      final interfaces = await NetworkInterface.list(
        type: InternetAddressType.IPv4,
        includeLoopback: false,
        includeLinkLocal: false,
      );
      final result = <LocalAddress>[];
      for (final iface in interfaces) {
        for (final address in iface.addresses) {
          result.add(LocalAddress(iface.name, address.address));
        }
      }
      result.sort((a, b) => b.priority.compareTo(a.priority));
      return result;
    } catch (_) {
      return const [];
    }
  }
}
