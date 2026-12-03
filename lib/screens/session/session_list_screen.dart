import 'package:flutter/material.dart';
import '../../models/attendance_session_model.dart';
import '../../services/firestore_service.dart';
import '../../widgets/session_card.dart';
import 'session_detail_screen.dart';
import 'session_form_screen.dart';

/// Halaman daftar sesi presensi.
/// - Admin melihat seluruh sesi dan dapat menambah sesi baru.
/// - Participant hanya melihat sesi yang berstatus `published`.
class SessionListScreen extends StatelessWidget {
  final bool isAdmin;

  const SessionListScreen({super.key, this.isAdmin = false});

  @override
  Widget build(BuildContext context) {
    final firestoreService = FirestoreService();
    final stream = isAdmin
        ? firestoreService.streamAllSessions()
        : firestoreService.streamPublishedSessions();

    return Scaffold(
      appBar: AppBar(
        title: Text(isAdmin ? 'Kelola Sesi Presensi' : 'Daftar Sesi Presensi'),
      ),
      floatingActionButton: isAdmin
          ? FloatingActionButton.extended(
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const SessionFormScreen()),
                );
              },
              icon: const Icon(Icons.add),
              label: const Text('Tambah Sesi'),
            )
          : null,
      body: StreamBuilder<List<AttendanceSessionModel>>(
        stream: stream,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24.0),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.error_outline,
                        size: 48, color: Colors.red),
                    const SizedBox(height: 12),
                    Text(
                      'Gagal memuat daftar sesi: ${snapshot.error}',
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            );
          }

          final sessions = snapshot.data ?? [];
          if (sessions.isEmpty) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24.0),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.event_busy,
                        size: 56, color: Colors.black38),
                    const SizedBox(height: 12),
                    Text(
                      isAdmin
                          ? 'Belum ada sesi presensi.\nTekan tombol "+ Tambah Sesi" untuk membuat.'
                          : 'Belum ada sesi presensi yang dipublikasikan.',
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: Colors.black54),
                    ),
                  ],
                ),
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
                showStatusBadge: isAdmin,
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => SessionDetailScreen(
                        sessionId: session.id,
                        isAdmin: isAdmin,
                      ),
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
