import 'package:cloud_firestore/cloud_firestore.dart';

/// Model data catatan presensi peserta pada collection `attendance_records/{sessionId_uid}`.
class AttendanceRecordModel {
  final String id;
  final String sessionId;
  final String sessionTitle;
  final String participantUid;
  final String participantName;
  final DateTime? checkInAt;
  final String checkInStatus; // on_time, late
  final String? checkInPhotoPath;
  final DateTime? checkOutAt;
  final String checkOutStatus; // not_yet, on_time, late
  final String? checkOutPhotoPath;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  const AttendanceRecordModel({
    required this.id,
    required this.sessionId,
    required this.sessionTitle,
    required this.participantUid,
    required this.participantName,
    this.checkInAt,
    required this.checkInStatus,
    this.checkInPhotoPath,
    this.checkOutAt,
    required this.checkOutStatus,
    this.checkOutPhotoPath,
    this.createdAt,
    this.updatedAt,
  });

  /// Mengembalikan `true` jika peserta sudah melakukan check-in.
  bool get hasCheckedIn => checkInAt != null;

  /// Mengembalikan `true` jika peserta sudah melakukan check-out.
  bool get hasCheckedOut => checkOutAt != null;

  /// Membuat ID dokumen unik gabungan `sessionId_uid` agar 1 peserta hanya punya 1 data per sesi.
  static String buildDocId(String sessionId, String participantUid) {
    return '${sessionId}_$participantUid';
  }

  /// Membuat [AttendanceRecordModel] dari dokumen Firestore.
  factory AttendanceRecordModel.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = doc.data() ?? {};
    return AttendanceRecordModel(
      id: doc.id,
      sessionId: data['sessionId'] as String? ?? '',
      sessionTitle: data['sessionTitle'] as String? ?? 'Sesi Presensi',
      participantUid: data['participantUid'] as String? ?? '',
      participantName: data['participantName'] as String? ?? '',
      checkInAt: (data['checkInAt'] as Timestamp?)?.toDate(),
      checkInStatus: data['checkInStatus'] as String? ?? 'on_time',
      checkInPhotoPath: data['checkInPhotoPath'] as String?,
      checkOutAt: (data['checkOutAt'] as Timestamp?)?.toDate(),
      checkOutStatus: data['checkOutStatus'] as String? ?? 'not_yet',
      checkOutPhotoPath: data['checkOutPhotoPath'] as String?,
      createdAt: (data['createdAt'] as Timestamp?)?.toDate(),
      updatedAt: (data['updatedAt'] as Timestamp?)?.toDate(),
    );
  }
}
