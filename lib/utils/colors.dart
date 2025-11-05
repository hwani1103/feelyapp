// lib/utils/colors.dart

import 'package:flutter/material.dart';

/// 앱 색상 테마
class AppColors {
  // 기본 색상
  static const Color primary = Color(0xFF6C63FF);
  static const Color secondary = Color(0xFFFF6584);
  static const Color background = Color(0xFFF8F9FA);
  
  // 텍스트
  static const Color textPrimary = Color(0xFF2D3436);
  static const Color textSecondary = Color(0xFF636E72);
  static const Color textHint = Color(0xFFB2BEC3);
  
  // 감정별 색상 (미세한 배경색)
  static const Color happyBg = Color(0xFFFFF9E6);
  static const Color calmBg = Color(0xFFE8F5E9);
  static const Color normalBg = Color(0xFFF5F5F5);
  static const Color sadBg = Color(0xFFE3F2FD);
  static const Color angryBg = Color(0xFFFFEBEE);
  
  // 기능 색상
  static const Color success = Color(0xFF00B894);
  static const Color warning = Color(0xFFFDCB6E);
  static const Color error = Color(0xFFD63031);
  
  // 카드/컨테이너
  static const Color cardBackground = Colors.white;
  static const Color divider = Color(0xFFDFE6E9);
}