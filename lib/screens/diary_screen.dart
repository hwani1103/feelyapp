import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as path;
import '../utils/colors.dart';
import '../utils/constants.dart';
import '../utils/helpers.dart';
import '../providers/diary_provider.dart';
import '../models/diary_entry.dart';

class DiaryScreen extends ConsumerStatefulWidget {
  final String date;
  final DiaryEntry? existingDiary;
  
  const DiaryScreen({
    super.key,
    required this.date,
    this.existingDiary,
  });

  @override
  ConsumerState<DiaryScreen> createState() => _DiaryScreenState();
}

class _DiaryScreenState extends ConsumerState<DiaryScreen> {
  final TextEditingController _contentController = TextEditingController();
  final ImagePicker _picker = ImagePicker();
  List<String> _imagePaths = [];
  bool _isModified = false;
  
  @override
  void initState() {
    super.initState();
    if (widget.existingDiary != null) {
      _contentController.text = widget.existingDiary!.content;
      _imagePaths = List.from(widget.existingDiary!.imagePaths);
    }
    
    _contentController.addListener(() {
      if (!_isModified) {
        setState(() => _isModified = true);
      }
    });
  }
  
  @override
  void dispose() {
    _contentController.dispose();
    super.dispose();
  }
  
  bool get _isToday => Helpers.isToday(Helpers.parseDate(widget.date));
  bool get _isReadOnly => !_isToday;
  bool get _isEditing => widget.existingDiary != null;
  
  // 이미지 선택
  Future<void> _pickImage() async {
    if (_imagePaths.length >= AppConstants.maxImages) {
      _showSnackBar('이미지는 최대 ${AppConstants.maxImages}장까지 추가할 수 있습니다');
      return;
    }
    
    try {
      final XFile? image = await _picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 85,
      );
      
      if (image == null) return;
      
      // 이미지 압축 및 저장
      final compressedPath = await _compressAndSaveImage(image.path);
      
      setState(() {
        _imagePaths.add(compressedPath);
        _isModified = true;
      });
    } catch (e) {
      _showSnackBar('이미지 추가 실패: $e');
    }
  }
  
  // 이미지 압축 및 저장
  Future<String> _compressAndSaveImage(String imagePath) async {
    final dir = await getApplicationDocumentsDirectory();
    final targetPath = path.join(
      dir.path,
      'images',
      '${DateTime.now().millisecondsSinceEpoch}.jpg',
    );
    
    // images 폴더 생성
    await Directory(path.dirname(targetPath)).create(recursive: true);
    
    // 압축
    final result = await FlutterImageCompress.compressAndGetFile(
      imagePath,
      targetPath,
      quality: 85,
      minWidth: 1024,
      minHeight: 1024,
    );
    
    return result?.path ?? imagePath;
  }
  
  // _removeImage 메서드 수정

void _removeImage(int index) async {
  final path = _imagePaths[index];
  
  setState(() {
    _imagePaths.removeAt(index);
    _isModified = true;
  });
  
  // ✅ 실제 파일 삭제
  try {
    final file = File(path);
    if (await file.exists()) {
      await file.delete();
    }
  } catch (e) {
    print('파일 삭제 실패: $e');
    // 사용자에게는 알리지 않음 (UI는 이미 제거됨)
  }
}
  
  // 저장
  Future<void> _saveDiary() async {
  // ✅ 1. 키보드 먼저 내리기
  FocusScope.of(context).unfocus();
  
  final content = _contentController.text.trim();
  
  if (content.isEmpty && _imagePaths.isEmpty) {
    _showSnackBar('내용을 입력하거나 이미지를 추가해주세요');
    return;
  }
  
  try {
    if (_isEditing) {
      await ref.read(diaryProvider.notifier).updateDiary(
        diary: widget.existingDiary!,
        content: content,
        imagePaths: _imagePaths,
      );
    } else {
      await ref.read(diaryProvider.notifier).saveDiary(
        date: widget.date,
        content: content,
        imagePaths: _imagePaths,
      );
    }
    
    if (mounted) {
      await Future.delayed(const Duration(milliseconds: 200));
      Navigator.pop(context, true); // true = 저장 완료 (SnackBar 제거, 딜레이 제거)
    }
  } catch (e) {
    _showSnackBar('저장 실패: $e');
  }
}
  
  // 뒤로가기 확인
  Future<bool> _onWillPop() async {
    if (!_isModified) return true;
    
    return await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('저장하지 않고 나가시겠습니까?'),
        content: const Text('작성한 내용이 저장되지 않습니다'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('취소'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(
              foregroundColor: AppColors.error,
            ),
            child: const Text('나가기'),
          ),
        ],
      ),
    ) ?? false;
  }
  
  void _showSnackBar(String message, {bool isSuccess = false}) {
    ScaffoldMessenger.of(context).clearSnackBars();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        duration: const Duration(seconds: 1),
        behavior: SnackBarBehavior.floating,
        margin: const EdgeInsets.only(bottom: 80, left: 20, right: 20),
        backgroundColor: isSuccess ? AppColors.success : AppColors.textPrimary,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
  canPop: _isReadOnly,
  onPopInvokedWithResult: (didPop, result) async {  // ✅ WithResult 추가
    if (didPop) return;
    
    if (!_isReadOnly) {
      final canPop = await _onWillPop();
      if (canPop && context.mounted) {
        Navigator.pop(context);
      }
    }
  },
  child: GestureDetector(
    onTap: () {
      FocusScope.of(context).unfocus();
    },
    child: Scaffold(
      resizeToAvoidBottomInset: true,  // ✅ 명시적으로 추가
      appBar: AppBar(
            title: Text(_isReadOnly 
                ? '일기 보기' 
                : (_isEditing ? '일기 수정' : '일기 작성')
            ),
            leading: IconButton(
              icon: const Icon(Icons.arrow_back),
              onPressed: () async {
                if (_isReadOnly) {
                  Navigator.pop(context);
                  return;
                }
                
                final canPop = await _onWillPop();
                if (canPop && mounted) {
                  Navigator.pop(context);
                }
              },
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
                  Helpers.formatDateKorean(Helpers.parseDate(widget.date)),
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                  textAlign: TextAlign.center,
                ),
              ),
              
              // 본문
              Expanded(
  child: SingleChildScrollView(
    padding: EdgeInsets.only(
      left: 16,
      right: 16,
      top: 16,
      bottom: MediaQuery.of(context).viewInsets.bottom + 16,  // ✅ 키보드 높이 반영
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // 이미지 영역
        if (_imagePaths.isNotEmpty || !_isReadOnly) ...[
          const Text(
            '사진',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 12),
          _buildImageSection(),
          const SizedBox(height: 24),
        ],
        
        // 텍스트 입력
        const Text(
          '내용',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _contentController,
          maxLines: null,
          minLines: 8,
          maxLength: AppConstants.maxDiaryLength,
          readOnly: _isReadOnly,
          decoration: InputDecoration(
            hintText: _isReadOnly 
                ? '' 
                : '오늘 하루는 어땠나요?\n자유롭게 기록해보세요.',
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            filled: true,
            fillColor: _isReadOnly 
                ? Colors.grey[100] 
                : AppColors.cardBackground,
          ),
          style: const TextStyle(fontSize: 15, height: 1.6),
        ),
        
        // 하단 버튼을 위한 여유 공간
        if (!_isReadOnly) const SizedBox(height: 80),
      ],
    ),
  ),
),
              
              // 하단 버튼
              if (!_isReadOnly)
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
                        onPressed: _saveDiary,
                        child: Text(_isEditing ? '수정 완료' : '저장'),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
  
  // 이미지 섹션
  Widget _buildImageSection() {
    return Wrap(
      spacing: 12,
      runSpacing: 12,
      children: [
        // 기존 이미지들
        ..._imagePaths.asMap().entries.map((entry) {
          final index = entry.key;
          final imagePath = entry.value;
          
          return _buildImageTile(
            imagePath: imagePath,
            onRemove: _isReadOnly ? null : () => _removeImage(index),
          );
        }),
        
        // 추가 버튼
        if (!_isReadOnly && _imagePaths.length < AppConstants.maxImages)
          _buildAddImageButton(),
      ],
    );
  }
  
  // 이미지 타일
  Widget _buildImageTile({
    required String imagePath,
    VoidCallback? onRemove,
  }) {
    return Stack(
      children: [
        Container(
          width: 100,
          height: 100,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppColors.divider),
            image: DecorationImage(
              image: FileImage(File(imagePath)),
              fit: BoxFit.cover,
            ),
          ),
        ),
        if (onRemove != null)
          Positioned(
            top: 4,
            right: 4,
            child: GestureDetector(
              onTap: onRemove,
              child: Container(
                padding: const EdgeInsets.all(4),
                decoration: const BoxDecoration(
                  color: AppColors.error,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.close,
                  size: 16,
                  color: Colors.white,
                ),
              ),
            ),
          ),
      ],
    );
  }
  
  // 이미지 추가 버튼
  Widget _buildAddImageButton() {
    return GestureDetector(
      onTap: _pickImage,
      child: Container(
        width: 100,
        height: 100,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: AppColors.primary,
            width: 2,
            style: BorderStyle.solid,
          ),
          color: AppColors.primary.withOpacity(0.05),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.add_photo_alternate,
              color: AppColors.primary,
              size: 32,
            ),
            const SizedBox(height: 4),
            Text(
              '사진 추가',
              style: TextStyle(
                color: AppColors.primary,
                fontSize: 12,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      ),
    );
  }
}