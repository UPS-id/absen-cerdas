import 'package:flutter/material.dart';
import '../../models/attendance_record_model.dart';
import '../../models/attendance_session_model.dart';
import '../../services/firestore_service.dart';
import '../../utils/date_helper.dart';
import '../../widgets/attendance_status_badge.dart';
import '../attendance/attendance_detail_screen.dart';

/// Halaman monitoring kehadiran seluruh peserta pada satu sesi untuk Admin.
class SessionMonitorScreen extends StatefulWidget {
  final AttendanceSessionModel session;

  const SessionMonitorScreen({super.key, required this.session});

  @override
  State<SessionMonitorScreen> createState() => _SessionMonitorScreenState();
}

class _SessionMonitorScreenState extends State<SessionMonitorScreen> {
  String _selectedFilter = 'all';

  List<AttendanceRecordModel> _applyFilter(
    List<AttendanceRecordModel> records,
  ) {
    switch (_selectedFilter) {
      case 'on_time':
        return records.where((r) => r.checkInStatus == 'on_time').toList();
      case 'late':
        return records.where((r) => r.checkInStatus == 'late').toList();
      case 'not_yet':
        return records.where((r) => !r.hasCheckedOut).toList();
      default:
        return records;
    }
  }

  @override
  Widget build(BuildContext context) {
    final firestoreService = FirestoreService();

    return Scaffold(
      appBar: AppBar(title: const Text('Monitoring Peserta')),
      body: StreamBuilder<List<AttendanceRecordModel>>(
        stream: firestoreService.streamSessionAttendance(widget.session.id),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            return Center(
              child: Text('Gagal memuat data monitoring: ${snapshot.error}'),
            );
          }

          final allRecords = snapshot.data ?? [];
          final onTimeCount =
              allRecords.where((r) => r.checkInStatus == 'on_time').length;
          final lateCount =
              allRecords.where((r) => r.checkInStatus == 'late').length;
          final missingCheckoutCount =
              allRecords.where((r) => !r.hasCheckedOut).length;
          final filtered = _applyFilter(allRecords);

          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                color: Colors.white,
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.session.title,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        _SummaryBox(
                          label: 'Total',
                          count: allRecords.length,
                          color: Colors.blue,
                        ),
                        const SizedBox(width: 8),
                        _SummaryBox(
                          label: 'Tepat Waktu',
                          count: onTimeCount,
                          color: Colors.green,
                        ),
                        const SizedBox(width: 8),
                        _SummaryBox(
                          label: 'Terlambat',
                          count: lateCount,
                          color: Colors.orange,
                        ),
                        const SizedBox(width: 8),
                        _SummaryBox(
                          label: 'Belum Out',
                          count: missingCheckoutCount,
                          color: Colors.red,
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          _buildFilterChip('all', 'Semua'),
                          const SizedBox(width: 8),
                          _buildFilterChip('on_time', 'Tepat Waktu'),
                          const SizedBox(width: 8),
                          _buildFilterChip('late', 'Terlambat'),
                          const SizedBox(width: 8),
                          _buildFilterChip('not_yet', 'Belum Checkout'),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const Divider(height: 1),
              Expanded(
                child: filtered.isEmpty
                    ? const Center(
                        child: Text(
                          'Belum ada data peserta untuk kategori ini.',
                          style: TextStyle(color: Colors.black54),
                        ),
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        itemCount: filtered.length,
                        itemBuilder: (context, index) {
                          final record = filtered[index];
                          return Card(
                            margin: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 5,
                            ),
                            child: ListTile(
                              title: Text(
                                record.participantName,
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              subtitle: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const SizedBox(height: 4),
                                  Text(
                                    'In: ${record.checkInAt != null ? DateHelper.formatTime(record.checkInAt!) : '-'}'
                                    ' | Out: ${record.checkOutAt != null ? DateHelper.formatTime(record.checkOutAt!) : 'Belum'}',
                                  ),
                                  const SizedBox(height: 6),
                                  Wrap(
                                    spacing: 6,
                                    runSpacing: 4,
                                    children: [
                                      AttendanceStatusBadge(
                                        status: record.checkInStatus,
                                      ),
                                      if (!record.hasCheckedOut)
                                        const AttendanceStatusBadge(
                                          status: 'not_yet',
                                        ),
                                    ],
                                  ),
                                ],
                              ),
                              trailing: const Icon(Icons.chevron_right),
                              onTap: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => AttendanceDetailScreen(
                                      record: record,
                                      showParticipantName: true,
                                    ),
                                  ),
                                );
                              },
                            ),
                          );
                        },
                      ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildFilterChip(String value, String label) {
    return ChoiceChip(
      label: Text(label),
      selected: _selectedFilter == value,
      onSelected: (_) {
        setState(() => _selectedFilter = value);
      },
    );
  }
}

class _SummaryBox extends StatelessWidget {
  final String label;
  final int count;
  final Color color;

  const _SummaryBox({
    required this.label,
    required this.count,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: color.withValues(alpha: 0.25)),
        ),
        child: Column(
          children: [
            Text(
              '$count',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 11, color: Colors.black87),
            ),
          ],
        ),
      ),
    );
  }
}
