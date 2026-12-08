import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:equatable/equatable.dart';
import 'package:hai_app/core/styling/app_images.dart';

class CityNews extends Equatable {
  final String id;
  final String title;
  final String description;
  final String imageUrl;

  const CityNews({
    required this.id,
    required this.title,
    required this.description,
    required this.imageUrl,
  });

  factory CityNews.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>? ?? {};
    final img = data['imageUrl'] as String?;
    return CityNews(
      id: doc.id,
      title: data['title'] as String? ?? 'أخبار الحي',
      description: data['description'] as String? ?? '',
      imageUrl: (img != null && img.isNotEmpty) ? img : AppImages.cityImage,
    );
  }

  @override
  List<Object?> get props => [id, title, description, imageUrl];
}
