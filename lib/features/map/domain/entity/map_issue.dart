import 'package:equatable/equatable.dart';

class MapIssue extends Equatable {
  final String id;
  final String category;
  final String title;
  final String district;
  final double lat;
  final double lng;
  final String status;
  final String severity;
  final int upvotes;
  final List<String> upvotedBy;
  final DateTime? createdAt;

  const MapIssue({
    required this.id,
    required this.category,
    required this.title,
    required this.district,
    required this.lat,
    required this.lng,
    required this.status,
    required this.severity,
    required this.upvotes,
    required this.upvotedBy,
    this.createdAt,
  });

  bool get isResolved =>
      status.trim() == 'تم التصليح' || status.trim() == 'تم حل المشكلة يا بطل';

  bool hasUserUpvoted(String? uid) => uid != null && upvotedBy.contains(uid);

  String localizedCategory(bool isEnglish) {
    final normalized = category.trim().toLowerCase();
    return switch (normalized) {
      'trash' => isEnglish ? 'Trash' : 'قمامة',
      'flood' => isEnglish ? 'Flooding' : 'فيضان / صرف',
      'road' => isEnglish ? 'Road Damage' : 'تلف في الطريق',
      _ => title.isNotEmpty ? title : category,
    };
  }

  String localizedSeverity(bool isEnglish) {
    return switch (severity.trim().toLowerCase()) {
      'critical' => isEnglish ? 'Critical' : 'عاجلة',
      'low' => isEnglish ? 'Low' : 'منخفضة',
      _ => isEnglish ? 'Medium' : 'متوسطة',
    };
  }

  MapIssue copyWith({
    int? upvotes,
    List<String>? upvotedBy,
  }) {
    return MapIssue(
      id: id,
      category: category,
      title: title,
      district: district,
      lat: lat,
      lng: lng,
      status: status,
      severity: severity,
      upvotes: upvotes ?? this.upvotes,
      upvotedBy: upvotedBy ?? this.upvotedBy,
      createdAt: createdAt,
    );
  }

  @override
  List<Object?> get props => [
        id,
        category,
        title,
        district,
        lat,
        lng,
        status,
        severity,
        upvotes,
        upvotedBy,
        createdAt,
      ];
}
