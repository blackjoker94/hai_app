class User {
  final String userId;
  final bool isAdmin;
  final bool isVerified;
  final String name;
  final String nationalId;
  final String address;
  final String email;
  final int points;
  final String? photoUrl;

  User({
    required this.userId,
    required this.isAdmin,
    this.isVerified = false,
    required this.name,
    required this.nationalId,
    required this.address,
    this.email = '',
    this.points = 0,
    this.photoUrl,
  });

  factory User.fromFirestore(Map<String, dynamic> json, String docId) {
    final rawPhoto = (json['photoUrl'] as String?)?.trim();
    return User(
      userId: docId,
      isAdmin: json['isAdmin'] as bool? ?? false,
      isVerified: json['isVerified'] as bool? ?? false,
      name: json['name'] as String? ?? '',
      nationalId: json['nationalId'] as String? ?? '',
      address: json['address'] as String? ?? '',
      email: json['email'] as String? ?? '',
      points: (json['points'] as num?)?.toInt() ?? 0,
      photoUrl: (rawPhoto != null && rawPhoto.isNotEmpty) ? rawPhoto : null,
    );
  }

  factory User.fromJson(Map<String, dynamic> json) {
    final rawPhoto = (json['photoUrl'] as String?)?.trim();
    return User(
      userId: (json['userId'] ?? json['uid'] ?? json['_id']) as String? ?? '',
      isAdmin: json['isAdmin'] as bool? ?? false,
      isVerified: json['isVerified'] as bool? ?? false,
      name: json['name'] as String? ?? '',
      nationalId: json['nationalId'] as String? ?? '',
      address: json['address'] as String? ?? '',
      email: json['email'] as String? ?? '',
      points: (json['points'] as num?)?.toInt() ?? 0,
      photoUrl: (rawPhoto != null && rawPhoto.isNotEmpty) ? rawPhoto : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'userId': userId,
      'isAdmin': isAdmin,
      'isVerified': isVerified,
      'name': name,
      'nationalId': nationalId,
      'address': address,
      'email': email,
      'points': points,
      'photoUrl': photoUrl,
    };
  }

  Map<String, dynamic> toFirestore() {
    return {
      'isAdmin': isAdmin,
      'isVerified': isVerified,
      'name': name,
      'nationalId': nationalId,
      'address': address,
      'email': email,
      'points': points,
      if (photoUrl != null) 'photoUrl': photoUrl,
    };
  }
}