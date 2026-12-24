import 'dart:io';

import 'package:flutter/services.dart';
import 'package:permission_handler/permission_handler.dart';

import '../core/constants/app_constants.dart';

/// Small wrapper around platform-specific helpers.
///
/// Android keeps the FTP server alive with a foreground service (native code
/// in /native/android). iOS has no equivalent, so the screen wake-lock is used
/// there (see FtpReceiveProvider).
class PlatformBridge {
  static const MethodChannel _channel = MethodChannel(
    AppConstants.platformChannel,
  );

  Future<bool> ensureNotificationPermission() async {
    if (!Platform.isAndroid) return true;
    final status = await Permission.notification.request();
    return status.isGranted;
  }

  Future<void> startKeepAlive({
    required String title,
    required String text,
  }) async {
    if (!Platform.isAndroid) return;
    try {
      await _channel.invokeMethod<void>('startKeepAlive', {
        'title': title,
        'text': text,
      });
    } catch (_) {
      // The server still works while the app is in the foreground.
    }
  }

  Future<void> stopKeepAlive() async {
    if (!Platform.isAndroid) return;
    try {
      await _channel.invokeMethod<void>('stopKeepAlive');
    } catch (_) {
      // Ignore.
    }
  }
}
