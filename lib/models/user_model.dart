import 'package:cloud_firestore/cloud_firestore.dart';

class UserModel {
  final String id;
  final String email;
  final String phone;
  final String name;
  final String photoUrl;
  final double rating;
  final int totalRides;
  final int totalRatings; // Total number of ratings received
  final String gender; // 'male' | 'female' | 'prefer_not_to_say'
  final DateTime? dateOfBirth;
  final String? city;
  final String? bio;
  final String? smokingPreference; // 'allowed', 'not_allowed', 'no_preference'
  final String? musicPreference; // 'allowed', 'not_allowed', 'no_preference'
  final bool womenOnly; // For drivers: women-only rides
  final List<String> preferredLanguages;
  final Map<String, bool> privacySettings; // What's visible to others
  final double profileCompletionPercentage;
  final bool isIdVerified;
  final bool isDrivingLicenseVerified;
  final bool isEmailVerified;
  final bool isPhoneVerified;
  final bool isVehicleVerified;
  final DateTime createdAt;
  final DateTime updatedAt;

  UserModel({
    required this.id,
    required this.email,
    required this.phone,
    required this.name,
    required this.photoUrl,
    this.gender = 'prefer_not_to_say',
    this.dateOfBirth,
    this.rating = 0.0,
    this.totalRides = 0,
    this.totalRatings = 0,
    this.city,
    this.bio,
    this.smokingPreference,
    this.musicPreference,
    this.womenOnly = false,
    this.preferredLanguages = const [],
    this.privacySettings = const {},
    this.profileCompletionPercentage = 0.0,
    this.isIdVerified = false,
    this.isDrivingLicenseVerified = false,
    this.isEmailVerified = false,
    this.isPhoneVerified = false,
    this.isVehicleVerified = false,
    required this.createdAt,
    required this.updatedAt,
  });

  Map<String, dynamic> toJson() => {
    'id': id,
    'email': email,
    'phone': phone,
    'name': name,
    'photoUrl': photoUrl,
    'gender': gender,
    'dateOfBirth': dateOfBirth != null
        ? Timestamp.fromDate(dateOfBirth!)
        : null,
    'rating': rating,
    'totalRides': totalRides,
    'totalRatings': totalRatings,
    'city': city,
    'bio': bio,
    'smokingPreference': smokingPreference,
    'musicPreference': musicPreference,
    'womenOnly': womenOnly,
    'preferredLanguages': preferredLanguages,
    'privacySettings': privacySettings,
    'profileCompletionPercentage': profileCompletionPercentage,
    'isIdVerified': isIdVerified,
    'isDrivingLicenseVerified': isDrivingLicenseVerified,
    'isEmailVerified': isEmailVerified,
    'isPhoneVerified': isPhoneVerified,
    'isVehicleVerified': isVehicleVerified,
    'createdAt': Timestamp.fromDate(createdAt),
    'updatedAt': Timestamp.fromDate(updatedAt),
  };

  factory UserModel.fromJson(Map<String, dynamic> json) => UserModel(
    id: json['id'] ?? '',
    email: json['email'] ?? '',
    phone: json['phone'] ?? '',
    name: json['name'] ?? '',
    photoUrl: json['photoUrl'] ?? '',
    gender: (json['gender'] ?? 'prefer_not_to_say') as String,
    dateOfBirth: (json['dateOfBirth'] is Timestamp)
        ? (json['dateOfBirth'] as Timestamp).toDate()
        : null,
    rating: (json['rating'] ?? 0.0).toDouble(),
    totalRides: json['totalRides'] ?? 0,
    totalRatings: json['totalRatings'] ?? 0,
    city: json['city']?.toString(),
    bio: json['bio']?.toString(),
    smokingPreference: json['smokingPreference']?.toString(),
    musicPreference: json['musicPreference']?.toString(),
    womenOnly: (json['womenOnly'] ?? false) == true,
    preferredLanguages: (json['preferredLanguages'] ?? []).cast<String>(),
    privacySettings: (json['privacySettings'] ?? {}).cast<String, bool>(),
    profileCompletionPercentage: (json['profileCompletionPercentage'] ?? 0.0)
        .toDouble(),
    isIdVerified: (json['isIdVerified'] ?? false) == true,
    isDrivingLicenseVerified:
        (json['isDrivingLicenseVerified'] ?? false) == true,
    isEmailVerified: (json['isEmailVerified'] ?? false) == true,
    isPhoneVerified: (json['isPhoneVerified'] ?? false) == true,
    isVehicleVerified: (json['isVehicleVerified'] ?? false) == true,
    createdAt: (json['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    updatedAt: (json['updatedAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
  );

  UserModel copyWith({
    String? id,
    String? email,
    String? phone,
    String? name,
    String? photoUrl,
    String? gender,
    DateTime? dateOfBirth,
    double? rating,
    int? totalRides,
    int? totalRatings,
    String? city,
    String? bio,
    String? smokingPreference,
    String? musicPreference,
    bool? womenOnly,
    List<String>? preferredLanguages,
    Map<String, bool>? privacySettings,
    double? profileCompletionPercentage,
    bool? isIdVerified,
    bool? isDrivingLicenseVerified,
    bool? isEmailVerified,
    bool? isPhoneVerified,
    bool? isVehicleVerified,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) => UserModel(
    id: id ?? this.id,
    email: email ?? this.email,
    phone: phone ?? this.phone,
    name: name ?? this.name,
    photoUrl: photoUrl ?? this.photoUrl,
    gender: gender ?? this.gender,
    dateOfBirth: dateOfBirth ?? this.dateOfBirth,
    rating: rating ?? this.rating,
    totalRides: totalRides ?? this.totalRides,
    totalRatings: totalRatings ?? this.totalRatings,
    city: city ?? this.city,
    bio: bio ?? this.bio,
    smokingPreference: smokingPreference ?? this.smokingPreference,
    musicPreference: musicPreference ?? this.musicPreference,
    womenOnly: womenOnly ?? this.womenOnly,
    preferredLanguages: preferredLanguages ?? this.preferredLanguages,
    privacySettings: privacySettings ?? this.privacySettings,
    profileCompletionPercentage:
        profileCompletionPercentage ?? this.profileCompletionPercentage,
    isIdVerified: isIdVerified ?? this.isIdVerified,
    isDrivingLicenseVerified:
        isDrivingLicenseVerified ?? this.isDrivingLicenseVerified,
    isEmailVerified: isEmailVerified ?? this.isEmailVerified,
    isPhoneVerified: isPhoneVerified ?? this.isPhoneVerified,
    isVehicleVerified: isVehicleVerified ?? this.isVehicleVerified,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
  );
}
