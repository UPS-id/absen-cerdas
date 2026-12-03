import 'dart:io' if (dart.library.io) 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../../models/attendance_session_model.dart';
import '../../services/auth_service.dart';
import '../../services/firestore_service.dart';
import '../../services/permission_service.dart';
import '../../services/storage_service.dart';
import '../../widgets/custom_button.dart';

/// Halaman untuk mengambil foto presensi melalui kamera, melihat preview,
/// mengompres, mengunggah ke Firebase Database, dan mencatat presensi di Firestore.
class AttendanceScreen extends StatefulWidget {
  final AttendanceSessionModel session;
  final bool isCheckOut;

  const AttendanceScreen({
    super.key,
    required this.session,
    this.isCheckOut = false,
  });

  @override
  State<AttendanceScreen> createState() => _AttendanceScreenState();
}

class _AttendanceScreenState extends State<AttendanceScreen> {
  final _picker = ImagePicker();
  final _permissionService = PermissionService();
  final _storageService = StorageService();
  final _firestoreService = FirestoreService();
  final _authService = AuthService();

  XFile? _selectedImage;
  bool _isSubmitting = false;
  String? _errorMessage;

  Future<void> _capturePhoto() async {
    setState(() {
      _errorMessage = null;
    });

    final granted = await _permissionService.requestCameraPermission();
    if (!granted) {
      final permanentlyDenied =
          await _permissionService.isCameraPermanentlyDenied();
      if (!mounted) return;
      if (permanentlyDenied) {
        await showDialog<void>(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('Izin Kamera Diperlukan'),
            content: const Text(
              'Izin kamera ditolak permanen. Buka Pengaturan aplikasi untuk mengaktifkan kamera.',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Batal'),
              ),
              TextButton(
                onPressed: () {
                  Navigator.pop(context);
                  _permissionService.openSettings();
                },
                child: const Text('Buka Pengaturan'),
              ),
            ],
          ),
        );
      } else {
        setState(() {
          _errorMessage = 'Izin kamera diperlukan untuk mengambil foto presensi.';
        });
      }
      return;
    }

    try {
      final picked = await _picker.pickImage(
        source: ImageSource.camera,
        preferredCameraDevice: CameraDevice.front,
        imageQuality: 85,
      );

      if (picked != null && mounted) {
        setState(() {
          _selectedImage = picked;
        });
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = 'Gagal membuka kamera: $e';
      });
    }
  }

  Future<void> _submitAttendance() async {
    if (_selectedImage == null) return;

    final user = _authService.currentUser;
    if (user == null) {
      setState(() {
        _errorMessage = 'Sesi login berakhir. Silakan login kembali.';
      });
      return;
    }

    setState(() {
      _isSubmitting = true;
      _errorMessage = null;
    });

    try {
      // 1. Unggah foto terkompresi dalam format base64 ke Firebase Realtime Database.
      final photoPath = await _storageService.uploadAttendancePhoto(
        photoFile: _selectedImage!,
        sessionId: widget.session.id,
        participantUid: user.uid,
        isCheckOut: widget.isCheckOut,
      );

      // 2. Simpan catatan check-in atau check-out di Cloud Firestore.
      String resultStatus;
      if (widget.isCheckOut) {
        resultStatus = await _firestoreService.submitCheckOut(
          session: widget.session,
          participantUid: user.uid,
          photoPath: photoPath,
        );
      } else {
        final profile = await _firestoreService.getUserProfile(user.uid);
        final participantName = profile?.displayName ??
            user.displayName ??
            user.email ??
            'Peserta';

        resultStatus = await _firestoreService.submitCheckIn(
          session: widget.session,
          participantUid: user.uid,
          participantName: participantName,
          photoPath: photoPath,
        );
      }

      if (!mounted) return;
      final statusLabel =
          resultStatus == 'on_time' ? 'Tepat Waktu' : 'Terlambat';
      final actionLabel = widget.isCheckOut ? 'Check-out' : 'Check-in';

      await showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (context) => AlertDialog(
          title: Text('$actionLabel Berhasil'),
          content: Text(
            '$actionLabel pada sesi "${widget.session.title}" berhasil dicatat dengan status: $statusLabel.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('OK'),
            ),
          ],
        ),
      );

      if (!mounted) return;
      Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = e.toString().replaceFirst('Exception: ', '');
      });
    } finally {
      if (mounted) {
        setState(() {
          _isSubmitting = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final titleText = widget.isCheckOut ? 'Check-out Presensi' : 'Check-in Presensi';

    return Scaffold(
      appBar: AppBar(title: Text(titleText)),
      body: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              widget.session.title,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 4),
            Text(
              widget.isCheckOut
                  ? 'Ambil foto bukti kehadiran saat check-out.'
                  : 'Ambil foto bukti kehadiran saat check-in.',
              style: const TextStyle(color: Colors.black54),
            ),
            const SizedBox(height: 16),
            if (_errorMessage != null) ...[
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.red.shade50,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.red.shade200),
                ),
                child: Text(
                  _errorMessage!,
                  style: TextStyle(color: Colors.red.shade800),
                ),
              ),
              const SizedBox(height: 12),
            ],
            Expanded(
              child: Container(
                decoration: BoxDecoration(
                  color: Colors.grey.shade200,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.grey.shade300),
                ),
                clipBehavior: Clip.antiAlias,
                child: _selectedImage != null
                    ? (kIsWeb
                        ? Image.network(
                            _selectedImage!.path,
                            fit: BoxFit.cover,
                            width: double.infinity,
                          )
                        : Image.file(
                            File(_selectedImage!.path),
                            fit: BoxFit.cover,
                            width: double.infinity,
                          ))
                    : const Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.camera_alt_outlined,
                              size: 64,
                              color: Colors.black38,
                            ),
                            SizedBox(height: 8),
                            Text(
                              'Belum ada foto yang diambil',
                              style: TextStyle(color: Colors.black54),
                            ),
                          ],
                        ),
                      ),
              ),
            ),
            const SizedBox(height: 20),
            if (_selectedImage == null)
              CustomButton(
                label: 'Buka Kamera',
                onPressed: _isSubmitting ? null : _capturePhoto,
              )
            else ...[
              CustomButton(
                label: widget.isCheckOut
                    ? 'Konfirmasi & Kirim Check-out'
                    : 'Konfirmasi & Kirim Check-in',
                isLoading: _isSubmitting,
                onPressed: _submitAttendance,
              ),
              const SizedBox(height: 10),
              OutlinedButton(
                onPressed: _isSubmitting ? null : _capturePhoto,
                child: const Text('Ambil Ulang Foto'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
