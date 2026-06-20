import 'package:cloud_firestore/cloud_firestore.dart';

enum VerificationType {
  governmentId,
  drivingLicense,
  vehicleRegistration,
  insurance,
  pollutionCertificate,
  selfie,
}

enum VerificationStatus { pending, verifying, approved, rejected, expired }

class VerificationModel {
  final String id;
  final String userId;
  final VerificationType type;
  final VerificationStatus status;
  final String? documentUrl; // URL to uploaded document/image
  final String? selfieUrl; // URL to selfie image
  final Map<String, dynamic>? extractedData; // OCR extracted data
  final String? rejectionReason;
  final DateTime? expiryDate; // For licenses, insurance, etc.
  final DateTime submittedAt;
  final DateTime? reviewedAt;
  final String? reviewedBy; // Admin user ID
  final double? faceMatchScore; // Face matching confidence score
  final bool livenessDetected; // Whether liveness was detected
  final Map<String, dynamic>? metadata; // Additional metadata

  VerificationModel({
    required this.id,
    required this.userId,
    required this.type,
    required this.status,
    this.documentUrl,
    this.selfieUrl,
    this.extractedData,
    this.rejectionReason,
    this.expiryDate,
    required this.submittedAt,
    this.reviewedAt,
    this.reviewedBy,
    this.faceMatchScore,
    this.livenessDetected = false,
    this.metadata,
  });

  Map<String, dynamic> toJson() => {
    'id': id,
    'user_id': userId,
    'type': type.name,
    'status': status.name,
    'document_url': documentUrl,
    'selfie_url': selfieUrl,
    'extracted_data': extractedData,
    'rejection_reason': rejectionReason,
    'expiry_date': expiryDate != null ? Timestamp.fromDate(expiryDate!) : null,
    'submitted_at': Timestamp.fromDate(submittedAt),
    'reviewed_at': reviewedAt != null ? Timestamp.fromDate(reviewedAt!) : null,
    'reviewed_by': reviewedBy,
    'face_match_score': faceMatchScore,
    'liveness_detected': livenessDetected,
    'metadata': metadata,
  };

  factory VerificationModel.fromJson(Map<String, dynamic> json) {
    return VerificationModel(
      id: (json['id'] ?? '').toString(),
      userId: (json['user_id'] ?? json['userId'] ?? '').toString(),
      type: VerificationType.values.firstWhere(
        (e) => e.name == (json['type'] ?? ''),
        orElse: () => VerificationType.governmentId,
      ),
      status: VerificationStatus.values.firstWhere(
        (e) => e.name == (json['status'] ?? ''),
        orElse: () => VerificationStatus.pending,
      ),
      documentUrl:
          json['document_url']?.toString() ?? json['documentUrl']?.toString(),
      selfieUrl:
          json['selfie_url']?.toString() ?? json['selfieUrl']?.toString(),
      extractedData: json['extracted_data'] ?? json['extractedData'],
      rejectionReason:
          json['rejection_reason']?.toString() ??
          json['rejectionReason']?.toString(),
      expiryDate: _parseDate(json['expiry_date'] ?? json['expiryDate']),
      submittedAt:
          _parseDate(json['submitted_at'] ?? json['submittedAt']) ??
          DateTime.now(),
      reviewedAt: _parseDate(json['reviewed_at'] ?? json['reviewedAt']),
      reviewedBy:
          json['reviewed_by']?.toString() ?? json['reviewedBy']?.toString(),
      faceMatchScore: json['face_match_score'] != null
          ? (json['face_match_score'] as num).toDouble()
          : json['faceMatchScore'] != null
          ? (json['faceMatchScore'] as num).toDouble()
          : null,
      livenessDetected:
          (json['liveness_detected'] ?? json['livenessDetected'] ?? false) ==
          true,
      metadata: json['metadata'],
    );
  }

  static DateTime? _parseDate(dynamic value) {
    if (value == null) return null;
    try {
      if (value is Timestamp) return value.toDate();
      if (value is DateTime) return value;
      if (value is String && value.isNotEmpty) {
        return DateTime.tryParse(value);
      }
    } catch (_) {}
    return null;
  }

  VerificationModel copyWith({
    String? id,
    String? userId,
    VerificationType? type,
    VerificationStatus? status,
    String? documentUrl,
    String? selfieUrl,
    Map<String, dynamic>? extractedData,
    String? rejectionReason,
    DateTime? expiryDate,
    DateTime? submittedAt,
    DateTime? reviewedAt,
    String? reviewedBy,
    double? faceMatchScore,
    bool? livenessDetected,
    Map<String, dynamic>? metadata,
  }) {
    return VerificationModel(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      type: type ?? this.type,
      status: status ?? this.status,
      documentUrl: documentUrl ?? this.documentUrl,
      selfieUrl: selfieUrl ?? this.selfieUrl,
      extractedData: extractedData ?? this.extractedData,
      rejectionReason: rejectionReason ?? this.rejectionReason,
      expiryDate: expiryDate ?? this.expiryDate,
      submittedAt: submittedAt ?? this.submittedAt,
      reviewedAt: reviewedAt ?? this.reviewedAt,
      reviewedBy: reviewedBy ?? this.reviewedBy,
      faceMatchScore: faceMatchScore ?? this.faceMatchScore,
      livenessDetected: livenessDetected ?? this.livenessDetected,
      metadata: metadata ?? this.metadata,
    );
  }
}
