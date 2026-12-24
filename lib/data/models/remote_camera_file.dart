/// A file that lives on the camera's memory card (not yet on the phone).
class RemoteCameraFile {
  const RemoteCameraFile({
    required this.id,
    required this.name,
    required this.size,
    this.dateTaken,
  });

  /// Protocol specific identifier: the PTP object handle (as text) or the
  /// ImageCaptureCore item id on iOS.
  final String id;
  final String name;
  final int size;
  final DateTime? dateTaken;

  /// Used when the camera does not report a capture date, so the dedup key
  /// stays stable between the pre-import check and the final registration.
  DateTime get effectiveDate =>
      dateTaken ?? DateTime.fromMillisecondsSinceEpoch(0);
}
