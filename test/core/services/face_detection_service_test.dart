import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:hai_app/core/services/face_detection_service.dart';

void main() {
  group('FaceDetectionService.convertYuv420PlanesToNv21', () {
    test('strips Y row padding and interleaves V then U for planar stride=1', () {
      // 4x2 image: Y is 4x2 (row stride 6 -> 2 padding bytes/row), UV is 2x1
      final yBytes = Uint8List.fromList([
        1, 2, 3, 4, 99, 99,
        5, 6, 7, 8, 99, 99,
      ]);
      final uBytes = Uint8List.fromList([10, 20]);
      final vBytes = Uint8List.fromList([30, 40]);

      final nv21 = FaceDetectionService.convertYuv420PlanesToNv21(
        width: 4,
        height: 2,
        yBytes: yBytes,
        yBytesPerRow: 6,
        uBytes: uBytes,
        uBytesPerRow: 2,
        vBytes: vBytes,
        vBytesPerRow: 2,
        uvPixelStride: 1,
      );

      expect(nv21, Uint8List.fromList([1, 2, 3, 4, 5, 6, 7, 8, 30, 10, 40, 20]));
    });

    test('interleaves V then U for semi-planar stride=2 and handles truncated trailing stride byte', () {
      // 4x2 image, semi-planar UV with stride=2 where last padding byte is omitted
      final yBytes = Uint8List.fromList([
        1, 2, 3, 4,
        5, 6, 7, 8,
      ]);
      // Expected indices for col 0 and col 1 with stride=2 are 0 and 2.
      // Provide length 3 (valid at index 0 and 2) and test missing index safely.
      final uBytes = Uint8List.fromList([11, 22, 33]);
      final vBytes = Uint8List.fromList([44, 55]); // index 2 missing -> falls back to 128

      final nv21 = FaceDetectionService.convertYuv420PlanesToNv21(
        width: 4,
        height: 2,
        yBytes: yBytes,
        yBytesPerRow: 4,
        uBytes: uBytes,
        uBytesPerRow: 4,
        vBytes: vBytes,
        vBytesPerRow: 4,
        uvPixelStride: 2,
      );

      expect(nv21, Uint8List.fromList([1, 2, 3, 4, 5, 6, 7, 8, 44, 11, 128, 33]));
    });
  });
}
