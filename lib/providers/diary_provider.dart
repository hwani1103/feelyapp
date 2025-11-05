// lib/providers/diary_provider.dart

import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/diary_entry.dart';
import '../services/database_service.dart';

/// 일기 데이터 상태 관리
class DiaryNotifier extends StateNotifier<AsyncValue<DiaryEntry?>> {
  final DatabaseService _db = DatabaseService.instance;
  
  DiaryNotifier() : super(const AsyncValue.loading());
  
  /// 특정 날짜 일기 불러오기
  Future<void> loadDiary(String date) async {
    state = const AsyncValue.loading();
    
    try {
      final diary = await _db.getDiaryByDate(date);
      state = AsyncValue.data(diary);
    } catch (e, stack) {
      state = AsyncValue.error(e, stack);
    }
  }
  
  /// 일기 저장
  Future<void> saveDiary({
    required String date,
    required String content,
    List<String> imagePaths = const [],
  }) async {
    try {
      final now = DateTime.now();
      final diary = DiaryEntry(
        date: date,
        content: content,
        imagePaths: imagePaths,
        createdAt: now,
        updatedAt: now,
      );
      
      await _db.saveDiary(diary);
      state = AsyncValue.data(diary);
    } catch (e, stack) {
      state = AsyncValue.error(e, stack);
    }
  }
  
  /// 일기 수정
  Future<void> updateDiary({
    required DiaryEntry diary,
    String? content,
    List<String>? imagePaths,
  }) async {
    try {
      final updatedDiary = diary.copyWith(
        content: content ?? diary.content,
        imagePaths: imagePaths ?? diary.imagePaths,
        updatedAt: DateTime.now(),
      );
      
      await _db.updateDiary(updatedDiary);
      state = AsyncValue.data(updatedDiary);
    } catch (e, stack) {
      state = AsyncValue.error(e, stack);
    }
  }
}

/// Provider
final diaryProvider = StateNotifierProvider<DiaryNotifier, AsyncValue<DiaryEntry?>>((ref) {
  return DiaryNotifier();
});

// 맨 아래 Provider 부분만 수정

/// 특정 날짜 일기 조회 Provider - autoDispose 추가
final diaryByDateProvider = FutureProvider.autoDispose.family<DiaryEntry?, String>((ref, date) async {
  final db = DatabaseService.instance;
  return await db.getDiaryByDate(date);
});