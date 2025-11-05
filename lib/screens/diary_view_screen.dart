// lib/screens/diary_view_screen.dart

import 'dart:io';
import 'package:flutter/material.dart';
import '../utils/colors.dart';
import '../utils/helpers.dart';
import '../models/diary_entry.dart';
import 'diary_screen.dart';

class DiaryViewScreen extends StatelessWidget {
  final DiaryEntry diary;
  final bool canEdit; // 수정 가능 여부 (오늘만)
  
  const DiaryViewScreen({
    super.key,
    required this.diary,
    this.canEdit = false,
  });

  // 이미지 확대 보기
  void _showImageFullscreen(BuildContext context, String imagePath) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => Scaffold(
          backgroundColor: Colors.black,
          appBar: AppBar(
            backgroundColor: Colors.black,
            leading: IconButton(
              icon: const Icon(Icons.close, color: Colors.white),
              onPressed: () => Navigator.pop(context),
            ),
          ),
          body: Center(
            child: InteractiveViewer(
              child: Image.file(File(imagePath)),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('일기 보기'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: Column(
        children: [
          // 날짜 표시
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            color: AppColors.cardBackground,
            child: Text(
              Helpers.formatDateKorean(Helpers.parseDate(diary.date)),
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
              textAlign: TextAlign.center,
            ),
          ),
          
          // 본문 (스크롤 가능)
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // 이미지들 (썸네일)
                  if (diary.imagePaths.isNotEmpty) ...[
                    _buildImagesThumbnails(context, diary.imagePaths),
                    const SizedBox(height: 32),
                  ],
                  
                  // 텍스트 내용
                  if (diary.content.isNotEmpty) ...[
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: AppColors.cardBackground,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Text(
                        diary.content,
                        style: const TextStyle(
                          fontSize: 16,
                          height: 1.6,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ),
                  ],
                  
                  // 하단 버튼 공간 확보
                  if (canEdit) const SizedBox(height: 80),
                ],
              ),
            ),
          ),
          
          // 수정 버튼 (오늘만)
          if (canEdit)
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.05),
                    blurRadius: 10,
                    offset: const Offset(0, -2),
                  ),
                ],
              ),
              child: SafeArea(
                child: SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () async {
                      final result = await Navigator.push<bool>(
                        context,
                        MaterialPageRoute(
                          builder: (context) => DiaryScreen(
                            date: diary.date,
                            existingDiary: diary,
                          ),
                        ),
                      );
                      
                      // 수정 완료 시 이전 화면으로 복귀
                      if (result == true && context.mounted) {
                        Navigator.pop(context, true);
                      }
                    },
                    child: const Text('일기 수정'),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
  
  // 이미지 썸네일 (가로 한 줄)
  Widget _buildImagesThumbnails(BuildContext context, List<String> imagePaths) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          '사진',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: 12),
        
        // 이미지들 가로로 배치
        SizedBox(
          height: 100,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: imagePaths.length,
            separatorBuilder: (context, index) => const SizedBox(width: 12),
            itemBuilder: (context, index) {
              final imagePath = imagePaths[index];
              return GestureDetector(
                onTap: () => _showImageFullscreen(context, imagePath),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: AspectRatio(
                    aspectRatio: 1,
                    child: Image.file(
                      File(imagePath),
                      fit: BoxFit.cover,
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}