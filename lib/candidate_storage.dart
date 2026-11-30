import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

class CandidateStorage {
  static const String _candidatesKey = 'registered_candidates';

  static Future _loadRawList() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_candidatesKey);
    if (raw == null || raw.isEmpty) {
      return [];
    }
    return jsonDecode(raw);
  }

  static Future saveCandidate({
    required String name,
    required String email,
    required String password,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final items = await _loadRawList() as List;
    final cleanEmail = email.trim().toLowerCase();

    Map existingRecord = {};
    for (final item in items) {
      if (item is Map &&
          (item['email'] ?? '').toString().toLowerCase() == cleanEmail) {
        existingRecord = Map.from(item);
        break;
      }
    }

    items.removeWhere((item) {
      if (item is Map) {
        return (item['email'] ?? '').toString().toLowerCase() == cleanEmail;
      }
      return false;
    });

    final existingAttempts = existingRecord['attempts'] is List
        ? List.from(existingRecord['attempts'] as List)
        : [];

    items.add({
      'name': name.trim(),
      'email': cleanEmail,
      'password': password,
      'verified': true,
      'registeredAt':
          existingRecord['registeredAt'] ?? DateTime.now().toIso8601String(),
      'attempts': existingAttempts,
    });

    await prefs.setString(_candidatesKey, jsonEncode(items));
  }

  static Future loginCandidate({
    required String email,
    required String password,
  }) async {
    final items = await _loadRawList() as List;
    final cleanEmail = email.trim().toLowerCase();

    for (final item in items) {
      if (item is Map) {
        final itemEmail = (item['email'] ?? '').toString().toLowerCase();
        final itemPassword = (item['password'] ?? '').toString();
        final isVerified = item['verified'] == true;

        if (itemEmail == cleanEmail &&
            itemPassword == password &&
            isVerified) {
          return Map.from(item);
        }
      }
    }
    return null;
  }

  static Future recordExamAttempt({
    required String email,
    required int score,
    required int totalQuestions,
    String? designation,
  }) async {
    if (email.trim().isEmpty) return;

    final prefs = await SharedPreferences.getInstance();
    final items = await _loadRawList() as List;
    final cleanEmail = email.trim().toLowerCase();
    final cleanDesignation =
        (designation == null || designation.trim().isEmpty)
            ? 'General'
            : designation.trim().toUpperCase();

    for (var i = 0; i < items.length; i++) {
      final item = items[i];
      if (item is Map &&
          (item['email'] ?? '').toString().toLowerCase() == cleanEmail) {
        final updated = Map.from(item);
        final attempts = updated['attempts'] is List
            ? List.from(updated['attempts'] as List)
            : [];

        final attemptNumber = attempts.length + 1;
        attempts.add({
          'attempt': attemptNumber,
          'designation': cleanDesignation,
          'score': score,
          'total': totalQuestions,
          'date': DateTime.now().toIso8601String(),
        });

        updated['attempts'] = attempts;
        items[i] = updated;
        break;
      }
    }

    await prefs.setString(_candidatesKey, jsonEncode(items));
  }

  static Future getCandidateByEmail(String email) async {
    final items = await _loadRawList() as List;
    final cleanEmail = email.trim().toLowerCase();

    for (final item in items) {
      if (item is Map &&
          (item['email'] ?? '').toString().toLowerCase() == cleanEmail) {
        return Map.from(item);
      }
    }
    return null;
  }
}