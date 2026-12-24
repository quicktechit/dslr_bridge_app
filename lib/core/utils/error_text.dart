import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';

/// Turns any thrown object into a short, user-facing sentence.
String describeError(Object error) {
  if (error is TimeoutException) {
    return 'The camera did not respond in time.';
  }
  if (error is SocketException) {
    final os = error.osError?.message;
    return 'Network error: ${error.message}${os == null ? '' : ' ($os)'}';
  }
  if (error is PlatformException) {
    return error.message ?? error.code;
  }
  return error.toString().replaceFirst('Exception: ', '');
}
