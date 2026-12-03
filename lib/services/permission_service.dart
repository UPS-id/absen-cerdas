import 'package:flutter/foundation.dart';
import 'package:permission_handler/permission_handler.dart';

/// Service untuk mengelola izin perangkat (seperti izin kamera) menggunakan `permission_handler`.
class PermissionService {
  /// Meminta izin kamera ke pengguna.
  /// Mengembalikan `true` jika izin diberikan.
  Future<bool> requestCameraPermission() async {
    // Pada Web, izin kamera dikelola oleh browser saat kamera dibuka.
    if (kIsWeb) return true;

    var status = await Permission.camera.status;
    if (status.isGranted) {
      return true;
    }

    status = await Permission.camera.request();
    return status.isGranted;
  }

  /// Mengecek apakah izin kamera ditolak permanen oleh pengguna.
  Future<bool> isCameraPermanentlyDenied() async {
    if (kIsWeb) return false;
    final status = await Permission.camera.status;
    return status.isPermanentlyDenied;
  }

  /// Membuka halaman pengaturan aplikasi agar pengguna dapat mengaktifkan izin secara manual.
  Future<bool> openSettings() {
    return openAppSettings();
  }
}
