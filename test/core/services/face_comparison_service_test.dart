import 'package:flutter_test/flutter_test.dart';
import 'package:hai_app/core/services/face_comparison_service.dart';

void main() {
  group('FaceComparisonService', () {
    final service = FaceComparisonService();

    test('computeSimilarityScore returns 100.0 for identical embeddings', () {
      final emb = List<double>.filled(192, 0.1);
      expect(service.computeSimilarityScore(emb, emb), 100.0);
    });

    test('computeSimilarityScore maps moderate and large distances into expected ranges', () {
      final a = List<double>.filled(192, 0.0);
      // distance = 0.8 -> between 0.6 and 1.15 => [75, 85]
      final b = List<double>.filled(192, 0.0)..[0] = 0.8;
      final moderateScore = service.computeSimilarityScore(a, b);
      expect(moderateScore, greaterThanOrEqualTo(75.0));
      expect(moderateScore, lessThanOrEqualTo(85.0));

      // distance = 1.4 -> between 1.15 and 1.5 => [0, 75)
      final c = List<double>.filled(192, 0.0)..[0] = 1.4;
      final mismatchScore = service.computeSimilarityScore(a, c);
      expect(mismatchScore, greaterThanOrEqualTo(0.0));
      expect(mismatchScore, lessThan(75.0));
    });

    test('computeSimilarityScore throws ArgumentError on mismatched or empty vectors', () {
      expect(
        () => service.computeSimilarityScore(const [], const []),
        throwsArgumentError,
      );
      expect(
        () => service.computeSimilarityScore(const [0.1, 0.2], const [0.1]),
        throwsArgumentError,
      );
    });
  });
}
