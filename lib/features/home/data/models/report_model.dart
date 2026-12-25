import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:equatable/equatable.dart';

class Report extends Equatable {
  final String id;
  final String rawTitle; // trash | road | flood
  final String imageUrl;
  final String status;
  final String createdAt;
  final String district;
  final String description;
  final String severity;
  final String department;
  final String afterImageUrl;
  final double? lat;
  final double? lng;
  final int upvotes;

  const Report({
    required this.id,
    required this.rawTitle,
    required this.imageUrl,
    required this.status,
    required this.createdAt,
    this.district = '',
    this.description = '',
    this.severity = 'medium',
    this.department = '',
    this.afterImageUrl = '',
    this.lat,
    this.lng,
    this.upvotes = 1,
  });

  String get displayTitle {
    switch (rawTitle.toLowerCase()) {
      case 'trash':
        return 'مشكلة القمامة في الحي';
      case 'flood':
        return 'مشكلة الصرف الصحي في الحي';
      case 'road':
        return 'مشكلة في الطريق في الحي';
      default:
        return rawTitle;
    }
  }

  String localizedTitle(bool isEnglish) {
    if (!isEnglish) return displayTitle;
    switch (rawTitle.toLowerCase()) {
      case 'trash':
        return 'Neighborhood Trash Issue';
      case 'flood':
        return 'Neighborhood Sewage Issue';
      case 'road':
        return 'Neighborhood Road Issue';
      default:
        return rawTitle;
    }
  }

  String get title => displayTitle;

  String get ticketNumber =>
      'رقم الشكوى ${id.length >= 6 ? id.substring(id.length - 6) : id}';

  String localizedTicketNumber(bool isEnglish) => isEnglish
      ? 'Ticket #${id.length >= 6 ? id.substring(id.length - 6) : id}'
      : ticketNumber;

  String localizedStatus(bool isEnglish) {
    if (!isEnglish) return status;
    if (isCompleted) return 'Resolved';
    final trimmed = status.trim();
    if (trimmed == 'تحت التصليح') return 'Under Repair';
    if (trimmed == 'قيد المراجعه' || trimmed == 'قيد المراجعة') {
      return 'Under Review';
    }
    return status;
  }

  bool get isCompleted =>
      status == 'تم التصليح' || status == 'تم حل المشكلة يا بطل';

  String get formattedDate {
    try {
      final dt = DateTime.parse(createdAt);
      return '${dt.day.toString().padLeft(2, '0')}/'
          '${dt.month.toString().padLeft(2, '0')}/'
          '${dt.year}';
    } catch (_) {
      return createdAt;
    }
  }

  factory Report.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>? ?? {};

    String createdDateStr = '';
    final createdAtRaw = data['createdAt'];
    if (createdAtRaw is Timestamp) {
      createdDateStr = createdAtRaw.toDate().toIso8601String();
    } else if (createdAtRaw is String) {
      createdDateStr = createdAtRaw;
    } else {
      createdDateStr = DateTime.now().toIso8601String();
    }

    final location = data['location'] as Map<String, dynamic>?;

    return Report(
      id: doc.id,
      rawTitle: data['title'] as String? ?? '',
      imageUrl: data['imageUrl'] as String? ?? '',
      status: data['status'] as String? ?? 'قيد المراجعه',
      createdAt: createdDateStr,
      district: data['district'] as String? ?? '',
      description: data['description'] as String? ?? '',
      severity: data['severity'] as String? ?? 'medium',
      department: data['department'] as String? ?? '',
      afterImageUrl: data['afterImageUrl'] as String? ?? '',
      lat: (location?['lat'] as num?)?.toDouble(),
      lng: (location?['long'] as num?)?.toDouble() ??
          (location?['lng'] as num?)?.toDouble(),
      upvotes: (data['upvotes'] as num?)?.toInt() ?? 1,
    );
  }

  factory Report.fromJson(Map<String, dynamic> json) {
    final location = json['location'] as Map<String, dynamic>?;
    return Report(
      id: (json['_id'] ?? json['id']) as String? ?? '',
      rawTitle: json['title'] as String? ?? '',
      imageUrl: json['imageUrl'] as String? ?? '',
      status: json['status'] as String? ?? 'قيد المراجعه',
      createdAt: json['createdAt'] as String? ?? '',
      district: json['district'] as String? ?? '',
      description: json['description'] as String? ?? '',
      severity: json['severity'] as String? ?? 'medium',
      department: json['department'] as String? ?? '',
      afterImageUrl: json['afterImageUrl'] as String? ?? '',
      lat: (location?['lat'] as num?)?.toDouble(),
      lng: (location?['long'] as num?)?.toDouble() ??
          (location?['lng'] as num?)?.toDouble(),
      upvotes: (json['upvotes'] as num?)?.toInt() ?? 1,
    );
  }

  @override
  List<Object?> get props => [
        id,
        rawTitle,
        imageUrl,
        status,
        createdAt,
        district,
        description,
        severity,
        department,
        afterImageUrl,
        lat,
        lng,
        upvotes,
      ];
}
