import 'package:cloud_firestore/cloud_firestore.dart';

/// Model data sesi presensi pada collection `attendance_sessions/{sessionId}`.
class AttendanceSessionModel {
  final String id;
  final String title;
  final String description;
  final String location;
  final DateTime startAt;
  final DateTime endAt;
  final DateTime checkInOpensAt;
  final DateTime checkInOnTimeUntil;
  final DateTime checkInClosesAt;
  final DateTime checkOutOpensAt;
  final DateTime checkOutDueAt;
  final DateTime checkOutClosesAt;
  final String status; // draft, published, cancelled, completed
  final String createdBy;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  const AttendanceSessionModel({
    required this.id,
    required this.title,
    required this.description,
    required this.location,
    required this.startAt,
    required this.endAt,
    required this.checkInOpensAt,
    required this.checkInOnTimeUntil,
    required this.checkInClosesAt,
    required this.checkOutOpensAt,
    required this.checkOutDueAt,
    required this.checkOutClosesAt,
    required this.status,
    required this.createdBy,
    this.createdAt,
    this.updatedAt,
  });

  /// Daftar status sesi yang valid sesuai PRD.
  static const List<String> validStatuses = [
    'draft',
    'published',
    'cancelled',
    'completed',
  ];

  /// Memvalidasi urutan jadwal sesi agar masuk akal secara kronologis.
  /// Mengembalikan `null` jika valid, atau pesan error jika ada jadwal yang tidak sesuai.
  String? validateSchedule() {
    if (!endAt.isAfter(startAt)) {
      return 'Waktu selesai harus setelah waktu mulai.';
    }
    if (!checkInClosesAt.isAfter(checkInOpensAt)) {
      return 'Waktu check-in ditutup harus setelah check-in dibuka.';
    }
    if (checkInOnTimeUntil.isBefore(checkInOpensAt) ||
        checkInOnTimeUntil.isAfter(checkInClosesAt)) {
      return 'Batas tepat waktu check-in harus berada di antara check-in dibuka dan ditutup.';
    }
    if (!checkOutClosesAt.isAfter(checkOutOpensAt)) {
      return 'Waktu check-out ditutup harus setelah check-out dibuka.';
    }
    if (checkOutDueAt.isBefore(checkOutOpensAt) ||
        checkOutDueAt.isAfter(checkOutClosesAt)) {
      return 'Batas check-out harus berada di antara check-out dibuka dan ditutup.';
    }
    if (checkOutOpensAt.isBefore(checkInOpensAt)) {
      return 'Waktu check-out dibuka tidak boleh lebih awal dari check-in dibuka.';
    }
    return null;
  }

  /// Membuat [AttendanceSessionModel] dari dokumen Firestore.
  factory AttendanceSessionModel.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = doc.data() ?? {};
    final now = DateTime.now();

    DateTime parseTimestamp(String key) {
      final value = data[key];
      if (value is Timestamp) return value.toDate();
      return now;
    }

    return AttendanceSessionModel(
      id: doc.id,
      title: data['title'] as String? ?? '',
      description: data['description'] as String? ?? '',
      location: data['location'] as String? ?? '',
      startAt: parseTimestamp('startAt'),
      endAt: parseTimestamp('endAt'),
      checkInOpensAt: parseTimestamp('checkInOpensAt'),
      checkInOnTimeUntil: parseTimestamp('checkInOnTimeUntil'),
      checkInClosesAt: parseTimestamp('checkInClosesAt'),
      checkOutOpensAt: parseTimestamp('checkOutOpensAt'),
      checkOutDueAt: parseTimestamp('checkOutDueAt'),
      checkOutClosesAt: parseTimestamp('checkOutClosesAt'),
      status: data['status'] as String? ?? 'draft',
      createdBy: data['createdBy'] as String? ?? '',
      createdAt: (data['createdAt'] as Timestamp?)?.toDate(),
      updatedAt: (data['updatedAt'] as Timestamp?)?.toDate(),
    );
  }

  /// Mengonversi objek ke Map untuk disimpan ke Firestore.
  Map<String, dynamic> toMap({bool isNew = false}) {
    return {
      'title': title.trim(),
      'description': description.trim(),
      'location': location.trim(),
      'startAt': Timestamp.fromDate(startAt),
      'endAt': Timestamp.fromDate(endAt),
      'checkInOpensAt': Timestamp.fromDate(checkInOpensAt),
      'checkInOnTimeUntil': Timestamp.fromDate(checkInOnTimeUntil),
      'checkInClosesAt': Timestamp.fromDate(checkInClosesAt),
      'checkOutOpensAt': Timestamp.fromDate(checkOutOpensAt),
      'checkOutDueAt': Timestamp.fromDate(checkOutDueAt),
      'checkOutClosesAt': Timestamp.fromDate(checkOutClosesAt),
      'status': status,
      'createdBy': createdBy,
      if (isNew) 'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    };
  }
}
