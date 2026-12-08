import 'package:flutter_test/flutter_test.dart';
import 'package:hai_app/core/services/report_triage_service.dart';

void main() {
  group('ReportTriageService', () {
    final service = ReportTriageService();

    test('routes categories to expected municipal departments', () {
      expect(
        service.evaluate(category: 'flood', confidence: 0.5).departmentAr,
        'شركة الصرف الصحي والمياه',
      );
      expect(
        service.evaluate(category: 'road', confidence: 0.7).departmentAr,
        'هيئة الطرق والكباري',
      );
      expect(
        service.evaluate(category: 'trash', confidence: 0.5).departmentAr,
        'هيئة النظافة والتجميل',
      );
    });

    test('escalates severity to critical on Arabic or English hazard keywords', () {
      final arResult = service.evaluate(
        category: 'road',
        confidence: 0.6,
        description: 'يوجد بلاعة مفتوحة في منتصف الشارع',
      );
      expect(arResult.severity, ReportSeverity.critical);

      final enResult = service.evaluate(
        category: 'trash',
        confidence: 0.5,
        description: 'Fire hazard near electrical box',
      );
      expect(enResult.severity, ReportSeverity.critical);
    });

    test('assigns low severity to routine trash without hazard cues', () {
      final result = service.evaluate(
        category: 'trash',
        confidence: 0.55,
        description: 'تراكم قمامة عند الرصيف',
      );
      expect(result.severity, ReportSeverity.low);
    });
  });
}
