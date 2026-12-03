import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../models/user_model.dart';
import '../../services/auth_service.dart';
import '../../services/firestore_service.dart';
import '../../utils/validators.dart';
import '../../widgets/custom_button.dart';
import '../../widgets/custom_text_field.dart';

/// Halaman Profil pengguna untuk melihat data akun, mengubah nama & telepon, serta logout.
class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _emailController = TextEditingController();
  final _roleController = TextEditingController();
  final _authService = AuthService();
  final _firestoreService = FirestoreService();

  bool _isLoading = true;
  bool _isSaving = false;
  String? _errorMessage;
  UserModel? _userProfile;

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _emailController.dispose();
    _roleController.dispose();
    super.dispose();
  }

  Future<void> _loadProfile() async {
    final user = _authService.currentUser;
    if (user == null) {
      setState(() {
        _isLoading = false;
        _errorMessage = 'Pengguna tidak ditemukan. Silakan login ulang.';
      });
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final profile = await _firestoreService.getUserProfile(user.uid);
      if (!mounted) return;
      if (profile == null) {
        setState(() {
          _errorMessage = 'Data profil belum tersedia di Firestore.';
        });
      } else {
        _userProfile = profile;
        _nameController.text = profile.displayName;
        _phoneController.text = profile.phone ?? '';
        _emailController.text = profile.email;
        _roleController.text = profile.role;
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = 'Gagal memuat profil: $e';
      });
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _saveProfile() async {
    if (!_formKey.currentState!.validate() || _userProfile == null) return;

    setState(() {
      _isSaving = true;
    });

    try {
      await _firestoreService.updateUserProfile(
        uid: _userProfile!.uid,
        displayName: _nameController.text,
        phone: _phoneController.text,
      );
      await _authService.currentUser?.updateDisplayName(
        _nameController.text.trim(),
      );

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Profil berhasil diperbarui.')),
      );
      await _loadProfile();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal memperbarui profil: $e')),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isSaving = false;
        });
      }
    }
  }

  Future<void> _confirmLogout() async {
    final shouldLogout = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Konfirmasi Logout'),
        content: const Text('Apakah Anda yakin ingin keluar dari akun ini?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Logout'),
          ),
        ],
      ),
    );

    if (shouldLogout == true) {
      await _authService.logout();
      if (!mounted) return;
      Navigator.of(context).popUntil((route) => route.isFirst);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Profil Saya')),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _errorMessage != null
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24.0),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(_errorMessage!, textAlign: TextAlign.center),
                        const SizedBox(height: 16),
                        ElevatedButton(
                          onPressed: _loadProfile,
                          child: const Text('Coba Lagi'),
                        ),
                      ],
                    ),
                  ),
                )
              : SingleChildScrollView(
                  padding: const EdgeInsets.all(20.0),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Card(
                          child: Padding(
                            padding: const EdgeInsets.all(16.0),
                            child: Column(
                              children: [
                                CircleAvatar(
                                  radius: 32,
                                  backgroundColor: Theme.of(context)
                                      .colorScheme
                                      .primary
                                      .withValues(alpha: 0.12),
                                  child: Icon(
                                    Icons.person,
                                    size: 36,
                                    color:
                                        Theme.of(context).colorScheme.primary,
                                  ),
                                ),
                                const SizedBox(height: 12),
                                Text(
                                  _userProfile?.displayName ?? '-',
                                  style: const TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Chip(
                                  label: Text(
                                    (_userProfile?.role ?? 'participant')
                                        .toUpperCase(),
                                    style: const TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                                if (_userProfile?.createdAt != null) ...[
                                  const SizedBox(height: 4),
                                  Text(
                                    'Bergabung: ${DateFormat('dd MMM yyyy').format(_userProfile!.createdAt!)}',
                                    style: const TextStyle(
                                      fontSize: 12,
                                      color: Colors.black54,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 20),
                        CustomTextField(
                          label: 'Email (Tidak dapat diubah)',
                          controller: _emailController,
                          readOnly: true,
                          prefixIcon: Icons.email_outlined,
                        ),
                        const SizedBox(height: 14),
                        CustomTextField(
                          label: 'Role',
                          controller: _roleController,
                          readOnly: true,
                          prefixIcon: Icons.verified_user_outlined,
                        ),
                        const SizedBox(height: 14),
                        CustomTextField(
                          label: 'Nama Lengkap',
                          controller: _nameController,
                          prefixIcon: Icons.person_outline,
                          validator: (value) => Validators.validateRequired(
                            value,
                            'Nama lengkap',
                          ),
                        ),
                        const SizedBox(height: 14),
                        CustomTextField(
                          label: 'Nomor Telepon',
                          controller: _phoneController,
                          keyboardType: TextInputType.phone,
                          prefixIcon: Icons.phone_outlined,
                          validator: Validators.validateOptionalPhone,
                        ),
                        const SizedBox(height: 24),
                        CustomButton(
                          label: 'Simpan Perubahan',
                          isLoading: _isSaving,
                          onPressed: _saveProfile,
                        ),
                        const SizedBox(height: 12),
                        CustomButton(
                          label: 'Logout',
                          color: Colors.red.shade600,
                          onPressed: _isSaving ? null : _confirmLogout,
                        ),
                      ],
                    ),
                  ),
                ),
    );
  }
}
