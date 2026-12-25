import 'package:flutter_test/flutter_test.dart';
import 'package:hai_app/features/home/data/models/hero_progress.dart';
import 'package:hai_app/features/home/data/models/report_model.dart';

void main() {
  group('Report model tests', () {
    test('isCompleted returns true when status is تم التصليح (Dashboard status)', () {
      const report = Report(
        id: 'rep_123',
        rawTitle: 'trash',
        imageUrl: 'https://example.com/img.jpg',
        status: 'تم التصليح',
        createdAt: '2026-09-01T12:00:00Z',
      );

      expect(report.isCompleted, isTrue);
    });

    test('isCompleted returns true when status is legacy تم حل المشكلة يا بطل', () {
      const report = Report(
        id: 'rep_124',
        rawTitle: 'flood',
        imageUrl: 'https://example.com/img.jpg',
        status: 'تم حل المشكلة يا بطل',
        createdAt: '2026-09-01T12:00:00Z',
      );

      expect(report.isCompleted, isTrue);
    });

    test('isCompleted returns false when status is قيد المراجعه', () {
      const report = Report(
        id: 'rep_125',
        rawTitle: 'road',
        imageUrl: 'https://example.com/img.jpg',
        status: 'قيد المراجعه',
        createdAt: '2026-09-01T12:00:00Z',
      );

      expect(report.isCompleted, isFalse);
    });

    test('isCompleted returns false when status is تحت التصليح', () {
      const report = Report(
        id: 'rep_126',
        rawTitle: 'road',
        imageUrl: 'https://example.com/img.jpg',
        status: 'تحت التصليح',
        createdAt: '2026-09-01T12:00:00Z',
      );

      expect(report.isCompleted, isFalse);
    });

    test('localizedTitle returns Arabic or English titles', () {
      const report = Report(
        id: 'rep_127',
        rawTitle: 'trash',
        imageUrl: 'https://example.com/img.jpg',
        status: 'قيد المراجعه',
        createdAt: '2026-09-01T12:00:00Z',
      );

      expect(report.localizedTitle(false), 'مشكلة القمامة في الحي');
      expect(report.localizedTitle(true), 'Neighborhood Trash Issue');
    });

    test('localizedStatus returns Arabic or English statuses', () {
      const underReview = Report(
        id: 'rep_128',
        rawTitle: 'road',
        imageUrl: '',
        status: 'قيد المراجعه',
        createdAt: '2026-09-01T12:00:00Z',
      );
      const resolved = Report(
        id: 'rep_129',
        rawTitle: 'flood',
        imageUrl: '',
        status: 'تم التصليح',
        createdAt: '2026-09-01T12:00:00Z',
      );

      expect(underReview.localizedStatus(true), 'Under Review');
      expect(resolved.localizedStatus(true), 'Resolved');
      expect(resolved.localizedStatus(false), 'تم التصليح');
    });

    test('HeroProgress.localizedRank maps Arabic ranks to English', () {
      expect(HeroProgress.localizedRank('مبتدئ', isEnglish: true), 'Beginner');
      expect(HeroProgress.localizedRank('مساعد', isEnglish: true), 'Helper');
      expect(HeroProgress.localizedRank('بطل', isEnglish: true), 'Hero');
      expect(HeroProgress.localizedRank('الكبير', isEnglish: true), 'Legend');
      expect(HeroProgress.localizedRank('بطل', isEnglish: false), 'بطل');
    });
  });
}
