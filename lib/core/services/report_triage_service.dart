enum ReportSeverity {
  low,
  medium,
  critical;

  String get arabicLabel => switch (this) {
        ReportSeverity.low => 'منخفضة',
        ReportSeverity.medium => 'متوسطة',
        ReportSeverity.critical => 'عاجلة / خطيرة',
      };

  String get englishLabel => switch (this) {
        ReportSeverity.low => 'Low',
        ReportSeverity.medium => 'Medium',
        ReportSeverity.critical => 'Critical',
      };
}

class ReportTriageResult {
  final ReportSeverity severity;
  final String departmentAr;
  final String departmentEn;

  const ReportTriageResult({
    required this.severity,
    required this.departmentAr,
    required this.departmentEn,
  });
}

class ReportTriageService {
  static const List<String> _criticalKeywords = [
    'بلاعة',
    'بلاعه',
    'مفتوحة',
    'مفتوحه',
    'غرق',
    'انهيار',
    'حفرة كبيرة',
    'حفره كبيره',
    'خطر',
    'حريق',
    'كهرباء',
    'manhole',
    'collapse',
    'danger',
    'flooding',
    'fire',
    'electrical',
  ];

  ReportTriageResult evaluate({
    required String category,
    required double confidence,
    String description = '',
  }) {
    final normalizedCategory = category.trim().toLowerCase();
    final normalizedDesc = description.trim().toLowerCase();

    final (deptAr, deptEn) = switch (normalizedCategory) {
      'flood' => ('شركة الصرف الصحي والمياه', 'Water & Sewage Authority'),
      'road' => ('هيئة الطرق والكباري', 'Roads & Bridges Authority'),
      'trash' => ('هيئة النظافة والتجميل', 'Sanitation & Beautification'),
      _ => ('الحي المختص', 'Municipal District Office'),
    };

    final hasHazardKeyword =
        _criticalKeywords.any((kw) => normalizedDesc.contains(kw));

    final ReportSeverity severity;
    if (hasHazardKeyword ||
        (normalizedCategory == 'flood' && confidence >= 0.75)) {
      severity = ReportSeverity.critical;
    } else if (normalizedCategory == 'road' ||
        normalizedCategory == 'flood' ||
        confidence >= 0.65) {
      severity = ReportSeverity.medium;
    } else {
      severity = ReportSeverity.low;
    }

    return ReportTriageResult(
      severity: severity,
      departmentAr: deptAr,
      departmentEn: deptEn,
    );
  }
}
