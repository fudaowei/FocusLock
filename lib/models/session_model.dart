import 'dart:convert';

enum LockLevel { full, whitelist }

class FocusSession {
  String id;
  DateTime startTime;
  DateTime plannedEndTime;
  DateTime? actualEndTime;
  bool completedNormally;
  int durationMinutes;
  LockLevel lockLevel;
  List<String> whitelistPackages;
  String? notes;

  FocusSession({
    required this.id,
    required this.startTime,
    required this.plannedEndTime,
    this.actualEndTime,
    this.completedNormally = false,
    required this.durationMinutes,
    this.lockLevel = LockLevel.full,
    List<String>? whitelistPackages,
    this.notes,
  }) : whitelistPackages = whitelistPackages ?? [];

  /// Duration actually spent (in minutes)
  int get actualDurationMinutes {
    final end = actualEndTime ?? DateTime.now();
    return end.difference(startTime).inMinutes;
  }

  bool get isActive {
    return !completedNormally &&
        actualEndTime == null &&
        DateTime.now().isBefore(plannedEndTime);
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'startTime': startTime.millisecondsSinceEpoch,
      'plannedEndTime': plannedEndTime.millisecondsSinceEpoch,
      'actualEndTime': actualEndTime?.millisecondsSinceEpoch,
      'completedNormally': completedNormally ? 1 : 0,
      'durationMinutes': durationMinutes,
      'lockLevel': lockLevel.index,
      'whitelistPackages': jsonEncode(whitelistPackages),
      'notes': notes,
    };
  }

  factory FocusSession.fromMap(Map<String, dynamic> map) {
    return FocusSession(
      id: map['id'] as String,
      startTime: DateTime.fromMillisecondsSinceEpoch(map['startTime'] as int),
      plannedEndTime:
          DateTime.fromMillisecondsSinceEpoch(map['plannedEndTime'] as int),
      actualEndTime: map['actualEndTime'] != null
          ? DateTime.fromMillisecondsSinceEpoch(map['actualEndTime'] as int)
          : null,
      completedNormally: (map['completedNormally'] as int) == 1,
      durationMinutes: map['durationMinutes'] as int,
      lockLevel: LockLevel.values[map['lockLevel'] as int],
      whitelistPackages: map['whitelistPackages'] != null
          ? List<String>.from(
              jsonDecode(map['whitelistPackages'] as String) as List)
          : [],
      notes: map['notes'] as String?,
    );
  }

  FocusSession copyWith({
    String? id,
    DateTime? startTime,
    DateTime? plannedEndTime,
    DateTime? actualEndTime,
    bool? completedNormally,
    int? durationMinutes,
    LockLevel? lockLevel,
    List<String>? whitelistPackages,
    String? notes,
  }) {
    return FocusSession(
      id: id ?? this.id,
      startTime: startTime ?? this.startTime,
      plannedEndTime: plannedEndTime ?? this.plannedEndTime,
      actualEndTime: actualEndTime ?? this.actualEndTime,
      completedNormally: completedNormally ?? this.completedNormally,
      durationMinutes: durationMinutes ?? this.durationMinutes,
      lockLevel: lockLevel ?? this.lockLevel,
      whitelistPackages: whitelistPackages ?? this.whitelistPackages,
      notes: notes ?? this.notes,
    );
  }
}

class AppInfo {
  final String packageName;
  final String appName;
  final String? iconBase64;

  AppInfo({
    required this.packageName,
    required this.appName,
    this.iconBase64,
  });

  factory AppInfo.fromMap(Map<dynamic, dynamic> map) {
    return AppInfo(
      packageName: map['packageName'] as String,
      appName: map['appName'] as String,
      iconBase64: map['icon'] as String?,
    );
  }
}
