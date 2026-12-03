import 'package:flutter/material.dart';
import '../models/attendance_session_model.dart';
import '../utils/date_helper.dart';
import 'attendance_status_badge.dart';

/// Kartu ringkasan sesi presensi yang dapat dipakai ulang pada daftar sesi.
class SessionCard extends StatelessWidget {
  final AttendanceSessionModel session;
  final VoidCallback onTap;
  final bool showStatusBadge;

  const SessionCard({
    super.key,
    required this.session,
    required this.onTap,
    this.showStatusBadge = true,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      elevation: 1,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Text(
                      session.title,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  if (showStatusBadge) ...[
                    const SizedBox(width: 8),
                    AttendanceStatusBadge(status: session.status),
                  ],
                ],
              ),
              if (session.description.isNotEmpty) ...[
                const SizedBox(height: 6),
                Text(
                  session.description,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: Colors.black54, fontSize: 13),
                ),
              ],
              const SizedBox(height: 10),
              Row(
                children: [
                  const Icon(Icons.location_on_outlined,
                      size: 16, color: Colors.blue),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      session.location,
                      style: const TextStyle(fontSize: 13),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Row(
                children: [
                  const Icon(Icons.calendar_today_outlined,
                      size: 16, color: Colors.blue),
                  const SizedBox(width: 4),
                  Text(
                    '${DateHelper.formatDate(session.startAt)} • ${DateHelper.formatTimeRange(session.startAt, session.endAt)}',
                    style: const TextStyle(fontSize: 13),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
