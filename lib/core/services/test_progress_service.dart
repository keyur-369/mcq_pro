import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Snapshot of an in-progress student test attempt stored locally so a student
/// who is logged out (or closes the app) mid-test can resume from the exact
/// question, selected answers, and remaining timer upon logging back in.
class TestProgressData {
  const TestProgressData({
    required this.testId,
    required this.studentId,
    required this.testTitle,
    required this.currentQuestionIndex,
    required this.remainingSeconds,
    required this.selectedAnswers,
    required this.updatedAt,
  });

  final String testId;
  final String studentId;
  final String testTitle;
  final int currentQuestionIndex;
  final int remainingSeconds;
  final Map<String, String> selectedAnswers;
  final DateTime updatedAt;

  Map<String, dynamic> toJson() => {
        'testId': testId,
        'studentId': studentId,
        'testTitle': testTitle,
        'currentQuestionIndex': currentQuestionIndex,
        'remainingSeconds': remainingSeconds,
        'selectedAnswers': selectedAnswers,
        'updatedAt': updatedAt.toIso8601String(),
      };

  factory TestProgressData.fromJson(Map<String, dynamic> json) {
    final rawAnswers = json['selectedAnswers'];
    final parsedAnswers = <String, String>{};
    if (rawAnswers is Map) {
      for (final entry in rawAnswers.entries) {
        parsedAnswers[entry.key.toString()] = entry.value.toString();
      }
    }

    return TestProgressData(
      testId: json['testId']?.toString() ?? '',
      studentId: json['studentId']?.toString() ?? '',
      testTitle: json['testTitle']?.toString() ?? 'Test',
      currentQuestionIndex: (json['currentQuestionIndex'] as num?)?.toInt() ?? 0,
      remainingSeconds: (json['remainingSeconds'] as num?)?.toInt() ?? 0,
      selectedAnswers: parsedAnswers,
      updatedAt: DateTime.tryParse(json['updatedAt']?.toString() ?? '') ??
          DateTime.now(),
    );
  }
}

class TestProgressService {
  static const String _keyPrefix = 'in_progress_test_';

  static String _key(String studentId, String testId) =>
      '$_keyPrefix${studentId}_$testId';

  static Future<void> saveProgress(TestProgressData data) async {
    if (data.studentId.isEmpty || data.testId.isEmpty) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        _key(data.studentId, data.testId),
        jsonEncode(data.toJson()),
      );
    } catch (e) {
      debugPrint('TestProgressService.saveProgress error: $e');
    }
  }

  static Future<TestProgressData?> loadProgress({
    required String studentId,
    required String testId,
  }) async {
    if (studentId.isEmpty || testId.isEmpty) return null;
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_key(studentId, testId));
      if (raw == null || raw.isEmpty) return null;
      final decoded = jsonDecode(raw);
      if (decoded is! Map<String, dynamic>) return null;
      final data = TestProgressData.fromJson(decoded);
      if (data.testId.isEmpty || data.studentId.isEmpty) return null;
      return data;
    } catch (e) {
      debugPrint('TestProgressService.loadProgress error: $e');
      return null;
    }
  }

  static Future<void> clearProgress({
    required String studentId,
    required String testId,
  }) async {
    if (studentId.isEmpty || testId.isEmpty) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_key(studentId, testId));
    } catch (e) {
      debugPrint('TestProgressService.clearProgress error: $e');
    }
  }

  static Future<TestProgressData?> findLatestProgressForStudent(
    String studentId,
  ) async {
    if (studentId.isEmpty) return null;
    try {
      final prefs = await SharedPreferences.getInstance();
      final prefix = '$_keyPrefix${studentId}_';
      TestProgressData? latest;
      for (final key in prefs.getKeys()) {
        if (!key.startsWith(prefix)) continue;
        final raw = prefs.getString(key);
        if (raw == null || raw.isEmpty) continue;
        try {
          final decoded = jsonDecode(raw);
          if (decoded is! Map<String, dynamic>) continue;
          final data = TestProgressData.fromJson(decoded);
          if (data.testId.isEmpty) continue;
          if (latest == null || data.updatedAt.isAfter(latest.updatedAt)) {
            latest = data;
          }
        } catch (_) {}
      }
      return latest;
    } catch (e) {
      debugPrint('TestProgressService.findLatestProgressForStudent error: $e');
      return null;
    }
  }
}
