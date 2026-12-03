import 'dart:convert';
import 'dart:io' if (dart.library.io) 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:image_picker/image_picker.dart';
import 'dart:typed_data';
import 'package:firebase_database/firebase_database.dart';
import 'package:flutter_image_compress/flutter_image_compress.dart';

/// Service untuk mengompres, mengunggah, dan mengambil foto presensi dalam format base64
/// pada Firebase Realtime Database.
class StorageService {
  final FirebaseDatabase _database = FirebaseDatabase.instance;

  /// Cache sederhana di memori agar foto yang sudah dimuat tidak diunduh berulang kali.
  static final Map<String, Uint8List> _photoCache = {};

  /// Mengompres file foto menggunakan `flutter_image_compress` sebelum diunggah.
  Future<Uint8List> compressPhoto(dynamic file) async {
    if (kIsWeb) {
      return await file.readAsBytes();
    }
    final compressed = await FlutterImageCompress.compressWithFile(
      file.path,
      minWidth: 720,
      minHeight: 720,
      quality: 60,
    );

    if (compressed != null && compressed.isNotEmpty) {
      return Uint8List.fromList(compressed);
    }
    return await file.readAsBytes();
  }

  /// Mengunggah foto terkompresi dalam format base64 ke Firebase Realtime Database.
  /// Mengembalikan path database tempat foto disimpan.
  Future<String> uploadAttendancePhoto({
    required dynamic photoFile,
    required String sessionId,
    required String participantUid,
    required bool isCheckOut,
  }) async {
    final compressedBytes = await compressPhoto(photoFile);
    final base64Image = base64Encode(compressedBytes);

    final typeFolder = isCheckOut ? 'checkout' : 'checkin';
    final path = 'attendance_photos/$sessionId/$participantUid/$typeFolder';

    await _database.ref(path).set({
      'base64': base64Image,
      'sessionId': sessionId,
      'participantUid': participantUid,
      'type': typeFolder,
      'uploadedAt': ServerValue.timestamp,
    });

    _photoCache[path] = compressedBytes;
    return path;
  }

  /// Mengambil data byte foto dari Firebase Realtime Database berdasarkan [path].
  Future<Uint8List?> getPhotoBytes(String path) async {
    if (_photoCache.containsKey(path)) {
      return _photoCache[path];
    }

    final snapshot = await _database.ref(path).get();
    if (!snapshot.exists) return null;

    final base64Value = snapshot.child('base64').value;
    if (base64Value is! String || base64Value.isEmpty) {
      return null;
    }

    final bytes = base64Decode(base64Value);
    _photoCache[path] = bytes;
    return bytes;
  }
}
