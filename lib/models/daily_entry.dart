// lib/models/daily_entry.dart

/// 일일 기록 모델 (감정 + 행동 + 만족도)
class DailyEntry {
  final int? id;
  final String date;                  // yyyy-MM-dd
  final String? emotionEmoji;         // 감정 (선택)
  final String? activityEmoji;        // 행동 (선택)
  final int satisfactionLevel;        // 만족도 1~5 (필수)
  final DateTime createdAt;
  final DateTime updatedAt;
  
  DailyEntry({
    this.id,
    required this.date,
    this.emotionEmoji,
    this.activityEmoji,
    required this.satisfactionLevel,
    required this.createdAt,
    required this.updatedAt,
  });
  
  // DB → 객체
  factory DailyEntry.fromMap(Map<String, dynamic> map) {
    return DailyEntry(
      id: map['id'],
      date: map['date'],
      emotionEmoji: map['emotion_emoji'],
      activityEmoji: map['activity_emoji'],
      satisfactionLevel: map['satisfaction_level'],
      createdAt: DateTime.parse(map['created_at']),
      updatedAt: DateTime.parse(map['updated_at']),
    );
  }
  
  // 객체 → DB
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'date': date,
      'emotion_emoji': emotionEmoji,
      'activity_emoji': activityEmoji,
      'satisfaction_level': satisfactionLevel,
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
    };
  }
  
  // 복사본 생성
  DailyEntry copyWith({
    int? id,
    String? date,
    String? emotionEmoji,
    String? activityEmoji,
    int? satisfactionLevel,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return DailyEntry(
      id: id ?? this.id,
      date: date ?? this.date,
      emotionEmoji: emotionEmoji ?? this.emotionEmoji,
      activityEmoji: activityEmoji ?? this.activityEmoji,
      satisfactionLevel: satisfactionLevel ?? this.satisfactionLevel,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}