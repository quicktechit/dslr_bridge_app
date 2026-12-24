/// PTP operation codes used by this app.
class PtpOp {
  PtpOp._();

  static const int getDeviceInfo = 0x1001;
  static const int openSession = 0x1002;
  static const int closeSession = 0x1003;
  static const int getObjectHandles = 0x1007;
  static const int getObjectInfo = 0x1008;
  static const int getObject = 0x1009;
  static const int getThumb = 0x100A;
  static const int getPartialObject = 0x101B;
}

/// PTP response codes.
class PtpResponse {
  PtpResponse._();

  static const int ok = 0x2001;
  static const int generalError = 0x2002;
  static const int sessionNotOpen = 0x2003;
  static const int operationNotSupported = 0x2005;
  static const int invalidObjectHandle = 0x2009;
  static const int noThumbnailPresent = 0x2010;
  static const int deviceBusy = 0x2019;
  static const int invalidParentObject = 0x201A;
  static const int sessionAlreadyOpen = 0x201E;

  static String describe(int code) {
    switch (code) {
      case generalError:
        return 'General error';
      case sessionNotOpen:
        return 'Session not open';
      case operationNotSupported:
        return 'Operation not supported by this camera';
      case invalidObjectHandle:
        return 'Invalid object handle';
      case noThumbnailPresent:
        return 'No thumbnail';
      case deviceBusy:
        return 'Camera is busy';
      case invalidParentObject:
        return 'Invalid parent object';
      default:
        return 'Camera error';
    }
  }
}

class PtpFormat {
  PtpFormat._();

  /// A folder on the card.
  static const int association = 0x3001;
}
