import 'package:flutter/material.dart';
import '../../models/attendance_record_model.dart';
import '../../models/attendance_session_model.dart';
import '../../services/auth_service.dart';
import '../../services/firestore_service.dart';
import '../../utils/date_helper.dart';
import '../../widgets/attendance_status_badge.dart';
import '../../widgets/custom_button.dart';
import '../attendance/attendance_detail_screen.dart';
import '../attendance/attendance_screen.dart';
import 'session_form_screen.dart';
import 'session_monitor_screen.dart';

/// Halaman detail sesi presensi yang mengambil data real-time dari Firestore.
class SessionDetailScreen extends StatelessWidget {
  final String sessionId;
  final bool isAdmin;

  const SessionDetailScreen({
    super.key,
    required this.sessionId,
    this.isAdmin = false,
  });

  Future<void> _confirmStatusChange(
    BuildContext context,
    FirestoreService service,
    String newStatus,
    String labelAction,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('$labelAction Sesi'),
        content: Text(
          'Apakah Anda yakin ingin mengubah status sesi menjadi "$newStatus"?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Ya, Ubah'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await service.updateSessionStatus(sessionId, newStatus);
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Status sesi diubah menjadi $newStatus.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final firestoreService = FirestoreService();

    return Scaffold(
      appBar: AppBar(title: const Text('Detail Sesi')),
      body: StreamBuilder<AttendanceSessionModel?>(
        stream: firestoreService.streamSessionById(sessionId),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            return Center(
              child: Text('Gagal memuat detail sesi: ${snapshot.error}'),
            );
          }

          final session = snapshot.data;
          if (session == null) {
            return const Center(child: Text('Data sesi tidak ditemukan.'));
          }

          return SingleChildScrollView(
            padding: const EdgeInsets.all(20.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Text(
                        session.title,
                        style: const TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    AttendanceStatusBadge(status: session.status),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  session.description,
                  style: const TextStyle(fontSize: 15, color: Colors.black87),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    const Icon(Icons.location_on_outlined,
                        size: 18, color: Colors.blue),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        session.location,
                        style: const TextStyle(fontSize: 14),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                _ScheduleCard(
                  title: 'Jadwal Kegiatan',
                  rows: [
                    _ScheduleRow(
                        'Mulai', DateHelper.formatDateTime(session.startAt)),
                    _ScheduleRow(
                        'Selesai', DateHelper.formatDateTime(session.endAt)),
                  ],
                ),
                const SizedBox(height: 12),
                _ScheduleCard(
                  title: 'Jadwal Check-in',
                  rows: [
                    _ScheduleRow(
                      'Dibuka',
                      DateHelper.formatDateTime(session.checkInOpensAt),
                    ),
                    _ScheduleRow(
                      'Batas Tepat Waktu',
                      DateHelper.formatDateTime(session.checkInOnTimeUntil),
                    ),
                    _ScheduleRow(
                      'Ditutup',
                      DateHelper.formatDateTime(session.checkInClosesAt),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                _ScheduleCard(
                  title: 'Jadwal Check-out',
                  rows: [
                    _ScheduleRow(
                      'Dibuka',
                      DateHelper.formatDateTime(session.checkOutOpensAt),
                    ),
                    _ScheduleRow(
                      'Target Check-out',
                      DateHelper.formatDateTime(session.checkOutDueAt),
                    ),
                    _ScheduleRow(
                      'Ditutup',
                      DateHelper.formatDateTime(session.checkOutClosesAt),
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                if (isAdmin) ...[
                  CustomButton(
                    label: 'Monitoring Peserta',
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) =>
                              SessionMonitorScreen(session: session),
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: 10),
                  CustomButton(
                    label: 'Edit Sesi',
                    color: Colors.blueGrey.shade700,
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => SessionFormScreen(session: session),
                        ),
                      );
                    },
                  ),
                  if (session.status == 'draft') ...[
                    const SizedBox(height: 10),
                    CustomButton(
                      label: 'Publikasikan Sesi',
                      color: Colors.green.shade600,
                      onPressed: () => _confirmStatusChange(
                        context,
                        firestoreService,
                        'published',
                        'Publikasikan',
                      ),
                    ),
                  ],
                  if (session.status == 'published') ...[
                    const SizedBox(height: 10),
                    CustomButton(
                      label: 'Tandai Selesai (Completed)',
                      color: Colors.green.shade600,
                      onPressed: () => _confirmStatusChange(
                        context,
                        firestoreService,
                        'completed',
                        'Selesaikan',
                      ),
                    ),
                    const SizedBox(height: 10),
                    CustomButton(
                      label: 'Batalkan Sesi (Cancelled)',
                      color: Colors.red.shade600,
                      onPressed: () => _confirmStatusChange(
                        context,
                        firestoreService,
                        'cancelled',
                        'Batalkan',
                      ),
                    ),
                  ],
                ] else ...[
                  _ParticipantAttendanceSection(
                    session: session,
                    firestoreService: firestoreService,
                  ),
                ],
              ],
            ),
          );
        },
      ),
    );
  }
}

/// Bagian status & tombol check-in / check-out khusus untuk Participant.
class _ParticipantAttendanceSection extends StatelessWidget {
  final AttendanceSessionModel session;
  final FirestoreService firestoreService;

  const _ParticipantAttendanceSection({
    required this.session,
    required this.firestoreService,
  });

  @override
  Widget build(BuildContext context) {
    final uid = AuthService().currentUser?.uid;
    if (uid == null) {
      return const Text('Silakan login kembali untuk melakukan presensi.');
    }

    return StreamBuilder<AttendanceRecordModel?>(
      stream: firestoreService.streamAttendanceRecord(session.id, uid),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        final record = snapshot.data;
        final now = DateTime.now();

        // Tentukan kondisi check-in / check-out berdasarkan jadwal & data presensi.
        String infoText;
        Color infoColor = Colors.blue.shade50;
        Color infoTextColor = Colors.blue.shade800;
        String buttonLabel;
        VoidCallback? buttonAction;

        if (session.status != 'published') {
          infoText = 'Sesi ini berstatus ${session.status} dan tidak aktif.';
          infoColor = Colors.grey.shade200;
          infoTextColor = Colors.black87;
          buttonLabel = 'Presensi Tidak Tersedia';
        } else if (record == null || !record.hasCheckedIn) {
          // Belum check-in.
          if (now.isBefore(session.checkInOpensAt)) {
            infoText =
                'Check-in akan dibuka pada ${DateHelper.formatDateTime(session.checkInOpensAt)}.';
            infoColor = Colors.grey.shade200;
            infoTextColor = Colors.black87;
            buttonLabel = 'Check-in Belum Dibuka';
          } else if (now.isAfter(session.checkInClosesAt)) {
            infoText = 'Batas waktu check-in telah berakhir.';
            infoColor = Colors.red.shade50;
            infoTextColor = Colors.red.shade800;
            buttonLabel = 'Check-in Ditutup';
          } else {
            final isLateNow = now.isAfter(session.checkInOnTimeUntil);
            infoText = isLateNow
                ? 'Saat ini melewati batas tepat waktu. Check-in akan tercatat Terlambat.'
                : 'Check-in sedang dibuka (status: Tepat Waktu).';
            infoColor =
                isLateNow ? Colors.orange.shade50 : Colors.green.shade50;
            infoTextColor =
                isLateNow ? Colors.orange.shade800 : Colors.green.shade800;
            buttonLabel = 'Check-in Sekarang';
            buttonAction = () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => AttendanceScreen(
                    session: session,
                    isCheckOut: false,
                  ),
                ),
              );
            };
          }
        } else if (!record.hasCheckedOut) {
          // Sudah check-in, belum check-out.
          if (now.isBefore(session.checkOutOpensAt)) {
            infoText =
                'Anda sudah check-in (${record.checkInStatus == 'on_time' ? 'Tepat Waktu' : 'Terlambat'}). '
                'Check-out dibuka pada ${DateHelper.formatDateTime(session.checkOutOpensAt)}.';
            buttonLabel = 'Check-out Belum Dibuka';
          } else if (now.isAfter(session.checkOutClosesAt)) {
            infoText =
                'Batas akhir check-out telah terlewati. Status Anda tercatat Belum Checkout.';
            infoColor = Colors.red.shade50;
            infoTextColor = Colors.red.shade800;
            buttonLabel = 'Check-out Ditutup';
          } else {
            final isLateCheckout = now.isAfter(session.checkOutDueAt);
            infoText = isLateCheckout
                ? 'Peringatan: Anda melewati target waktu check-out. Segera lakukan check-out sebelum ditutup.'
                : 'Anda sudah check-in. Silakan lakukan check-out.';
            infoColor =
                isLateCheckout ? Colors.orange.shade50 : Colors.blue.shade50;
            infoTextColor =
                isLateCheckout ? Colors.orange.shade800 : Colors.blue.shade800;
            buttonLabel = 'Check-out Sekarang';
            buttonAction = () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => AttendanceScreen(
                    session: session,
                    isCheckOut: true,
                  ),
                ),
              );
            };
          }
        } else {
          // Sudah check-in dan check-out.
          infoText =
              'Anda telah menyelesaikan check-in dan check-out untuk sesi ini.';
          infoColor = Colors.green.shade50;
          infoTextColor = Colors.green.shade800;
          buttonLabel = 'Presensi Selesai';
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: infoColor,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                infoText,
                style: TextStyle(
                  color: infoTextColor,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
            const SizedBox(height: 14),
            CustomButton(
              label: buttonLabel,
              onPressed: buttonAction,
            ),
            if (record != null) ...[
              const SizedBox(height: 10),
              OutlinedButton(
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => AttendanceDetailScreen(record: record),
                    ),
                  );
                },
                child: const Text('Lihat Detail & Foto Presensi'),
              ),
            ],
          ],
        );
      },
    );
  }
}

class _ScheduleCard extends StatelessWidget {
  final String title;
  final List<_ScheduleRow> rows;

  const _ScheduleCard({required this.title, required this.rows});

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: Colors.grey.shade300),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
            ),
            const Divider(),
            ...rows.map(
              (row) => Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      row.label,
                      style: const TextStyle(color: Colors.black54),
                    ),
                    Text(
                      row.value,
                      style: const TextStyle(fontWeight: FontWeight.w500),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ScheduleRow {
  final String label;
  final String value;

  const _ScheduleRow(this.label, this.value);
}
