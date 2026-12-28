import 'dart:typed_data';

import 'package:dslr_bridge/services/camera/usb/usb_channel.dart';

import '../../../core/utils/file_types.dart';
import '../../../data/models/remote_camera_file.dart';
import '../camera_connection.dart';


/// iOS: cameras are driven through Apple's ImageCaptureCore (ICDeviceBrowser /
/// ICCameraDevice) in native code, so this class just forwards calls.
class IosCameraConnection implements CameraConnection {
  IosCameraConnection(this._usb, {required this.label});

  final UsbChannel _usb;

  @override
  final String label;

  @override
  Future<Set<String>> getHandleSet() async {
    final files = await listFiles();
    return files.map((f) => f.id).toSet();
  }

  @override
  Future<List<RemoteCameraFile>> listFiles({
    void Function(int done, int total, List<RemoteCameraFile> currentFiles)? onProgress,
  }) async {
    final raw = await _usb.call<List<Object?>>('listFiles') ?? const [];
    final files = <RemoteCameraFile>[];
    for (final item in raw) {
      final m = item as Map<Object?, Object?>;
      final name = m['name'] as String;
      if (!isCameraImage(name)) continue;
      final millis = m['dateMillis'] as num?;
      files.add(
        RemoteCameraFile(
          id: m['id'] as String,
          name: name,
          size: (m['size'] as num).toInt(),
          dateTaken: millis == null
              ? null
              : DateTime.fromMillisecondsSinceEpoch(millis.toInt()),
        ),
      );
    }
    files.sort((a, b) => b.effectiveDate.compareTo(a.effectiveDate));
    onProgress?.call(files.length, files.length, List.unmodifiable(files));
    return files;
  }

  @override
  Future<List<RemoteCameraFile>> checkNewFiles(Set<String> knownIds) async {
    final allFiles = await listFiles();
    return allFiles.where((f) => !knownIds.contains(f.id)).toList();
  }

  @override
  Future<Uint8List?> getThumbnail(
    RemoteCameraFile file, {
    bool highPriority = false,
  }) =>
      _usb.call<Uint8List>('thumbnail', {'id': file.id});

  @override
  Future<void> downloadTo(
    RemoteCameraFile file,
    String destPath, {
    void Function(int received, int total)? onProgress,
  }) async {
    // ImageCaptureCore does not report per-file progress.
    await _usb.call<void>('download', {'id': file.id, 'destPath': destPath});
    onProgress?.call(file.size, file.size);
  }

  @override
  Future<void> close() => _usb.disconnect();
}
