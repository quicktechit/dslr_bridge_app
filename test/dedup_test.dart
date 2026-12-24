import 'package:dslr_bridge/core/utils/dedup.dart';
import 'package:dslr_bridge/core/utils/file_types.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('dedup key is stable and case-insensitive on the name', () {
    final date = DateTime(2024, 3, 15, 14, 30, 22);
    expect(
      buildDedupKey('IMG_0001.JPG', 100, date),
      buildDedupKey('img_0001.jpg', 100, date),
    );
    expect(
      buildDedupKey('IMG_0001.JPG', 100, date),
      isNot(buildDedupKey('IMG_0001.JPG', 101, date)),
    );
  });

  test('file type helpers', () {
    expect(isCameraImage('a.CR3'), isTrue);
    expect(isCameraImage('movie.mov'), isFalse);
    expect(isRawFile('a.nef'), isTrue);
    expect(isDisplayableImage('a.jpeg'), isTrue);
    expect(sanitizeFileName('../evil/na:me.jpg'), '_evil_na_me.jpg');
  });
}
