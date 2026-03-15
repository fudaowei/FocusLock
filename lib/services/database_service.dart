import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import '../models/session_model.dart';
import '../models/punishment_model.dart';
import '../models/journal_model.dart';

class DatabaseService {
  static final DatabaseService _instance = DatabaseService._internal();
  factory DatabaseService() => _instance;
  DatabaseService._internal();

  Database? _database;

  Future<Database> get database async {
    _database ??= await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, 'focuslock.db');

    return await openDatabase(
      path,
      version: 2,
      onCreate: _createTables,
      onUpgrade: _onUpgrade,
    );
  }

  Future<void> _createTables(Database db, int version) async {
    await db.execute('''
      CREATE TABLE sessions (
        id TEXT PRIMARY KEY,
        startTime INTEGER NOT NULL,
        plannedEndTime INTEGER NOT NULL,
        actualEndTime INTEGER,
        completedNormally INTEGER NOT NULL DEFAULT 0,
        durationMinutes INTEGER NOT NULL,
        lockLevel INTEGER NOT NULL DEFAULT 0,
        whitelistPackages TEXT,
        notes TEXT
      )
    ''');

    await db.execute('''
      CREATE TABLE punishments (
        id TEXT PRIMARY KEY,
        timestamp INTEGER NOT NULL,
        type INTEGER NOT NULL,
        amount INTEGER NOT NULL,
        evidencePath TEXT,
        cloudEvidenceUrl TEXT,
        isEmergency INTEGER NOT NULL DEFAULT 0,
        sessionId TEXT NOT NULL,
        notes TEXT
      )
    ''');

    await db.execute('''
      CREATE TABLE journal_entries (
        id TEXT PRIMARY KEY,
        date INTEGER NOT NULL,
        content TEXT,
        studyMinutes INTEGER NOT NULL DEFAULT 0,
        sessionIds TEXT,
        dailyReview TEXT
      )
    ''');

    await db.execute('CREATE INDEX idx_sessions_start ON sessions(startTime)');
    await db.execute(
        'CREATE INDEX idx_punishments_session ON punishments(sessionId)');
    await db.execute('CREATE INDEX idx_journal_date ON journal_entries(date)');
  }

  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      // Add any new columns for version 2
    }
  }

  // ============== SESSION CRUD ==============

  Future<String> insertSession(FocusSession session) async {
    final db = await database;
    await db.insert(
      'sessions',
      session.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
    return session.id;
  }

  Future<void> updateSession(FocusSession session) async {
    final db = await database;
    await db.update(
      'sessions',
      session.toMap(),
      where: 'id = ?',
      whereArgs: [session.id],
    );
  }

  Future<FocusSession?> getSession(String id) async {
    final db = await database;
    final maps = await db.query('sessions', where: 'id = ?', whereArgs: [id]);
    if (maps.isEmpty) return null;
    return FocusSession.fromMap(maps.first);
  }

  Future<List<FocusSession>> getAllSessions({int limit = 50}) async {
    final db = await database;
    final maps = await db.query(
      'sessions',
      orderBy: 'startTime DESC',
      limit: limit,
    );
    return maps.map((m) => FocusSession.fromMap(m)).toList();
  }

  Future<List<FocusSession>> getSessionsForDay(DateTime day) async {
    final db = await database;
    final startOfDay =
        DateTime(day.year, day.month, day.day).millisecondsSinceEpoch;
    final endOfDay =
        DateTime(day.year, day.month, day.day, 23, 59, 59).millisecondsSinceEpoch;

    final maps = await db.query(
      'sessions',
      where: 'startTime >= ? AND startTime <= ?',
      whereArgs: [startOfDay, endOfDay],
      orderBy: 'startTime DESC',
    );
    return maps.map((m) => FocusSession.fromMap(m)).toList();
  }

  Future<List<FocusSession>> getSessionsForRange(
      DateTime start, DateTime end) async {
    final db = await database;
    final maps = await db.query(
      'sessions',
      where: 'startTime >= ? AND startTime <= ?',
      whereArgs: [
        start.millisecondsSinceEpoch,
        end.millisecondsSinceEpoch,
      ],
      orderBy: 'startTime DESC',
    );
    return maps.map((m) => FocusSession.fromMap(m)).toList();
  }

  // ============== PUNISHMENT CRUD ==============

  Future<String> insertPunishment(PunishmentRecord punishment) async {
    final db = await database;
    await db.insert(
      'punishments',
      punishment.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
    return punishment.id;
  }

  Future<void> updatePunishment(PunishmentRecord punishment) async {
    final db = await database;
    await db.update(
      'punishments',
      punishment.toMap(),
      where: 'id = ?',
      whereArgs: [punishment.id],
    );
  }

  Future<List<PunishmentRecord>> getAllPunishments({int limit = 50}) async {
    final db = await database;
    final maps = await db.query(
      'punishments',
      orderBy: 'timestamp DESC',
      limit: limit,
    );
    return maps.map((m) => PunishmentRecord.fromMap(m)).toList();
  }

  Future<List<PunishmentRecord>> getPunishmentsForSession(
      String sessionId) async {
    final db = await database;
    final maps = await db.query(
      'punishments',
      where: 'sessionId = ?',
      whereArgs: [sessionId],
      orderBy: 'timestamp DESC',
    );
    return maps.map((m) => PunishmentRecord.fromMap(m)).toList();
  }

  // ============== JOURNAL CRUD ==============

  Future<String> insertJournal(JournalEntry entry) async {
    final db = await database;
    await db.insert(
      'journal_entries',
      entry.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
    return entry.id;
  }

  Future<void> updateJournal(JournalEntry entry) async {
    final db = await database;
    await db.update(
      'journal_entries',
      entry.toMap(),
      where: 'id = ?',
      whereArgs: [entry.id],
    );
  }

  Future<JournalEntry?> getJournalForDay(DateTime day) async {
    final db = await database;
    final startOfDay =
        DateTime(day.year, day.month, day.day).millisecondsSinceEpoch;
    final endOfDay =
        DateTime(day.year, day.month, day.day, 23, 59, 59).millisecondsSinceEpoch;

    final maps = await db.query(
      'journal_entries',
      where: 'date >= ? AND date <= ?',
      whereArgs: [startOfDay, endOfDay],
      limit: 1,
    );
    if (maps.isEmpty) return null;
    return JournalEntry.fromMap(maps.first);
  }

  Future<List<JournalEntry>> getAllJournals({int limit = 30}) async {
    final db = await database;
    final maps = await db.query(
      'journal_entries',
      orderBy: 'date DESC',
      limit: limit,
    );
    return maps.map((m) => JournalEntry.fromMap(m)).toList();
  }

  // ============== STATS ==============

  Future<DayStats> getTodayStats() async {
    final today = DateTime.now();
    return getStatsForDay(today);
  }

  Future<DayStats> getStatsForDay(DateTime day) async {
    final sessions = await getSessionsForDay(day);
    final db = await database;

    final startOfDay =
        DateTime(day.year, day.month, day.day).millisecondsSinceEpoch;
    final endOfDay =
        DateTime(day.year, day.month, day.day, 23, 59, 59).millisecondsSinceEpoch;

    final punishmentMaps = await db.query(
      'punishments',
      where: 'timestamp >= ? AND timestamp <= ?',
      whereArgs: [startOfDay, endOfDay],
    );

    int totalMinutes = 0;
    int completedCount = 0;

    for (final session in sessions) {
      if (session.completedNormally) {
        totalMinutes += session.durationMinutes;
        completedCount++;
      } else if (session.actualEndTime != null) {
        totalMinutes += session.actualDurationMinutes;
      }
    }

    return DayStats(
      date: day,
      totalStudyMinutes: totalMinutes,
      sessionCount: sessions.length,
      completedSessionCount: completedCount,
      violationCount: punishmentMaps.length,
    );
  }

  Future<List<DayStats>> getWeekStats() async {
    final now = DateTime.now();
    final stats = <DayStats>[];
    for (int i = 6; i >= 0; i--) {
      final day = now.subtract(Duration(days: i));
      stats.add(await getStatsForDay(day));
    }
    return stats;
  }

  Future<int> getStreakDays() async {
    int streak = 0;
    final today = DateTime.now();

    for (int i = 0; i < 365; i++) {
      final day = today.subtract(Duration(days: i));
      final sessions = await getSessionsForDay(day);
      final hasCompleted = sessions.any((s) => s.completedNormally);

      if (hasCompleted) {
        streak++;
      } else if (i > 0) {
        // Don't break streak if today has no completed sessions yet
        break;
      }
    }
    return streak;
  }

  Future<TotalStats> getTotalStats() async {
    final db = await database;

    final sessionResult = await db.rawQuery('''
      SELECT
        COUNT(*) as total_sessions,
        SUM(CASE WHEN completedNormally = 1 THEN durationMinutes ELSE
          CASE WHEN actualEndTime IS NOT NULL
            THEN (actualEndTime - startTime) / 60000
            ELSE 0 END
        END) as total_minutes,
        SUM(CASE WHEN completedNormally = 1 THEN 1 ELSE 0 END) as completed_sessions
      FROM sessions
    ''');

    final punishmentResult = await db.rawQuery(
        'SELECT COUNT(*) as count FROM punishments');

    final totalSessions = sessionResult.first['total_sessions'] as int? ?? 0;
    final totalMinutes = sessionResult.first['total_minutes'] as int? ?? 0;
    final completedSessions =
        sessionResult.first['completed_sessions'] as int? ?? 0;
    final totalViolations = punishmentResult.first['count'] as int? ?? 0;
    final streak = await getStreakDays();

    return TotalStats(
      totalSessions: totalSessions,
      completedSessions: completedSessions,
      totalStudyMinutes: totalMinutes,
      totalViolations: totalViolations,
      streakDays: streak,
    );
  }
}

class DayStats {
  final DateTime date;
  final int totalStudyMinutes;
  final int sessionCount;
  final int completedSessionCount;
  final int violationCount;

  DayStats({
    required this.date,
    required this.totalStudyMinutes,
    required this.sessionCount,
    required this.completedSessionCount,
    required this.violationCount,
  });

  String get formattedTime {
    final h = totalStudyMinutes ~/ 60;
    final m = totalStudyMinutes % 60;
    if (h > 0) return '${h}小时${m}分钟';
    return '$m分钟';
  }
}

class TotalStats {
  final int totalSessions;
  final int completedSessions;
  final int totalStudyMinutes;
  final int totalViolations;
  final int streakDays;

  TotalStats({
    required this.totalSessions,
    required this.completedSessions,
    required this.totalStudyMinutes,
    required this.totalViolations,
    required this.streakDays,
  });

  String get formattedTotalTime {
    final h = totalStudyMinutes ~/ 60;
    final m = totalStudyMinutes % 60;
    if (h > 0) return '${h}小时${m}分钟';
    return '$m分钟';
  }
}
