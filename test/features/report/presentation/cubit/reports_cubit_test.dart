import 'package:flutter_test/flutter_test.dart';
import 'package:hai_app/features/home/data/models/report_model.dart';
import 'package:hai_app/features/report/presentation/cubit/report_state.dart';

void main() {
  const r1 = Report(
    id: 'abc111',
    rawTitle: 'trash',
    imageUrl: '',
    status: 'قيد المراجعه',
    createdAt: '2026-09-01T10:00:00Z',
    district: 'المعادي',
    severity: 'low',
    department: 'هيئة النظافة',
  );
  const r2 = Report(
    id: 'xyz222',
    rawTitle: 'flood',
    imageUrl: '',
    status: 'تم التصليح',
    createdAt: '2026-09-02T10:00:00Z',
    district: 'مدينة نصر',
    severity: 'critical',
    department: 'شركة الصرف الصحي',
  );

  test('filters reports by searchQuery across title, district, and id', () {
    const base = ReportsState(
      status: ReportsStatus.success,
      allReports: [r1, r2],
    );

    expect(
      base.copyWith(searchQuery: 'المعادي').filteredReports.map((r) => r.id),
      ['abc111'],
    );
    expect(
      base.copyWith(searchQuery: 'sewage').filteredReports.map((r) => r.id),
      ['xyz222'],
    );
    expect(
      base.copyWith(searchQuery: 'xyz222').filteredReports.map((r) => r.id),
      ['xyz222'],
    );
  });

  test('filters reports by severity combined with status tab', () {
    const base = ReportsState(
      status: ReportsStatus.success,
      allReports: [r1, r2],
    );

    expect(
      base
          .copyWith(selectedSeverity: 'critical')
          .filteredReports
          .map((r) => r.id),
      ['xyz222'],
    );
    expect(
      base
          .copyWith(selectedFilterIndex: 1, selectedSeverity: 'critical')
          .filteredReports,
      isEmpty,
    );
    expect(
      base
          .copyWith(selectedFilterIndex: 2, selectedSeverity: 'critical')
          .filteredReports
          .map((r) => r.id),
      ['xyz222'],
    );
  });
}
