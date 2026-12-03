import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/attendance_record_model.dart';
import '../models/attendance_session_model.dart';
import '../models/user_model.dart';

/// Service untuk berkomunikasi dengan Cloud Firestore.
/// Menangani profil pengguna (`users`), sesi (`attendance_sessions`),
/// dan catatan presensi (`attendance_records`).
class FirestoreService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> get _usersRef =>
      _db.collection('users');

  CollectionReference<Map<String, dynamic>> get _sessionsRef =>
      _db.collection('attendance_sessions');

  CollectionReference<Map<String, dynamic>> get _recordsRef =>
      _db.collection('attendance_records');

  // ===========================================================================
  // USER PROFILE
  // ===========================================================================

  /// Membuat dokumen profil pengguna baru di Firestore saat registrasi.
  /// Role selalu ditetapkan sebagai `participant` demi keamanan.
  Future<void> createUserProfile({
    required String uid,
    required String displayName,
    required String email,
    String? phone,
  }) async {
    final trimmedPhone = phone?.trim();
    await _usersRef.doc(uid).set({
      'uid': uid,
      'displayName': displayName.trim(),
      'email': email.trim(),
      'phone': (trimmedPhone == null || trimmedPhone.isEmpty)
          ? null
          : trimmedPhone,
      'role': 'participant',
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  /// Mengambil data profil pengguna satu kali berdasarkan [uid].
  Future<UserModel?> getUserProfile(String uid) async {
    final doc = await _usersRef.doc(uid).get();
    if (!doc.exists) return null;
    return UserModel.fromFirestore(doc);
  }

  /// Mendengarkan perubahan data profil pengguna secara real-time berdasarkan [uid].
  Stream<UserModel?> streamUserProfile(String uid) {
    return _usersRef.doc(uid).snapshots().map((doc) {
      if (!doc.exists) return null;
      return UserModel.fromFirestore(doc);
    });
  }

  /// Memperbarui profil yang diizinkan (nama lengkap dan nomor telepon).
  /// Email dan role tidak boleh diubah melalui fitur edit profil biasa.
  Future<void> updateUserProfile({
    required String uid,
    required String displayName,
    String? phone,
  }) async {
    final trimmedPhone = phone?.trim();
    await _usersRef.doc(uid).update({
      'displayName': displayName.trim(),
      'phone': (trimmedPhone == null || trimmedPhone.isEmpty)
          ? null
          : trimmedPhone,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  // ===========================================================================
  // ATTENDANCE SESSIONS
  // ===========================================================================

  /// Mendengarkan seluruh sesi presensi (untuk Admin, termasuk draft/cancelled).
  Stream<List<AttendanceSessionModel>> streamAllSessions() {
    return _sessionsRef
        .orderBy('startAt', descending: true)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs
          .map((doc) => AttendanceSessionModel.fromFirestore(doc))
          .toList();
    });
  }

  /// Mendengarkan sesi yang sudah dipublikasikan (untuk Participant).
  /// Diurutkan di sisi klien agar tidak memerlukan composite index tambahan.
  Stream<List<AttendanceSessionModel>> streamPublishedSessions() {
    return _sessionsRef
        .where('status', isEqualTo: 'published')
        .snapshots()
        .map((snapshot) {
      final list = snapshot.docs
          .map((doc) => AttendanceSessionModel.fromFirestore(doc))
          .toList();
      list.sort((a, b) => b.startAt.compareTo(a.startAt));
      return list;
    });
  }

  /// Mendengarkan detail satu sesi berdasarkan [sessionId].
  Stream<AttendanceSessionModel?> streamSessionById(String sessionId) {
    return _sessionsRef.doc(sessionId).snapshots().map((doc) {
      if (!doc.exists) return null;
      return AttendanceSessionModel.fromFirestore(doc);
    });
  }

  /// Membuat sesi presensi baru di Firestore dan mengembalikan ID dokumennya.
  Future<String> createSession(AttendanceSessionModel session) async {
    final docRef = await _sessionsRef.add(session.toMap(isNew: true));
    return docRef.id;
  }

  /// Memperbarui seluruh data sesi presensi yang sudah ada.
  Future<void> updateSession(AttendanceSessionModel session) async {
    await _sessionsRef.doc(session.id).update(session.toMap(isNew: false));
  }

  /// Memperbarui status sesi secara cepat (draft, published, cancelled, completed).
  Future<void> updateSessionStatus(String sessionId, String status) async {
    await _sessionsRef.doc(sessionId).update({
      'status': status,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  // ===========================================================================
  // ATTENDANCE RECORDS
  // ===========================================================================

  /// Mendengarkan catatan presensi seorang peserta pada satu sesi tertentu.
  Stream<AttendanceRecordModel?> streamAttendanceRecord(
    String sessionId,
    String participantUid,
  ) {
    final docId = AttendanceRecordModel.buildDocId(sessionId, participantUid);
    return _recordsRef.doc(docId).snapshots().map((doc) {
      if (!doc.exists) return null;
      return AttendanceRecordModel.fromFirestore(doc);
    });
  }

  /// Mendengarkan seluruh riwayat presensi milik seorang peserta.
  Stream<List<AttendanceRecordModel>> streamParticipantHistory(
    String participantUid,
  ) {
    return _recordsRef
        .where('participantUid', isEqualTo: participantUid)
        .snapshots()
        .map((snapshot) {
      final list = snapshot.docs
          .map((doc) => AttendanceRecordModel.fromFirestore(doc))
          .toList();
      list.sort((a, b) {
        final aTime = a.createdAt ?? a.checkInAt ?? DateTime(2000);
        final bTime = b.createdAt ?? b.checkInAt ?? DateTime(2000);
        return bTime.compareTo(aTime);
      });
      return list;
    });
  }

  /// Mendengarkan seluruh daftar presensi peserta pada satu sesi (untuk Monitoring Admin).
  Stream<List<AttendanceRecordModel>> streamSessionAttendance(
    String sessionId,
  ) {
    return _recordsRef
        .where('sessionId', isEqualTo: sessionId)
        .snapshots()
        .map((snapshot) {
      final list = snapshot.docs
          .map((doc) => AttendanceRecordModel.fromFirestore(doc))
          .toList();
      list.sort((a, b) {
        final aTime = a.checkInAt ?? DateTime(2000);
        final bTime = b.checkInAt ?? DateTime(2000);
        return aTime.compareTo(bTime);
      });
      return list;
    });
  }

  /// Menyimpan data check-in dengan transaksi Firestore untuk mencegah presensi ganda.
  Future<String> submitCheckIn({
    required AttendanceSessionModel session,
    required String participantUid,
    required String participantName,
    required String photoPath,
  }) async {
    if (session.status != 'published') {
      throw Exception('Sesi tidak aktif atau belum dipublikasikan.');
    }

    final now = DateTime.now();
    if (now.isBefore(session.checkInOpensAt)) {
      throw Exception('Waktu check-in belum dibuka.');
    }
    if (now.isAfter(session.checkInClosesAt)) {
      throw Exception('Waktu check-in sudah ditutup.');
    }

    final checkInStatus =
        !now.isAfter(session.checkInOnTimeUntil) ? 'on_time' : 'late';
    final docId = AttendanceRecordModel.buildDocId(session.id, participantUid);
    final docRef = _recordsRef.doc(docId);

    await _db.runTransaction((transaction) async {
      final existing = await transaction.get(docRef);
      if (existing.exists) {
        throw Exception('Anda sudah melakukan check-in pada sesi ini.');
      }

      transaction.set(docRef, {
        'sessionId': session.id,
        'sessionTitle': session.title,
        'participantUid': participantUid,
        'participantName': participantName,
        'checkInAt': FieldValue.serverTimestamp(),
        'checkInStatus': checkInStatus,
        'checkInPhotoPath': photoPath,
        'checkOutAt': null,
        'checkOutStatus': 'not_yet',
        'checkOutPhotoPath': null,
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
    });

    return checkInStatus;
  }

  /// Menyimpan data check-out dengan transaksi Firestore untuk memastikan peserta
  /// sudah check-in dan tidak melakukan check-out dua kali.
  Future<String> submitCheckOut({
    required AttendanceSessionModel session,
    required String participantUid,
    required String photoPath,
  }) async {
    final now = DateTime.now();
    if (now.isBefore(session.checkOutOpensAt)) {
      throw Exception('Waktu check-out belum dibuka.');
    }
    if (now.isAfter(session.checkOutClosesAt)) {
      throw Exception('Waktu check-out sudah ditutup.');
    }

    final checkOutStatus =
        !now.isAfter(session.checkOutDueAt) ? 'on_time' : 'late';
    final docId = AttendanceRecordModel.buildDocId(session.id, participantUid);
    final docRef = _recordsRef.doc(docId);

    await _db.runTransaction((transaction) async {
      final existing = await transaction.get(docRef);
      if (!existing.exists) {
        throw Exception('Anda harus melakukan check-in terlebih dahulu.');
      }

      final data = existing.data();
      if (data?['checkOutAt'] != null) {
        throw Exception('Anda sudah melakukan check-out pada sesi ini.');
      }

      transaction.update(docRef, {
        'checkOutAt': FieldValue.serverTimestamp(),
        'checkOutStatus': checkOutStatus,
        'checkOutPhotoPath': photoPath,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    });

    return checkOutStatus;
  }
}
