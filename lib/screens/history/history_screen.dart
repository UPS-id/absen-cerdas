import 'package:flutter/material.dart';
import '../../models/attendance_record_model.dart';
import '../../models/attendance_session_model.dart';
import '../../services/auth_service.dart';
import '../../services/firestore_service.dart';
import '../../utils/date_helper.dart';
import '../../widgets/attendance_status_badge.dart';
import '../../widgets/session_card.dart';
import '../attendance/attendance_detail_screen.dart';
import '../session/session_monitor_screen.dart';

/// Halaman Riwayat & Monitoring Presensi.
/// - Participant: melihat riwayat presensi pribadinya.
/// - Admin: memilih sesi untuk memonitor seluruh peserta pada sesi tersebut.
class HistoryScreen extends StatelessWidget {
  final bool isAdmin;

  const HistoryScreen({super.key, this.isAdmin = false});

  @override
  Widget build(BuildContext context) {
    if (isAdmin) {
      return const _AdminSessionPickerForMonitoring();
    }
    return const _ParticipantHistoryView();
  }
}

class _ParticipantHistoryView extends StatelessWidget {
  const _ParticipantHistoryView();

  @override
  Widget build(BuildContext context) {
    final uid = AuthService().currentUser?.uid;
    if (uid == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Riwayat Presensi')),
        body: const Center(child: Text('Silakan login terlebih dahulu.')),
      );
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Riwayat Presensi')),
      body: StreamBuilder<List<AttendanceRecordModel>>(
        stream: FirestoreService().streamParticipantHistory(uid),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24.0),
                child: Text(
                  'Gagal memuat riwayat presensi: ${snapshot.error}',
                  textAlign: TextAlign.center,
                ),
              ),
            );
          }

          final records = snapshot.data ?? [];
          if (records.isEmpty) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(24.0),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.history, size: 56, color: Colors.black38),
                    SizedBox(height: 12),
                    Text(
                      'Belum ada riwayat presensi.',
                      style: TextStyle(color: Colors.black54),
                    ),
                  ],
                ),
              ),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.symmetric(vertical: 10),
            itemCount: records.length,
            itemBuilder: (context, index) {
              final record = records[index];
              return Card(
                margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                child: ListTile(
                  title: Text(
                    record.sessionTitle,
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  subtitle: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SizedBox(height: 4),
                      Text(
                        'Check-in: ${record.checkInAt != null ? DateHelper.formatDateTime(record.checkInAt!) : '-'}',
                      ),
                      Text(
                        'Check-out: ${record.checkOutAt != null ? DateHelper.formatDateTime(record.checkOutAt!) : 'Belum Check-out'}',
                      ),
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 6,
                        runSpacing: 4,
                        children: [
                          AttendanceStatusBadge(status: record.checkInStatus),
                          if (!record.hasCheckedOut)
                            const AttendanceStatusBadge(status: 'not_yet')
                          else if (record.checkOutStatus == 'late')
                            const AttendanceStatusBadge(status: 'late'),
                        ],
                      ),
                    ],
                  ),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => AttendanceDetailScreen(record: record),
                      ),
                    );
                  },
                ),
              );
            },
          );
        },
      ),
    );
  }
}

class _AdminSessionPickerForMonitoring extends StatelessWidget {
  const _AdminSessionPickerForMonitoring();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Monitoring Presensi')),
      body: StreamBuilder<List<AttendanceSessionModel>>(
        stream: FirestoreService().streamAllSessions(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            return Center(
              child: Text('Gagal memuat daftar sesi: ${snapshot.error}'),
            );
          }

          final sessions = snapshot.data ?? [];
          if (sessions.isEmpty) {
            return const Center(
              child: Text(
                'Belum ada sesi yang dibuat.',
                style: TextStyle(color: Colors.black54),
              ),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.symmetric(vertical: 10),
            itemCount: sessions.length,
            itemBuilder: (context, index) {
              final session = sessions[index];
              return SessionCard(
                session: session,
                showStatusBadge: true,
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => SessionMonitorScreen(session: session),
                    ),
                  );
                },
              );
            },
          );
        },
      ),
    );
  }
}
