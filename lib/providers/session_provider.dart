import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';
import '../models/session_model.dart';
import '../models/punishment_model.dart';
import '../services/database_service.dart';
import '../services/app_lock_service.dart';
import '../services/cloud_service.dart';
import '../services/notification_service.dart';

class SessionProvider extends ChangeNotifier {
  FocusSession? _currentSession;
  bool _isLocked = false;
  int _remainingSeconds = 0;
  Timer? _timer;
  bool _isLoading = false;
  String? _error;
  List<FocusSession> _recentSessions = [];

  // Today's stats
  int _todayStudyMinutes = 0;
  int _todaySessionCount = 0;
  int _todayViolationCount = 0;
  int _streakDays = 0;

  final DatabaseService _db = DatabaseService();
  final AppLockService _lockService = AppLockService();
  final CloudService _cloud = CloudService();
  final NotificationService _notifications = NotificationService();

  FocusSession? get currentSession => _currentSession;
  bool get isLocked => _isLocked;
  int get remainingSeconds => _remainingSeconds;
  bool get isLoading => _isLoading;
  String? get error => _error;
  List<FocusSession> get recentSessions => _recentSessions;
  int get todayStudyMinutes => _todayStudyMinutes;
  int get todaySessionCount => _todaySessionCount;
  int get todayViolationCount => _todayViolationCount;
  int get streakDays => _streakDays;

  bool get hasActiveSession => _currentSession != null && _isLocked;

  String get formattedRemainingTime {
    final h = _remainingSeconds ~/ 3600;
    final m = (_remainingSeconds % 3600) ~/ 60;
    final s = _remainingSeconds % 60;
    if (h > 0) {
      return '${h.toString().padLeft(2, '0')}:${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
    }
    return '${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
  }

  Future<void> initialize() async {
    await loadTodayStats();
    await loadRecentSessions();
    await _restoreActiveSession();
  }

  Future<void> _restoreActiveSession() async {
    final active = await _lockService.isSessionActive();
    if (active) {
      // Session was active before app restart - we need to check DB for current session
      final sessions = await _db.getAllSessions(limit: 1);
      if (sessions.isNotEmpty) {
        final lastSession = sessions.first;
        if (lastSession.isActive) {
          _currentSession = lastSession;
          _isLocked = true;
          final remaining = lastSession.plannedEndTime
              .difference(DateTime.now())
              .inSeconds;
          _remainingSeconds = remaining > 0 ? remaining : 0;
          if (_remainingSeconds > 0) {
            _startTimer();
          }
          notifyListeners();
        }
      }
    }
  }

  Future<void> loadTodayStats() async {
    try {
      final stats = await _db.getTodayStats();
      _todayStudyMinutes = stats.totalStudyMinutes;
      _todaySessionCount = stats.sessionCount;
      _todayViolationCount = stats.violationCount;
      _streakDays = await _db.getStreakDays();
      notifyListeners();
    } catch (e) {
      debugPrint('Load today stats error: $e');
    }
  }

  Future<void> loadRecentSessions() async {
    try {
      _recentSessions = await _db.getAllSessions(limit: 10);
      notifyListeners();
    } catch (e) {
      debugPrint('Load recent sessions error: $e');
    }
  }

  Future<bool> startSession({
    required int durationMinutes,
    required LockLevel lockLevel,
    List<String>? whitelistPackages,
    required PunishmentType punishmentType,
  }) async {
    if (_isLoading) return false;

    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final now = DateTime.now();
      final session = FocusSession(
        id: const Uuid().v4(),
        startTime: now,
        plannedEndTime: now.add(Duration(minutes: durationMinutes)),
        durationMinutes: durationMinutes,
        lockLevel: lockLevel,
        whitelistPackages: whitelistPackages ?? [],
      );

      // Save to database
      await _db.insertSession(session);

      // Start the Android lock service
      await _lockService.startSession(session);

      _currentSession = session;
      _isLocked = true;
      _remainingSeconds = durationMinutes * 60;

      // Start countdown timer
      _startTimer();

      // Sync to cloud
      _cloud.syncSession(session);

      await loadTodayStats();
      await loadRecentSessions();

      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      _error = '启动专注会话失败: $e';
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  void _startTimer() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_remainingSeconds <= 0) {
        _onSessionComplete();
        return;
      }
      _remainingSeconds--;
      notifyListeners();
    });
  }

  Future<void> _onSessionComplete() async {
    _timer?.cancel();
    _timer = null;

    if (_currentSession == null) return;

    final completedSession = _currentSession!.copyWith(
      actualEndTime: DateTime.now(),
      completedNormally: true,
    );

    await _db.updateSession(completedSession);
    await _lockService.stopSession();

    // Show completion notification
    await _notifications
        .showSessionCompleteNotification(completedSession.durationMinutes);

    _currentSession = completedSession;
    _isLocked = false;
    _remainingSeconds = 0;

    await loadTodayStats();
    await loadRecentSessions();

    _cloud.syncSession(completedSession);

    notifyListeners();
  }

  Future<void> endSessionEarly({bool isEmergency = false}) async {
    _timer?.cancel();
    _timer = null;

    if (_currentSession == null) return;

    final endedSession = _currentSession!.copyWith(
      actualEndTime: DateTime.now(),
      completedNormally: false,
    );

    await _db.updateSession(endedSession);
    await _lockService.stopSession();

    _currentSession = endedSession;
    _isLocked = false;

    await loadTodayStats();
    await loadRecentSessions();

    _cloud.syncSession(endedSession);

    notifyListeners();
  }

  Future<void> updateSessionNotes(String notes) async {
    if (_currentSession == null) return;
    final updated = _currentSession!.copyWith(notes: notes);
    _currentSession = updated;
    await _db.updateSession(updated);
    notifyListeners();
  }

  Future<PunishmentRecord> recordPunishment({
    required PunishmentType type,
    required int amount,
    required bool isEmergency,
    required String sessionId,
    String? evidencePath,
    String notes = '',
  }) async {
    final punishment = PunishmentRecord(
      id: const Uuid().v4(),
      timestamp: DateTime.now(),
      type: type,
      amount: amount,
      isEmergency: isEmergency,
      sessionId: sessionId,
      evidencePath: evidencePath,
      notes: notes,
    );

    await _db.insertPunishment(punishment);

    // Upload evidence to cloud if available
    if (evidencePath != null) {
      final url = await _cloud.uploadEvidence(evidencePath);
      if (url != null) {
        final updated = punishment.copyWith(cloudEvidenceUrl: url);
        await _db.updatePunishment(updated);
        _cloud.syncPunishment(updated);
        await loadTodayStats();
        notifyListeners();
        return updated;
      }
    }

    _cloud.syncPunishment(punishment);
    await loadTodayStats();
    notifyListeners();
    return punishment;
  }

  Future<void> clearCurrentSession() async {
    _currentSession = null;
    _isLocked = false;
    _remainingSeconds = 0;
    _timer?.cancel();
    _timer = null;
    notifyListeners();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }
}
