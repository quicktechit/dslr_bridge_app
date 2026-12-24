/// Builds the dedup key described in the workflow:
/// `filename + file_size + date_taken`.
///
/// The date is truncated to whole seconds so the key is stable no matter
/// which protocol reported it.
String buildDedupKey(String fileName, int fileSize, DateTime dateTaken) {
  final seconds = dateTaken.millisecondsSinceEpoch ~/ 1000;
  return '${fileName.toLowerCase()}|$fileSize|$seconds';
}
