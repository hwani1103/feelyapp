// lib/utils/constants.dart

import 'package:flutter/material.dart';

/// 앱 전역 상수
class AppConstants {
  // ========== 감정 카테고리 (선택) ==========
  static const List<Map<String, String>> emotions = [
    {'emoji': '😊', 'label': '행복'},
    {'emoji': '😌', 'label': '평온'},
    {'emoji': '😢', 'label': '슬픔'},
    {'emoji': '😡', 'label': '화남'},
    {'emoji': '😐', 'label': '그냥'},
  ];

  // ========== 행동 카테고리 (선택) ==========
  static const List<Map<String, String>> activities = [
    {'emoji': '🏋️', 'label': '운동'},
    {'emoji': '🏃', 'label': '달리기'},
    {'emoji': '📚', 'label': '공부'},
    {'emoji': '💰', 'label': '돈'},
    {'emoji': '❤️', 'label': '연애'},
    {'emoji': '🎮', 'label': '게임'},
  ];

  // ========== 만족도 카테고리 (필수) ==========
  static const List<Map<String, dynamic>> satisfactions = [
    {'level': 1, 'emoji': '🌧️', 'label': '적적한 하루'},
    {'level': 2, 'emoji': '☁️', 'label': '아쉬운 하루'},
    {'level': 3, 'emoji': '🌤️', 'label': '평범한 하루'},
    {'level': 4, 'emoji': '☀️', 'label': '좋았던 하루'},
    {'level': 5, 'emoji': '🌈', 'label': '최고의 하루'},
  ];
// ========== 일기 표시 ==========
static const String diaryExistsEmoji = '🔵';  // 일기 있음
static const String diaryEmptyEmoji = '⚪';   // 일기 없음
  // 만족도 레벨로 이모지 찾기
  static String getSatisfactionEmoji(int level) {
    final item = satisfactions.firstWhere(
      (s) => s['level'] == level,
      orElse: () => satisfactions[2], // 기본값: 3
    );
    return item['emoji'] as String;
  }

  // 만족도 레벨로 라벨 찾기
  static String getSatisfactionLabel(int level) {
    final item = satisfactions.firstWhere(
      (s) => s['level'] == level,
      orElse: () => satisfactions[2],
    );
    return item['label'] as String;
  }

  // ========== 시간대별 멘트 ==========
  static String getTimeGreeting() {
    final hour = DateTime.now().hour;
    
    if (hour >= 5 && hour < 12) {
      return '좋은 아침, 오늘 기분은 어때요?';
    } else if (hour >= 12 && hour < 18) {
      return '오후네요, 지금 기분은?';
    } else if (hour >= 18 && hour < 22) {
      return '저녁이에요, 오늘 하루 어땠나요?';
    } else {
      return '하루 마무리, 기분을 기록해볼까요?';
    }
  }

  // ========== 제한 ==========
  static const int maxDiaryLength = 1000;
  static const int maxImages = 3;
  
  // ========== DB ==========
  static const String dbName = 'feely.db';
  static const int dbVersion = 1;
  
  // ========== 반응형 크기 ==========
  static double emojiSize(BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    if (width < 360) return 40;
    if (width > 400) return 56;
    return 48;
  }
  
  static double gridSpacing(BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    if (width < 360) return 12;
    if (width > 400) return 20;
    return 16;
  }
  
}
