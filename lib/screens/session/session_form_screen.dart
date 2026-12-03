import 'package:flutter/material.dart';
import '../../models/attendance_session_model.dart';
import '../../services/auth_service.dart';
import '../../services/firestore_service.dart';
import '../../utils/date_helper.dart';
import '../../utils/validators.dart';
import '../../widgets/custom_button.dart';
import '../../widgets/custom_text_field.dart';

/// Form untuk Admin menambah sesi baru atau mengubah sesi yang sudah ada.
class SessionFormScreen extends StatefulWidget {
  final AttendanceSessionModel? session;

  const SessionFormScreen({super.key, this.session});

  @override
  State<SessionFormScreen> createState() => _SessionFormScreenState();
}

class _SessionFormScreenState extends State<SessionFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _locationController = TextEditingController();

  final _firestoreService = FirestoreService();
  final _authService = AuthService();

  late DateTime _startAt;
  late DateTime _endAt;
  late DateTime _checkInOpensAt;
  late DateTime _checkInOnTimeUntil;
  late DateTime _checkInClosesAt;
  late DateTime _checkOutOpensAt;
  late DateTime _checkOutDueAt;
  late DateTime _checkOutClosesAt;
  late String _status;

  bool _isSaving = false;
  String? _errorMessage;

  bool get _isEditMode => widget.session != null;

  @override
  void initState() {
    super.initState();
    final existing = widget.session;
    if (existing != null) {
      _titleController.text = existing.title;
      _descriptionController.text = existing.description;
      _locationController.text = existing.location;
      _startAt = existing.startAt;
      _endAt = existing.endAt;
      _checkInOpensAt = existing.checkInOpensAt;
      _checkInOnTimeUntil = existing.checkInOnTimeUntil;
      _checkInClosesAt = existing.checkInClosesAt;
      _checkOutOpensAt = existing.checkOutOpensAt;
      _checkOutDueAt = existing.checkOutDueAt;
      _checkOutClosesAt = existing.checkOutClosesAt;
      _status = existing.status;
    } else {
      // Nilai awal yang masuk akal untuk memudahkan pembuatan sesi baru.
      final now = DateTime.now();
      final baseStart = DateTime(now.year, now.month, now.day, now.hour + 1);
      _startAt = baseStart;
      _endAt = baseStart.add(const Duration(hours: 2));
      _checkInOpensAt = baseStart.subtract(const Duration(minutes: 30));
      _checkInOnTimeUntil = baseStart;
      _checkInClosesAt = baseStart.add(const Duration(minutes: 30));
      _checkOutOpensAt = _endAt.subtract(const Duration(minutes: 30));
      _checkOutDueAt = _endAt;
      _checkOutClosesAt = _endAt.add(const Duration(minutes: 30));
      _status = 'draft';
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    _locationController.dispose();
    super.dispose();
  }

  /// Menampilkan pemilih tanggal dan jam secara berurutan.
  Future<void> _pickDateTime({
    required DateTime currentValue,
    required ValueChanged<DateTime> onSelected,
  }) async {
    final pickedDate = await showDatePicker(
      context: context,
      initialDate: currentValue,
      firstDate: DateTime(2024),
      lastDate: DateTime(2035),
    );
    if (pickedDate == null || !mounted) return;

    final pickedTime = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(currentValue),
    );
    if (pickedTime == null || !mounted) return;

    onSelected(
      DateTime(
        pickedDate.year,
        pickedDate.month,
        pickedDate.day,
        pickedTime.hour,
        pickedTime.minute,
      ),
    );
  }

  Future<void> _saveSession() async {
    if (!_formKey.currentState!.validate()) return;

    final sessionData = AttendanceSessionModel(
      id: widget.session?.id ?? '',
      title: _titleController.text,
      description: _descriptionController.text,
      location: _locationController.text,
      startAt: _startAt,
      endAt: _endAt,
      checkInOpensAt: _checkInOpensAt,
      checkInOnTimeUntil: _checkInOnTimeUntil,
      checkInClosesAt: _checkInClosesAt,
      checkOutOpensAt: _checkOutOpensAt,
      checkOutDueAt: _checkOutDueAt,
      checkOutClosesAt: _checkOutClosesAt,
      status: _status,
      createdBy:
          widget.session?.createdBy ?? (_authService.currentUser?.uid ?? ''),
      createdAt: widget.session?.createdAt,
    );

    final scheduleError = sessionData.validateSchedule();
    if (scheduleError != null) {
      setState(() {
        _errorMessage = scheduleError;
      });
      return;
    }

    setState(() {
      _isSaving = true;
      _errorMessage = null;
    });

    try {
      if (_isEditMode) {
        await _firestoreService.updateSession(sessionData);
      } else {
        await _firestoreService.createSession(sessionData);
      }

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            _isEditMode
                ? 'Sesi berhasil diperbarui.'
                : 'Sesi baru berhasil dibuat.',
          ),
        ),
      );
      Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = 'Gagal menyimpan sesi: $e';
      });
    } finally {
      if (mounted) {
        setState(() {
          _isSaving = false;
        });
      }
    }
  }

  Widget _buildDateTimeTile({
    required String label,
    required DateTime value,
    required ValueChanged<DateTime> onChanged,
  }) {
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10),
        side: BorderSide(color: Colors.grey.shade300),
      ),
      child: ListTile(
        title: Text(label, style: const TextStyle(fontSize: 13, color: Colors.black54)),
        subtitle: Text(
          DateHelper.formatDateTime(value),
          style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
        ),
        trailing: const Icon(Icons.edit_calendar_outlined, color: Colors.blue),
        onTap: () => _pickDateTime(
          currentValue: value,
          onSelected: (newDate) => setState(() => onChanged(newDate)),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_isEditMode ? 'Edit Sesi Presensi' : 'Tambah Sesi Presensi'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20.0),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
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
                const SizedBox(height: 16),
              ],
              const Text(
                'Informasi Kegiatan',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 12),
              CustomTextField(
                label: 'Nama Sesi',
                controller: _titleController,
                prefixIcon: Icons.event_note_outlined,
                validator: (v) => Validators.validateRequired(v, 'Nama sesi'),
              ),
              const SizedBox(height: 12),
              CustomTextField(
                label: 'Deskripsi Kegiatan',
                controller: _descriptionController,
                prefixIcon: Icons.description_outlined,
                validator: (v) => Validators.validateRequired(v, 'Deskripsi'),
              ),
              const SizedBox(height: 12),
              CustomTextField(
                label: 'Lokasi Pelaksanaan',
                controller: _locationController,
                prefixIcon: Icons.location_on_outlined,
                validator: (v) => Validators.validateRequired(v, 'Lokasi'),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: _status,
                decoration: InputDecoration(
                  labelText: 'Status Sesi',
                  prefixIcon: const Icon(Icons.flag_outlined),
                  filled: true,
                  fillColor: Colors.white,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                items: AttendanceSessionModel.validStatuses.map((status) {
                  return DropdownMenuItem(
                    value: status,
                    child: Text(status.toUpperCase()),
                  );
                }).toList(),
                onChanged: (value) {
                  if (value != null) {
                    setState(() => _status = value);
                  }
                },
              ),
              const SizedBox(height: 20),
              const Text(
                'Waktu Kegiatan',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              _buildDateTimeTile(
                label: 'Waktu Mulai',
                value: _startAt,
                onChanged: (v) => _startAt = v,
              ),
              _buildDateTimeTile(
                label: 'Waktu Selesai',
                value: _endAt,
                onChanged: (v) => _endAt = v,
              ),
              const SizedBox(height: 16),
              const Text(
                'Jadwal Check-in',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              _buildDateTimeTile(
                label: 'Check-in Dibuka',
                value: _checkInOpensAt,
                onChanged: (v) => _checkInOpensAt = v,
              ),
              _buildDateTimeTile(
                label: 'Batas Tepat Waktu',
                value: _checkInOnTimeUntil,
                onChanged: (v) => _checkInOnTimeUntil = v,
              ),
              _buildDateTimeTile(
                label: 'Check-in Ditutup',
                value: _checkInClosesAt,
                onChanged: (v) => _checkInClosesAt = v,
              ),
              const SizedBox(height: 16),
              const Text(
                'Jadwal Check-out',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              _buildDateTimeTile(
                label: 'Check-out Dibuka',
                value: _checkOutOpensAt,
                onChanged: (v) => _checkOutOpensAt = v,
              ),
              _buildDateTimeTile(
                label: 'Batas Check-out (Target)',
                value: _checkOutDueAt,
                onChanged: (v) => _checkOutDueAt = v,
              ),
              _buildDateTimeTile(
                label: 'Check-out Ditutup',
                value: _checkOutClosesAt,
                onChanged: (v) => _checkOutClosesAt = v,
              ),
              const SizedBox(height: 24),
              CustomButton(
                label: _isEditMode ? 'Simpan Perubahan' : 'Simpan Sesi',
                isLoading: _isSaving,
                onPressed: _saveSession,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
