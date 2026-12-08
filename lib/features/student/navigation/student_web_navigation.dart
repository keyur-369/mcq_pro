import 'package:flutter/foundation.dart';
import 'package:mcq_test_app/models/question.dart';
import 'package:mcq_test_app/models/test.dart';

/// Top-level student navigation destinations represented in the persistent
/// Desktop/Tablet left sidebar (`StudentDesktopSidebar`) and routes.
enum StudentWebDestination {
  dashboard,
  tests,
  materials,
  messages,
  performance,
  profile,
}

/// Target metadata for opening an individual teacher conversation inside the
/// Student Web Shell without losing the global sidebar.
@immutable
class StudentChatTarget {
  const StudentChatTarget({
    this.conversationId,
    required this.teacherId,
    required this.studentId,
    required this.teacherName,
    required this.subtitle,
    this.teacherEmail,
  });

  final String? conversationId;
  final String teacherId;
  final String studentId;
  final String teacherName;
  final String subtitle;
  final String? teacherEmail;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is StudentChatTarget &&
        other.conversationId == conversationId &&
        other.teacherId == teacherId &&
        other.studentId == studentId &&
        other.teacherName == teacherName;
  }

  @override
  int get hashCode =>
      Object.hash(conversationId, teacherId, studentId, teacherName);
}

/// Target payload for rendering a student's test result report inside
/// `StudentWebShell` while keeping `My Performance` highlighted.
@immutable
class StudentResultTarget {
  const StudentResultTarget({
    required this.score,
    required this.total,
    required this.questions,
    required this.selectedAnswers,
    this.test,
    this.studentName,
    this.rollNumber,
  });

  final int score;
  final int total;
  final List<Question> questions;
  final Map<String, String> selectedAnswers;
  final Test? test;
  final String? studentName;
  final String? rollNumber;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is StudentResultTarget &&
        other.score == score &&
        other.total == total &&
        other.test?.id == test?.id;
  }

  @override
  int get hashCode => Object.hash(score, total, test?.id);
}

/// Typed student route configuration synchronized with browser history & URLs.
@immutable
class StudentWebLocation {
  const StudentWebLocation({
    required this.destination,
    this.showNotifications = false,
    this.chatTarget,
    this.resultTarget,
  });

  const StudentWebLocation.dashboard()
    : destination = StudentWebDestination.dashboard,
      showNotifications = false,
      chatTarget = null,
      resultTarget = null;

  const StudentWebLocation.notifications()
    : destination = StudentWebDestination.dashboard,
      showNotifications = true,
      chatTarget = null,
      resultTarget = null;

  const StudentWebLocation.tests()
    : destination = StudentWebDestination.tests,
      showNotifications = false,
      chatTarget = null,
      resultTarget = null;

  const StudentWebLocation.materials()
    : destination = StudentWebDestination.materials,
      showNotifications = false,
      chatTarget = null,
      resultTarget = null;

  const StudentWebLocation.messages({this.chatTarget})
    : destination = StudentWebDestination.messages,
      showNotifications = false,
      resultTarget = null;

  const StudentWebLocation.performance({this.resultTarget})
    : destination = StudentWebDestination.performance,
      showNotifications = false,
      chatTarget = null;

  const StudentWebLocation.profile()
    : destination = StudentWebDestination.profile,
      showNotifications = false,
      chatTarget = null,
      resultTarget = null;

  final StudentWebDestination destination;
  final bool showNotifications;
  final StudentChatTarget? chatTarget;
  final StudentResultTarget? resultTarget;

  bool get isChatConversation =>
      destination == StudentWebDestination.messages && chatTarget != null;

  bool get isResultReport =>
      destination == StudentWebDestination.performance && resultTarget != null;

  /// Canonical URL path corresponding to this route.
  String get path {
    if (showNotifications) return '/student/notifications';
    switch (destination) {
      case StudentWebDestination.dashboard:
        return '/student/dashboard';
      case StudentWebDestination.tests:
        return '/student/tests';
      case StudentWebDestination.materials:
        return '/student/materials';
      case StudentWebDestination.messages:
        return chatTarget != null
            ? '/student/messages/chat'
            : '/student/messages';
      case StudentWebDestination.performance:
        return resultTarget != null
            ? '/student/results'
            : '/student/performance';
      case StudentWebDestination.profile:
        return '/student/profile';
    }
  }

  Uri get uri => Uri(path: path);

  /// Parses an incoming URL or browser history location back into a safe route.
  static StudentWebLocation fromUri(
    Uri uri, {
    StudentChatTarget? preservedChat,
    StudentResultTarget? preservedResult,
  }) {
    final normalized = uri.path.trim().toLowerCase();
    switch (normalized) {
      case '/student/tests':
        return const StudentWebLocation.tests();
      case '/student/materials':
        return const StudentWebLocation.materials();
      case '/student/messages/chat':
        return StudentWebLocation.messages(chatTarget: preservedChat);
      case '/student/messages':
        return const StudentWebLocation.messages();
      case '/student/results':
        return StudentWebLocation.performance(resultTarget: preservedResult);
      case '/student/performance':
        return const StudentWebLocation.performance();
      case '/student/profile':
        return const StudentWebLocation.profile();
      case '/student/notifications':
        return const StudentWebLocation.notifications();
      case '/student/dashboard':
      case '/student':
      default:
        return const StudentWebLocation.dashboard();
    }
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is StudentWebLocation &&
        other.destination == destination &&
        other.showNotifications == showNotifications &&
        other.chatTarget == chatTarget &&
        other.resultTarget == resultTarget;
  }

  @override
  int get hashCode =>
      Object.hash(destination, showNotifications, chatTarget, resultTarget);
}
