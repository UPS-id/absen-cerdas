import 'dart:typed_data';
import 'package:flutter/material.dart';
import '../../models/attendance_record_model.dart';
import '../../services/storage_service.dart';
import '../../utils/date_helper.dart';
import '../../widgets/attendance_status_badge.dart';

/// Halaman detail catatan presensi peserta beserta tampilan foto check-in dan check-out.
class AttendanceDetailScreen extends StatelessWidget {
  final AttendanceRecordModel record;
  final bool showParticipantName;

  const AttendanceDetailScreen({
    super.key,
    required this.record,
    this.showParticipantName = false,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Detail Presensi')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Card(
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
                side: BorderSide(color: Colors.grey.shade300),
              ),
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      record.sessionTitle,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    if (showParticipantName) ...[
                      const SizedBox(height: 6),
                      Text(
                        'Peserta: ${record.participantName}',
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                    const Divider(height: 24),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('Status Check-in'),
                        AttendanceStatusBadge(status: record.checkInStatus),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Waktu Check-in: ${record.checkInAt != null ? DateHelper.formatDateTime(record.checkInAt!) : '-'}',
                      style: const TextStyle(color: Colors.black54),
                    ),
                    const Divider(height: 24),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('Status Check-out'),
                        AttendanceStatusBadge(status: record.checkOutStatus),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Waktu Check-out: ${record.checkOutAt != null ? DateHelper.formatDateTime(record.checkOutAt!) : 'Belum Check-out'}',
                      style: const TextStyle(color: Colors.black54),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),
            const Text(
              'Foto Check-in',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            _PhotoPreviewBox(photoPath: record.checkInPhotoPath),
            const SizedBox(height: 20),
            const Text(
              'Foto Check-out',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            _PhotoPreviewBox(photoPath: record.checkOutPhotoPath),
          ],
        ),
      ),
    );
  }
}

class _PhotoPreviewBox extends StatelessWidget {
  final String? photoPath;

  const _PhotoPreviewBox({required this.photoPath});

  @override
  Widget build(BuildContext context) {
    if (photoPath == null || photoPath!.isEmpty) {
      return Container(
        height: 180,
        decoration: BoxDecoration(
          color: Colors.grey.shade100,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.grey.shade300),
        ),
        child: const Center(
          child: Text(
            'Tidak ada foto',
            style: TextStyle(color: Colors.black54),
          ),
        ),
      );
    }

    return FutureBuilder<Uint8List?>(
      future: StorageService().getPhotoBytes(photoPath!),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return Container(
            height: 220,
            decoration: BoxDecoration(
              color: Colors.grey.shade100,
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Center(child: CircularProgressIndicator()),
          );
        }

        if (snapshot.hasError) {
          return Container(
            height: 180,
            decoration: BoxDecoration(
              color: Colors.red.shade50,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.red.shade200),
            ),
            child: Center(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Text(
                  'Gagal memuat foto: ${snapshot.error}',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.red.shade700),
                ),
              ),
            ),
          );
        }

        final bytes = snapshot.data;
        if (bytes == null) {
          return Container(
            height: 180,
            decoration: BoxDecoration(
              color: Colors.grey.shade100,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.grey.shade300),
            ),
            child: const Center(
              child: Text(
                'Foto tidak ditemukan di database',
                style: TextStyle(color: Colors.black54),
              ),
            ),
          );
        }

        return ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: Image.memory(
            bytes,
            height: 260,
            width: double.infinity,
            fit: BoxFit.cover,
          ),
        );
      },
    );
  }
}
