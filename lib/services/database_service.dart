// lib/services/database_service.dart

import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import '../models/daily_entry.dart';
import '../models/diary_entry.dart';
import '../utils/constants.dart';

/// 데이터베이스 서비스
class DatabaseService {
  static Database? _database;
  
  // 싱글톤 패턴
  static final DatabaseService instance = DatabaseService._init();
  DatabaseService._init();
  
  // DB 인스턴스 가져오기
  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDB();
    return _database!;
  }
  
  // DB 초기화
  Future<Database> _initDB() async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, AppConstants.dbName);
    
    return await openDatabase(
      path,
      version: AppConstants.dbVersion,
      onCreate: _createDB,
    );
  }
  
  // 테이블 생성
  Future<void> _createDB(Database db, int version) async {
    // 일일 기록 테이블
    await db.execute('''
      CREATE TABLE daily_entries (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        date TEXT NOT NULL UNIQUE,
        emotion_emoji TEXT,
        activity_emoji TEXT,
        satisfaction_level INTEGER NOT NULL,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL
      )
    ''');
    
    // 일기 테이블
    await db.execute('''
      CREATE TABLE diary_entries (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        date TEXT NOT NULL UNIQUE,
        content TEXT NOT NULL,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL,
        FOREIGN KEY (date) REFERENCES daily_entries(date)
      )
    ''');
    
    // 이미지 테이블
    await db.execute('''
      CREATE TABLE diary_images (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        diary_date TEXT NOT NULL,
        image_path TEXT NOT NULL,
        order_index INTEGER NOT NULL,
        created_at TEXT NOT NULL,
        FOREIGN KEY (diary_date) REFERENCES diary_entries(date)
      )
    ''');
    
    // 인덱스 생성
    await db.execute('CREATE INDEX idx_daily_date ON daily_entries(date)');
    await db.execute('CREATE INDEX idx_diary_date ON diary_entries(date)');
  }
  
  // ==================== 일일 기록 (DailyEntry) ====================
  
  /// 일일 기록 저장
  Future<int> saveDailyEntry(DailyEntry entry) async {
    final db = await database;
    return await db.insert(
      'daily_entries',
      entry.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }
  
  /// 특정 날짜 일일 기록 조회
  Future<DailyEntry?> getDailyEntryByDate(String date) async {
    final db = await database;
    final maps = await db.query(
      'daily_entries',
      where: 'date = ?',
      whereArgs: [date],
    );
    
    if (maps.isEmpty) return null;
    return DailyEntry.fromMap(maps.first);
  }
  
  /// 월별 일일 기록 조회 (달력용)
  Future<List<DailyEntry>> getDailyEntriesByMonth(int year, int month) async {
    final db = await database;
    final yearMonth = '$year-${month.toString().padLeft(2, '0')}';
    
    final maps = await db.query(
      'daily_entries',
      where: 'date LIKE ?',
      whereArgs: ['$yearMonth%'],
      orderBy: 'date ASC',
    );
    
    return maps.map((map) => DailyEntry.fromMap(map)).toList();
  }
  
  Future<int> updateDailyEntry(DailyEntry entry) async {
  final db = await database;
  
  // id를 제외한 맵 생성
  final map = entry.toMap();
  map.remove('id'); // ✅ id 제거
  
  return await db.update(
    'daily_entries',
    map,
    where: 'date = ?',
    whereArgs: [entry.date],
  );
}
  
  // ==================== 일기 ====================
  
  /// 일기 저장
  Future<int> saveDiary(DiaryEntry diary) async {
    final db = await database;
    
    return await db.transaction((txn) async {
      // 일기 본문 저장
      final diaryId = await txn.insert(
        'diary_entries',
        diary.toMap(),
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
      
      // 기존 이미지 삭제
      await txn.delete(
        'diary_images',
        where: 'diary_date = ?',
        whereArgs: [diary.date],
      );
      
      // 새 이미지 저장
      for (int i = 0; i < diary.imagePaths.length; i++) {
        await txn.insert('diary_images', {
          'diary_date': diary.date,
          'image_path': diary.imagePaths[i],
          'order_index': i,
          'created_at': DateTime.now().toIso8601String(),
        });
      }
      
      return diaryId;
    });
  }
  
  /// 특정 날짜 일기 조회
  Future<DiaryEntry?> getDiaryByDate(String date) async {
    final db = await database;
    
    // 일기 본문
    final diaryMaps = await db.query(
      'diary_entries',
      where: 'date = ?',
      whereArgs: [date],
    );
    
    if (diaryMaps.isEmpty) return null;
    
    // 이미지 경로들
    final imageMaps = await db.query(
      'diary_images',
      where: 'diary_date = ?',
      whereArgs: [date],
      orderBy: 'order_index ASC',
    );
    
    final imagePaths = imageMaps
        .map((map) => map['image_path'] as String)
        .toList();
    
    final diary = DiaryEntry.fromMap(diaryMaps.first);
    return diary.copyWith(imagePaths: imagePaths);
  }
  
  /// 일기 수정
  Future<int> updateDiary(DiaryEntry diary) async {
    return await saveDiary(diary); // 저장과 동일 로직
  }
  
  /// 월별 일기 존재 날짜 조회 (달력용) ✅ 새로 추가
  Future<Set<String>> getDiaryDatesOfMonth(int year, int month) async {
    final db = await database;
    final yearMonth = '$year-${month.toString().padLeft(2, '0')}';
    
    final maps = await db.query(
      'diary_entries',
      columns: ['date'],
      where: 'date LIKE ?',
      whereArgs: ['$yearMonth%'],
    );
    
    return maps.map((map) => map['date'] as String).toSet();
  }
  
  // ==================== 유틸리티 ====================
  
  /// DB 닫기
  Future<void> close() async {
    final db = await database;
    await db.close();
  }
}