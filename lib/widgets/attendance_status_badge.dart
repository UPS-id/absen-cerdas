import 'package:flutter/material.dart';

/// Badge warna untuk menampilkan status sesi atau status presensi secara visual.
class AttendanceStatusBadge extends StatelessWidget {
  final String status;

  const AttendanceStatusBadge({super.key, required this.status});

  @override
  Widget build(BuildContext context) {
    final config = _getStatusConfig(status);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: config.backgroundColor,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: config.textColor.withValues(alpha: 0.3)),
      ),
      child: Text(
        config.label,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: config.textColor,
        ),
      ),
    );
  }

  _BadgeConfig _getStatusConfig(String value) {
    switch (value) {
      case 'published':
        return _BadgeConfig(
          label: 'Published',
          backgroundColor: Colors.blue.shade50,
          textColor: Colors.blue.shade700,
        );
      case 'draft':
        return _BadgeConfig(
          label: 'Draft',
          backgroundColor: Colors.grey.shade200,
          textColor: Colors.grey.shade800,
        );
      case 'cancelled':
        return _BadgeConfig(
          label: 'Cancelled',
          backgroundColor: Colors.red.shade50,
          textColor: Colors.red.shade700,
        );
      case 'completed':
        return _BadgeConfig(
          label: 'Completed',
          backgroundColor: Colors.green.shade50,
          textColor: Colors.green.shade700,
        );
      case 'on_time':
        return _BadgeConfig(
          label: 'Tepat Waktu',
          backgroundColor: Colors.green.shade50,
          textColor: Colors.green.shade700,
        );
      case 'late':
        return _BadgeConfig(
          label: 'Terlambat',
          backgroundColor: Colors.orange.shade50,
          textColor: Colors.orange.shade800,
        );
      case 'not_yet':
        return _BadgeConfig(
          label: 'Belum Checkout',
          backgroundColor: Colors.amber.shade50,
          textColor: Colors.amber.shade900,
        );
      default:
        return _BadgeConfig(
          label: value,
          backgroundColor: Colors.grey.shade200,
          textColor: Colors.grey.shade800,
        );
    }
  }
}

class _BadgeConfig {
  final String label;
  final Color backgroundColor;
  final Color textColor;

  const _BadgeConfig({
    required this.label,
    required this.backgroundColor,
    required this.textColor,
  });
}
