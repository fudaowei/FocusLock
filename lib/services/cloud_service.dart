import 'dart:io';
import 'package:flutter/foundation.dart';
import '../models/session_model.dart';
import '../models/punishment_model.dart';
import '../models/journal_model.dart';

// Firebase imports - will fail gracefully if not configured
// ignore: depend_on_referenced_packages
import 'package:firebase_core/firebase_core.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';

class CloudService {
  static final CloudService _instance = CloudService._internal();
  factory CloudService() => _instance;
  CloudService._internal();

  bool _initialized = false;
  bool _available = false;

  Future<bool> initialize() async {
    if (_initialized) return _available;
    _initialized = true;

    try {
      // Check if Firebase is already initialized
      if (Firebase.apps.isNotEmpty) {
        _available = true;
        return true;
      }

      await Firebase.initializeApp();
      _available = true;
      return true;
    } catch (e) {
      debugPrint('Firebase not configured: $e');
      _available = false;
      return false;
    }
  }

  bool get isConfigured => _available;

  Future<String?> uploadEvidence(String localPath) async {
    if (!_available) return null;

    try {
      final file = File(localPath);
      if (!await file.exists()) return null;

      final fileName =
          'evidence/${DateTime.now().millisecondsSinceEpoch}_${file.path.split('/').last}';
      final storageRef = FirebaseStorage.instance.ref().child(fileName);

      final uploadTask = await storageRef.putFile(file);
      final downloadUrl = await uploadTask.ref.getDownloadURL();
      return downloadUrl;
    } catch (e) {
      debugPrint('Upload evidence error: $e');
      return null;
    }
  }

  Future<bool> syncSession(FocusSession session) async {
    if (!_available) return false;

    try {
      final data = session.toMap();
      data['syncedAt'] = FieldValue.serverTimestamp();

      await FirebaseFirestore.instance
          .collection('sessions')
          .doc(session.id)
          .set(data);
      return true;
    } catch (e) {
      debugPrint('Sync session error: $e');
      return false;
    }
  }

  Future<bool> syncPunishment(PunishmentRecord punishment) async {
    if (!_available) return false;

    try {
      final data = punishment.toMap();
      data['syncedAt'] = FieldValue.serverTimestamp();

      await FirebaseFirestore.instance
          .collection('punishments')
          .doc(punishment.id)
          .set(data);
      return true;
    } catch (e) {
      debugPrint('Sync punishment error: $e');
      return false;
    }
  }

  Future<bool> syncJournal(JournalEntry entry) async {
    if (!_available) return false;

    try {
      final data = entry.toMap();
      data['syncedAt'] = FieldValue.serverTimestamp();

      await FirebaseFirestore.instance
          .collection('journal_entries')
          .doc(entry.id)
          .set(data);
      return true;
    } catch (e) {
      debugPrint('Sync journal error: $e');
      return false;
    }
  }
}
