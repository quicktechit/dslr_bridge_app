import 'dart:async';
import 'dart:io';

import 'package:connectivity_plus/connectivity_plus.dart';

/// Answers "can we really reach the internet?".
///
/// Being joined to a camera's Wi-Fi hotspot looks like a working Wi-Fi
/// connection, so on top of `connectivity_plus` we also resolve a host name.
class ConnectivityService {
  ConnectivityService() : _connectivity = Connectivity();

  final Connectivity _connectivity;

  Future<bool> hasInternet({String? host}) async {
    final results = await _connectivity.checkConnectivity();
    if (results.every((r) => r == ConnectivityResult.none)) return false;

    final target = (host == null || host.isEmpty) ? 'one.one.one.one' : host;
    try {
      final addresses = await InternetAddress.lookup(target)
          .timeout(const Duration(seconds: 4));
      return addresses.isNotEmpty;
    } catch (_) {
      return false;
    }
  }

  Stream<bool> get onlineChanges => _connectivity.onConnectivityChanged
      .map((results) => results.any((r) => r != ConnectivityResult.none));
}
