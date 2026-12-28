import '../../app/api_list.dart';

/// App-wide constants. Values mirror the workflow document
/// (PTP/IP port 15740, FTP port 2121, 2-3 parallel uploads, ...).
class AppConstants {
  AppConstants._();

  static const String appName = 'Suhail Photography';

  // Backend API Base URL (configured developer-side)
  static const String defaultBaseUrl = ApiList.baseUrl;

  // Camera protocols
  static const int ptpIpPort = 15740;
  static const String ptpFriendlyName = 'DSLR Bridge';

  // FTP receive mode
  static const int defaultFtpPort = 2121;
  static const String defaultFtpUser = 'camera';

  // Uploads
  static const int maxParallelUploads = 3;

  /// In `auto` upload mode, files larger than this use a presigned URL.
  static const int presignThresholdBytes = 8 * 1024 * 1024;

  // Local storage
  static const String dbName = 'dslr_bridge.db';
  static const String stagingDirName = 'staging';
  static const String thumbsDirName = 'thumbs';

  // Platform channels (must match the native code in /native)
  static const String usbChannel = 'com.dslrbridge/usb_ptp';
  static const String platformChannel = 'com.dslrbridge/platform';
}
