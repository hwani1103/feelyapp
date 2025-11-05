// lib/models/diary_entry.dart

/// 일기 기록 모델
class DiaryEntry {
  final int? id;
  final String date;        // yyyy-MM-dd (daily_entry와 연결)
  final String content;     // 일기 내용
  final List<String> imagePaths; // 이미지 경로들
  final DateTime createdAt;
  final DateTime updatedAt;
  
  DiaryEntry({
    this.id,
    required this.date,
    required this.content,
    this.imagePaths = const [],
    required this.createdAt,
    required this.updatedAt,
  });
  
  // DB → 객체
  factory DiaryEntry.fromMap(Map<String, dynamic> map) {
    return DiaryEntry(
      id: map['id'],
      date: map['date'],
      content: map['content'],
      imagePaths: [], // 나중에 별도 테이블에서 로드
      createdAt: DateTime.parse(map['created_at']),
      updatedAt: DateTime.parse(map['updated_at']),
    );
  }
  
  // 객체 → DB
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'date': date,
      'content': content,
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
    };
  }
  
  // 복사본 생성
  DiaryEntry copyWith({
    int? id,
    String? date,
    String? content,
    List<String>? imagePaths,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return DiaryEntry(
      id: id ?? this.id,
      date: date ?? this.date,
      content: content ?? this.content,
      imagePaths: imagePaths ?? this.imagePaths,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}