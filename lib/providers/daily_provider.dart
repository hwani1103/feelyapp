// lib/providers/daily_provider.dart

import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/daily_entry.dart';
import '../services/database_service.dart';
import '../utils/helpers.dart';

/// 일일 기록 상태 관리
class DailyNotifier extends StateNotifier<AsyncValue<DailyEntry?>> {
  final DatabaseService _db = DatabaseService.instance;
  String? _currentDate; // 현재 보고 있는 날짜
  
  DailyNotifier() : super(const AsyncValue.loading()) {
    loadTodayEntry();
  }
  
  /// 오늘 기록 불러오기
  Future<void> loadTodayEntry() async {
    final today = Helpers.formatDate(DateTime.now());
    await loadEntryByDate(today);
  }
  
  /// 특정 날짜 기록 불러오기
  Future<void> loadEntryByDate(String date) async {
    state = const AsyncValue.loading();
    _currentDate = date;
    
    try {
      final entry = await _db.getDailyEntryByDate(date);
      state = AsyncValue.data(entry);
    } catch (e, stack) {
      state = AsyncValue.error(e, stack);
    }
  }
  
  /// 일일 기록 저장
  Future<void> saveEntry({
    String? emotionEmoji,
    String? activityEmoji,
    required int satisfactionLevel,
  }) async {
    try {
      final now = DateTime.now();
      final date = _currentDate ?? Helpers.formatDate(now);
      
      final entry = DailyEntry(
        date: date,
        emotionEmoji: emotionEmoji,
        activityEmoji: activityEmoji,
        satisfactionLevel: satisfactionLevel,
        createdAt: now,
        updatedAt: now,
      );
      
      await _db.saveDailyEntry(entry);
      state = AsyncValue.data(entry);
    } catch (e, stack) {
      state = AsyncValue.error(e, stack);
    }
  }
  
  /// 일일 기록 수정
  Future<void> updateEntry({
    String? emotionEmoji,
    String? activityEmoji,
    required int satisfactionLevel,
  }) async {
    final currentEntry = state.value;
    if (currentEntry == null) return;
    
    try {
      final updatedEntry = currentEntry.copyWith(
        emotionEmoji: emotionEmoji,
        activityEmoji: activityEmoji,
        satisfactionLevel: satisfactionLevel,
        updatedAt: DateTime.now(),
      );
      
      await _db.updateDailyEntry(updatedEntry);
      state = AsyncValue.data(updatedEntry);
    } catch (e, stack) {
      state = AsyncValue.error(e, stack);
    }
  }
}

/// Provider
final dailyProvider = StateNotifierProvider<DailyNotifier, AsyncValue<DailyEntry?>>((ref) {
  return DailyNotifier();
});

// 맨 아래 Provider 부분만 수정

/// 특정 날짜 일일 기록 조회 Provider - autoDispose 추가
final dailyByDateProvider = FutureProvider.autoDispose.family<DailyEntry?, String>((ref, date) async {
  final db = DatabaseService.instance;
  return await db.getDailyEntryByDate(date);
});

/// 월별 일일 기록 목록 Provider - autoDispose 추가
final dailiesOfMonthProvider = FutureProvider.autoDispose.family<List<DailyEntry>, DateTime>((ref, date) async {
  final db = DatabaseService.instance;
  return await db.getDailyEntriesByMonth(date.year, date.month);
});