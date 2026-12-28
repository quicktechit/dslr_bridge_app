import 'dart:typed_data';

import '../../data/models/remote_camera_file.dart';

/// What the import UI needs from a connected camera, regardless of whether it
/// is reached via USB (PTP/MTP), Wi-Fi (PTP/IP) or iOS ImageCaptureCore.
abstract class CameraConnection {
  String get label;

  /// Lists images on the camera, newest first.
  Future<List<RemoteCameraFile>> listFiles({
    void Function(int done, int total, List<RemoteCameraFile> currentFiles)? onProgress,
  });

  /// Returns the set of all raw object handles currently on the card.
  Future<Set<String>> getHandleSet();

  /// Checks for newly added files without re-fetching existing files.
  Future<List<RemoteCameraFile>> checkNewFiles(Set<String> knownIds);

  /// Small JPEG preview, or null when the camera has none.
  Future<Uint8List?> getThumbnail(
    RemoteCameraFile file, {
    bool highPriority = false,
  });

  /// Streams the full-size file to [destPath].
  Future<void> downloadTo(
    RemoteCameraFile file,
    String destPath, {
    void Function(int received, int total)? onProgress,
  });

  Future<void> close();
}

/// A camera connection that can report new photos by itself.
abstract interface class CameraEventSource {
  /// Emits the object handle of each newly captured file.
  Stream<int> get objectAdded;
}
