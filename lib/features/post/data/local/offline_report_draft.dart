class OfflineReportDraft {
  final String id;
  final String imagePath;
  final double lat;
  final double lng;
  final String title;
  final String district;
  final String description;
  final String severity;
  final String department;
  final Map<String, dynamic>? aiFeedback;
  final String? ownerUid;
  final DateTime createdAt;

  const OfflineReportDraft({
    required this.id,
    required this.imagePath,
    required this.lat,
    required this.lng,
    required this.title,
    required this.district,
    required this.description,
    required this.severity,
    required this.department,
    this.aiFeedback,
    this.ownerUid,
    required this.createdAt,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'imagePath': imagePath,
      'lat': lat,
      'lng': lng,
      'title': title,
      'district': district,
      'description': description,
      'severity': severity,
      'department': department,
      'aiFeedback': aiFeedback,
      if (ownerUid != null) 'ownerUid': ownerUid,
      'createdAt': createdAt.toIso8601String(),
    };
  }

  factory OfflineReportDraft.fromMap(Map<dynamic, dynamic> map) {
    final feedbackRaw = map['aiFeedback'];
    return OfflineReportDraft(
      id: map['id'] as String? ?? '',
      imagePath: map['imagePath'] as String? ?? '',
      lat: (map['lat'] as num?)?.toDouble() ?? 0.0,
      lng: (map['lng'] as num?)?.toDouble() ?? 0.0,
      title: map['title'] as String? ?? 'other',
      district: map['district'] as String? ?? 'القاهرة',
      description: map['description'] as String? ?? '',
      severity: map['severity'] as String? ?? 'medium',
      department: map['department'] as String? ?? '',
      aiFeedback: feedbackRaw is Map
          ? Map<String, dynamic>.from(
              feedbackRaw.map((k, v) => MapEntry(k.toString(), v)),
            )
          : null,
      ownerUid: map['ownerUid'] as String?,
      createdAt:
          DateTime.tryParse(map['createdAt'] as String? ?? '') ?? DateTime.now(),
    );
  }
}
