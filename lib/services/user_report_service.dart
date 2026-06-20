import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:copilot/models/user_report_model.dart';
import 'package:copilot/services/auth_service.dart';

class UserReportService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final AuthService _authService;

  UserReportService({AuthService? authService})
    : _authService = authService ?? AuthService();

  CollectionReference<Map<String, dynamic>> get _reportsCollection =>
      _firestore.collection('user_reports');

  /// Report a user
  Future<void> reportUser({
    required String reportedUserId,
    required ReportReason reason,
    required String description,
    String? rideId,
    String? bookingId,
    List<String>? evidenceUrls,
  }) async {
    final user = _authService.currentUser;
    if (user == null) throw Exception('Not authenticated');

    if (user.uid == reportedUserId) {
      throw Exception('Cannot report yourself');
    }

    final reportId = _reportsCollection.doc().id;
    final report = UserReportModel(
      id: reportId,
      reporterId: user.uid,
      reportedUserId: reportedUserId,
      rideId: rideId,
      bookingId: bookingId,
      reason: reason,
      description: description,
      status: ReportStatus.pending,
      createdAt: DateTime.now(),
      evidenceUrls: evidenceUrls,
    );

    await _reportsCollection.doc(reportId).set(report.toJson());

    // Notify admin
    await _firestore.collection('admin_alerts').add({
      'type': 'user_reported',
      'report_id': reportId,
      'reporter_id': user.uid,
      'reported_user_id': reportedUserId,
      'reason': reason.name,
      'ride_id': rideId,
      'booking_id': bookingId,
      'timestamp': Timestamp.now(),
      'status': 'pending',
      'requires_immediate_attention': reason == ReportReason.safetyConcern,
    });
  }
}
