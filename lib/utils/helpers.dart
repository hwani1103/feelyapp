// lib/utils/helpers.dart

import 'package:intl/intl.dart';

/// 헬퍼 함수들
class Helpers {
  // 날짜 포맷: 2025-10-28
  static String formatDate(DateTime date) {
    return DateFormat('yyyy-MM-dd').format(date);
  }
  
  // 날짜 포맷: 2025년 10월 28일
  static String formatDateKorean(DateTime date) {
    return DateFormat('yyyy년 MM월 dd일').format(date);
  }
  
  // 시간 포맷: 20:15
  static String formatTime(DateTime date) {
    return DateFormat('HH:mm').format(date);
  }
  
  // 날짜+시간: 2025년 10월 28일 20:15
  static String formatDateTime(DateTime date) {
    return '${formatDateKorean(date)} ${formatTime(date)}';
  }
  
  // 오늘인지 체크
  static bool isToday(DateTime date) {
    final now = DateTime.now();
    return date.year == now.year && 
           date.month == now.month && 
           date.day == now.day;
  }
  
  // 문자열 → DateTime
  static DateTime parseDate(String dateString) {
    return DateTime.parse(dateString);
  }
  
  // 일기 첫 줄 추출 (15자)
  static String getFirstLine(String content, {int maxLength = 15}) {
    if (content.isEmpty) return '';
    
    final lines = content.split('\n');
    final firstLine = lines.first.trim();
    
    if (firstLine.length <= maxLength) {
      return firstLine;
    }
    
    return '${firstLine.substring(0, maxLength)}...';
  }
  
  // ========== 케이스 2: 새벽 4시 전까지는 전날로 간주 ==========
  /// 기록용 날짜 가져오기
  /// - 새벽 0시~3시 59분 → 전날 날짜 반환
  /// - 그 외 → 오늘 날짜 반환
  static DateTime getRecordDate(DateTime now) {
    if (now.hour >= 0 && now.hour < 4) {
      // 새벽이면 전날 반환
      return DateTime(now.year, now.month, now.day - 1);
    }
    return DateTime(now.year, now.month, now.day);
  }
  
  /// 기록용 날짜 문자열 (yyyy-MM-dd)
  static String getRecordDateString(DateTime now) {
    return formatDate(getRecordDate(now));
  }
  
  /// 현재 시각이 "기록 가능 시간"인지 (오늘 4시 ~ 내일 3시 59분)
  static bool isRecordableTime(DateTime target, DateTime now) {
    final recordDate = getRecordDate(now);
    final targetDate = DateTime(target.year, target.month, target.day);
    return recordDate == targetDate;
  }
}