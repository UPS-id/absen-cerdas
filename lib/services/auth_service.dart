import 'package:firebase_auth/firebase_auth.dart';
import 'firestore_service.dart';

/// Service untuk menangani autentikasi pengguna menggunakan Firebase Authentication.
class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirestoreService _firestoreService = FirestoreService();

  /// Pengguna yang sedang login saat ini (jika ada).
  User? get currentUser => _auth.currentUser;

  /// Stream perubahan status autentikasi (login / logout).
  Stream<User?> get authStateChanges => _auth.authStateChanges();

  /// Mendaftarkan akun baru dengan email dan password, lalu menyimpan profil ke Firestore.
  /// Role default selalu ditetapkan sebagai `participant`.
  Future<User?> register({
    required String displayName,
    required String email,
    required String password,
    String? phone,
  }) async {
    try {
      final credential = await _auth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );

      final user = credential.user;
      if (user != null) {
        await user.updateDisplayName(displayName.trim());
        await _firestoreService.createUserProfile(
          uid: user.uid,
          displayName: displayName,
          email: email,
          phone: phone,
        );
      }
      return user;
    } on FirebaseAuthException catch (e) {
      throw Exception(_mapAuthError(e));
    }
  }

  /// Melakukan login dengan email dan password.
  Future<User?> login({
    required String email,
    required String password,
  }) async {
    try {
      final credential = await _auth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      return credential.user;
    } on FirebaseAuthException catch (e) {
      throw Exception(_mapAuthError(e));
    }
  }

  /// Keluar dari akun Firebase Authentication.
  Future<void> logout() async {
    await _auth.signOut();
  }

  /// Menerjemahkan kode error FirebaseAuth menjadi pesan Bahasa Indonesia yang mudah dipahami.
  String _mapAuthError(FirebaseAuthException e) {
    switch (e.code) {
      case 'invalid-email':
        return 'Format email tidak valid.';
      case 'user-disabled':
        return 'Akun ini telah dinonaktifkan.';
      case 'user-not-found':
      case 'wrong-password':
      case 'invalid-credential':
        return 'Email atau password salah.';
      case 'email-already-in-use':
        return 'Email sudah terdaftar. Silakan login.';
      case 'weak-password':
        return 'Password terlalu lemah (minimal 6 karakter).';
      case 'too-many-requests':
        return 'Terlalu banyak percobaan. Silakan coba lagi nanti.';
      case 'network-request-failed':
        return 'Koneksi internet bermasalah. Periksa jaringan Anda.';
      default:
        return 'Terjadi kesalahan autentikasi: ${e.message ?? e.code}';
    }
  }
}
