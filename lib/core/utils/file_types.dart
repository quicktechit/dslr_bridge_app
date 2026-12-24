import 'dart:typed_data';

const Set<String> _displayableExt = {'jpg', 'jpeg', 'png'};

const Set<String> _rawExt = {
  'cr2',
  'cr3',
  'crw',
  'nef',
  'nrw',
  'arw',
  'srf',
  'sr2',
  'dng',
  'raf',
  'orf',
  'rw2',
  'pef',
  'srw',
};

const Set<String> _otherImageExt = {'heic', 'heif', 'tif', 'tiff'};

/// Lower-case extension without the dot ('' if none).
String extensionOf(String fileName) {
  final dot = fileName.lastIndexOf('.');
  if (dot == -1 || dot == fileName.length - 1) return '';
  return fileName.substring(dot + 1).toLowerCase();
}

/// Upper-case badge text such as `JPG` or `CR3`.
String formatBadge(String fileName) {
  final ext = extensionOf(fileName);
  return ext.isEmpty ? 'FILE' : ext.toUpperCase();
}

bool isRawFile(String fileName) => _rawExt.contains(extensionOf(fileName));

/// Formats Flutter can paint directly.
bool isDisplayableImage(String fileName) =>
    _displayableExt.contains(extensionOf(fileName));

/// Anything we want to show in the camera picker.
bool isCameraImage(String fileName) {
  final ext = extensionOf(fileName);
  return _displayableExt.contains(ext) ||
      _rawExt.contains(ext) ||
      _otherImageExt.contains(ext);
}

String contentTypeFor(String fileName) {
  switch (extensionOf(fileName)) {
    case 'jpg':
    case 'jpeg':
      return 'image/jpeg';
    case 'png':
      return 'image/png';
    case 'heic':
    case 'heif':
      return 'image/heic';
    case 'tif':
    case 'tiff':
      return 'image/tiff';
    default:
      return 'application/octet-stream';
  }
}

/// Makes a camera-supplied file name safe to use on the local file system.
String sanitizeFileName(String name) {
  var cleaned = name.replaceAll(RegExp(r'[\\/:*?"<>|\x00-\x1f]'), '_').trim();
  while (cleaned.startsWith('.')) {
    cleaned = cleaned.substring(1);
  }
  return cleaned.isEmpty ? 'photo' : cleaned;
}

/// Finds and extracts an embedded JPEG (starting with 0xFFD8 and ending with 0xFFD9)
/// from a raw file header buffer or EXIF thumbnail data.
Uint8List? extractEmbeddedJpeg(Uint8List bytes) {
  if (bytes.length < 4) return null;

  // Find SOI (0xFF 0xD8)
  var start = -1;
  for (var i = 0; i < bytes.length - 1; i++) {
    if (bytes[i] == 0xFF && bytes[i + 1] == 0xD8) {
      start = i;
      break;
    }
  }
  if (start == -1) return null;

  // Find EOI (0xFF 0xD9) after start
  var end = -1;
  for (var i = bytes.length - 2; i > start; i--) {
    if (bytes[i] == 0xFF && bytes[i + 1] == 0xD9) {
      end = i + 2;
      break;
    }
  }

  if (end > start) {
    return bytes.sublist(start, end);
  } else if (start == 0) {
    return bytes;
  }
  return null;
}
