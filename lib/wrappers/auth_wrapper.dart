import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import '../models/user_model.dart';
import '../screens/home/admin_home_screen.dart';
import '../screens/home/home_screen.dart';
import '../screens/home/participant_home_screen.dart';
import '../services/auth_service.dart';
import '../services/firestore_service.dart';

/// Wrapper untuk memantau status login Firebase Auth dan membaca role dari Firestore.
///
/// - Jika belum login: menampilkan [HomeScreen].
/// - Jika sudah login: membaca dokumen `users/{uid}` dan mengarahkan ke
///   [AdminHomeScreen] atau [ParticipantHomeScreen] sesuai role.
class AuthWrapper extends StatelessWidget {
  const AuthWrapper({super.key});

  @override
  Widget build(BuildContext context) {
    final authService = AuthService();
    final firestoreService = FirestoreService();

    return StreamBuilder<User?>(
      stream: authService.authStateChanges,
      builder: (context, authSnapshot) {
        if (authSnapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        final firebaseUser = authSnapshot.data;
        if (firebaseUser == null) {
          return const HomeScreen();
        }

        // Ambil profil pengguna dari Firestore untuk menentukan role.
        return StreamBuilder<UserModel?>(
          stream: firestoreService.streamUserProfile(firebaseUser.uid),
          builder: (context, profileSnapshot) {
            if (profileSnapshot.connectionState == ConnectionState.waiting) {
              return const Scaffold(
                body: Center(child: CircularProgressIndicator()),
              );
            }

            if (profileSnapshot.hasError) {
              return _ProfileErrorView(
                message: 'Gagal memuat profil pengguna: ${profileSnapshot.error}',
                onLogout: () => authService.logout(),
              );
            }

            final userProfile = profileSnapshot.data;
            if (userProfile == null) {
              // Terjadi jika dokumen Firestore belum selesai dibuat atau terhapus.
              return _ProfileErrorView(
                message:
                    'Profil pengguna belum ditemukan di Firestore. Silakan tunggu sebentar atau login ulang.',
                onLogout: () => authService.logout(),
              );
            }

            if (userProfile.isAdmin) {
              return const AdminHomeScreen();
            }
            return const ParticipantHomeScreen();
          },
        );
      },
    );
  }
}

class _ProfileErrorView extends StatelessWidget {
  final String message;
  final VoidCallback onLogout;

  const _ProfileErrorView({
    required this.message,
    required this.onLogout,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.info_outline, size: 48, color: Colors.blue),
              const SizedBox(height: 12),
              Text(message, textAlign: TextAlign.center),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: onLogout,
                child: const Text('Keluar / Login Ulang'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
