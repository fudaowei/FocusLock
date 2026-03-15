import 'dart:convert';

class JournalEntry {
  String id;
  DateTime date;
  String content;
  int studyMinutes;
  List<String> sessionIds;
  String? dailyReview;

  JournalEntry({
    required this.id,
    required this.date,
    this.content = '',
    this.studyMinutes = 0,
    List<String>? sessionIds,
    this.dailyReview,
  }) : sessionIds = sessionIds ?? [];

  String get dateKey => '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'date': date.millisecondsSinceEpoch,
      'content': content,
      'studyMinutes': studyMinutes,
      'sessionIds': jsonEncode(sessionIds),
      'dailyReview': dailyReview,
    };
  }

  factory JournalEntry.fromMap(Map<String, dynamic> map) {
    return JournalEntry(
      id: map['id'] as String,
      date: DateTime.fromMillisecondsSinceEpoch(map['date'] as int),
      content: map['content'] as String? ?? '',
      studyMinutes: map['studyMinutes'] as int? ?? 0,
      sessionIds: map['sessionIds'] != null
          ? List<String>.from(jsonDecode(map['sessionIds'] as String) as List)
          : [],
      dailyReview: map['dailyReview'] as String?,
    );
  }

  JournalEntry copyWith({
    String? id,
    DateTime? date,
    String? content,
    int? studyMinutes,
    List<String>? sessionIds,
    String? dailyReview,
  }) {
    return JournalEntry(
      id: id ?? this.id,
      date: date ?? this.date,
      content: content ?? this.content,
      studyMinutes: studyMinutes ?? this.studyMinutes,
      sessionIds: sessionIds ?? this.sessionIds,
      dailyReview: dailyReview ?? this.dailyReview,
    );
  }
}
