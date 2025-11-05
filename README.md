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
}// lib/models/diary_entry.dart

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
}// lib/providers/daily_provider.dart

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

/// 특정 날짜 일일 기록 조회 Provider
final dailyByDateProvider = FutureProvider.family<DailyEntry?, String>((ref, date) async {
  final db = DatabaseService.instance;
  return await db.getDailyEntryByDate(date);
});

/// 월별 일일 기록 목록 Provider
final dailiesOfMonthProvider = FutureProvider.family<List<DailyEntry>, DateTime>((ref, date) async {
  final db = DatabaseService.instance;
  return await db.getDailyEntriesByMonth(date.year, date.month);
});// lib/providers/diary_provider.dart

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

/// 특정 날짜 일기 조회 Provider
final diaryByDateProvider = FutureProvider.family<DiaryEntry?, String>((ref, date) async {
  final db = DatabaseService.instance;
  return await db.getDiaryByDate(date);
});// lib/screens/calendar_tab.dart

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:table_calendar/table_calendar.dart';
import '../utils/colors.dart';
import '../utils/helpers.dart';
import '../utils/constants.dart';
import '../providers/daily_provider.dart';
import '../models/daily_entry.dart';
import '../services/database_service.dart';

class CalendarTab extends ConsumerStatefulWidget {
  final Function(DateTime)? onDateSelected;
  
  const CalendarTab({super.key, this.onDateSelected});

  @override
  ConsumerState<CalendarTab> createState() => _CalendarTabState();
}

class _CalendarTabState extends ConsumerState<CalendarTab> {
  DateTime _focusedDay = DateTime.now();
  DateTime? _selectedDay;
  Map<String, DailyEntry> _entriesMap = {};
  Set<String> _diaryDates = {};

  // 반응형 헬퍼
  double _getCellHeight(BuildContext context) {
    final height = MediaQuery.of(context).size.height;
    if (height < 700) return 70;
    if (height > 800) return 90;
    return 80;
  }

  double _getDateFontSize(BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    if (width < 360) return 14;
    if (width > 420) return 18;
    return 16;
  }

  double _getEmojiFontSize(BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    if (width < 360) return 12;
    if (width > 420) return 16;
    return 14;
  }

  @override
  void initState() {
    super.initState();
    _loadMonthData();
  }

  Future<void> _loadMonthData() async {
    // ✅ DB에서 직접 가져오기 (Provider 캐시 무시)
    final db = DatabaseService.instance;
    final entries = await db.getDailyEntriesByMonth(
      _focusedDay.year,
      _focusedDay.month,
    );
    
    // 일기 날짜 로드
    final diaryDates = await db.getDiaryDatesOfMonth(
      _focusedDay.year,
      _focusedDay.month,
    );
    
    if (mounted) {
      setState(() {
        _entriesMap = {
          for (var entry in entries) entry.date: entry
        };
        _diaryDates = diaryDates;
      });
    }
  }

  // 오늘로 이동
  void _goToToday() {
    setState(() {
      _focusedDay = DateTime.now();
      _selectedDay = DateTime.now();
    });
    _loadMonthData();
  }

  void _showToast(String message) {
    // 기존 SnackBar 즉시 제거
    ScaffoldMessenger.of(context).clearSnackBars();
    
    // 새 SnackBar 표시
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        duration: const Duration(seconds: 1),
        behavior: SnackBarBehavior.floating,
        margin: const EdgeInsets.only(bottom: 80, left: 20, right: 20),
        backgroundColor: AppColors.textPrimary,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // ✅ 탭이 보일 때마다 데이터 새로고침
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadMonthData();
    });
    
    return Scaffold(
      appBar: AppBar(
        title: const Text('Feely'),
        actions: [
          TextButton.icon(
            onPressed: _goToToday,
            icon: const Icon(Icons.today, size: 18),
            label: const Text('오늘', style: TextStyle(fontSize: 14)),
            style: TextButton.styleFrom(
              foregroundColor: AppColors.primary,
              padding: const EdgeInsets.symmetric(horizontal: 12),
            ),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: Column(
        children: [
          // 달력 (확장됨)
          Expanded(
            child: TableCalendar<DailyEntry>(
              firstDay: DateTime(2020),
              lastDay: DateTime(2030),
              focusedDay: _focusedDay,
              locale: 'ko_KR',
              selectedDayPredicate: (day) => isSameDay(_selectedDay, day),
              availableGestures: AvailableGestures.horizontalSwipe,
              
              // 날짜 선택 - 미래 날짜 방지 + 기록 없음 알림 ✅
              onDaySelected: (selectedDay, focusedDay) {
                // 미래 날짜
                if (selectedDay.isAfter(DateTime.now())) {
                  _showToast('미래 날짜는 선택할 수 없습니다');
                  return;
                }
                
                // 과거 날짜 + 기록 없음
                final dateStr = Helpers.formatDate(selectedDay);
                final hasEntry = _entriesMap.containsKey(dateStr);
                final isToday = Helpers.isToday(selectedDay);
                
                if (!hasEntry && !isToday) {
                  _showToast('기록이 없습니다');
                  return; // 이동하지 않음
                }
                
                // 오늘이거나 기록 있는 날만 기록 탭으로 이동
                widget.onDateSelected?.call(selectedDay);
              },
              
              // 월 변경
              onPageChanged: (focusedDay) {
                setState(() {
                  _focusedDay = focusedDay;
                });
                _loadMonthData();
              },
              
              // 날짜 셀 빌더
              calendarBuilders: CalendarBuilders(
                defaultBuilder: (context, day, focusedDay) {
                  return _buildDateCell(day);
                },
                todayBuilder: (context, day, focusedDay) {
                  return _buildDateCell(day, isToday: true);
                },
                selectedBuilder: (context, day, focusedDay) {
                  return _buildDateCell(day, isSelected: true);
                },
                outsideBuilder: (context, day, focusedDay) {
                  return _buildDateCell(day, isOutside: true);
                },
              ),
              
              // 높이 조정
              rowHeight: _getCellHeight(context),
              daysOfWeekHeight: 40,
              
              // 스타일
              calendarStyle: CalendarStyle(
                cellMargin: const EdgeInsets.all(0),
                cellPadding: const EdgeInsets.all(0),
                todayDecoration: const BoxDecoration(),
                selectedDecoration: const BoxDecoration(),
                defaultDecoration: const BoxDecoration(),
                weekendDecoration: const BoxDecoration(),
                outsideDecoration: const BoxDecoration(),
              ),
              
              headerStyle: HeaderStyle(
                formatButtonVisible: false,
                titleCentered: true,
                titleTextStyle: TextStyle(
                  fontSize: _getDateFontSize(context) + 2,
                  fontWeight: FontWeight.bold,
                ),
                leftChevronIcon: const Icon(Icons.chevron_left, size: 28),
                rightChevronIcon: const Icon(Icons.chevron_right, size: 28),
              ),
              
              daysOfWeekStyle: DaysOfWeekStyle(
                weekdayStyle: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: _getDateFontSize(context) - 2,
                ),
                weekendStyle: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: _getDateFontSize(context) - 2,
                  color: AppColors.error,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // 날짜 셀 빌더
  Widget _buildDateCell(
    DateTime day, {
    bool isToday = false,
    bool isSelected = false,
    bool isOutside = false,
  }) {
    final dateStr = Helpers.formatDate(day);
    final entry = _entriesMap[dateStr];
    final hasDiary = _diaryDates.contains(dateStr);
    final isFuture = day.isAfter(DateTime.now());
    
    return Container(
      width: double.infinity,
      height: double.infinity,
      decoration: BoxDecoration(
        color: isOutside 
            ? Colors.transparent
            : (isSelected 
                ? AppColors.primary.withAlpha((0.2 * 255).round())
                : Colors.white),
        border: Border.all(
          color: isToday 
              ? AppColors.primary 
              : (isOutside ? Colors.transparent : Colors.black12),
          width: isToday ? 2 : 0.5,
        ),
      ),
      padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 2),
      child: Column(
        children: [
          // 날짜 숫자
          Text(
            '${day.day}',
            style: TextStyle(
              fontSize: _getDateFontSize(context),
              fontWeight: isToday ? FontWeight.bold : FontWeight.normal,
              color: isOutside 
                  ? AppColors.textHint
                  : (isFuture
                      ? AppColors.textHint
                      : (day.weekday == DateTime.sunday
                          ? AppColors.error
                          : AppColors.textPrimary)),
            ),
          ),
          
          const SizedBox(height: 4),
          
          // 이모지들 (4개: 감정 / 행동 / 만족도 / 일기)
          if (entry != null && !isOutside) ...[
            // 첫 줄: 감정 / 행동
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (entry.emotionEmoji != null)
                  Text(
                    entry.emotionEmoji!, 
                    style: TextStyle(fontSize: _getEmojiFontSize(context)),
                  ),
                if (entry.emotionEmoji != null && entry.activityEmoji != null)
                  const SizedBox(width: 3),
                if (entry.activityEmoji != null)
                  Text(
                    entry.activityEmoji!, 
                    style: TextStyle(fontSize: _getEmojiFontSize(context)),
                  ),
              ],
            ),
            
            const SizedBox(height: 2),
            
            // 둘째 줄: 만족도 / 일기 이모지
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // 만족도
                Text(
                  AppConstants.getSatisfactionEmoji(entry.satisfactionLevel),
                  style: TextStyle(fontSize: _getEmojiFontSize(context)),
                ),
                
                const SizedBox(width: 3),
                
                // 일기 이모지 ✅
                Text(
                  hasDiary 
                      ? AppConstants.diaryExistsEmoji 
                      : AppConstants.diaryEmptyEmoji,
                  style: TextStyle(fontSize: _getEmojiFontSize(context)),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}// lib/screens/diary_screen.dart

import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'package:fluttertoast/fluttertoast.dart';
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
      _showToast('이미지는 최대 ${AppConstants.maxImages}장까지 추가할 수 있습니다');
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
      _showToast('이미지 추가 실패: $e');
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
  
  // 이미지 삭제
  void _removeImage(int index) {
    setState(() {
      _imagePaths.removeAt(index);
      _isModified = true;
    });
  }
  
  // 저장
  Future<void> _saveDiary() async {
    final content = _contentController.text.trim();
    
    if (content.isEmpty && _imagePaths.isEmpty) {
      _showToast('내용을 입력하거나 이미지를 추가해주세요');
      return;
    }
    
    try {
      if (_isEditing) {
        await ref.read(diaryProvider.notifier).updateDiary(
          diary: widget.existingDiary!,
          content: content,
          imagePaths: _imagePaths,
        );
        _showToast('일기가 수정되었습니다');
      } else {
        await ref.read(diaryProvider.notifier).saveDiary(
          date: widget.date,
          content: content,
          imagePaths: _imagePaths,
        );
        _showToast('일기가 저장되었습니다');
      }
      
      if (mounted) {
        Navigator.pop(context, true); // true = 저장 완료
      }
    } catch (e) {
      _showToast('저장 실패: $e');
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
  
  void _showToast(String message) {
    Fluttertoast.showToast(
      msg: message,
      toastLength: Toast.LENGTH_SHORT,
      gravity: ToastGravity.BOTTOM,
      backgroundColor: AppColors.textPrimary,
      textColor: Colors.white,
      fontSize: 14,
    );
  }

  @override
  Widget build(BuildContext context) {
    return WillPopScope(
      onWillPop: _isReadOnly ? null : _onWillPop,
      child: GestureDetector(
        onTap: () {
          // 빈 공간 탭 시 키보드 숨기기
          FocusScope.of(context).unfocus();
        },
        child: Scaffold(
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
                  padding: const EdgeInsets.all(16),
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
}// lib/screens/diary_view_screen.dart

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
}// lib/screens/home_screen.dart

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../utils/colors.dart';
import '../utils/helpers.dart';
import '../services/database_service.dart';
import 'record_tab.dart';
import 'calendar_tab.dart';
import 'settings_tab.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  int _currentIndex = 0;
  DateTime? _selectedDate;
  bool _isInitialized = false;
  bool _isEditingRecord = false; // 기록 수정 중 여부
  int _resetTrigger = 0; // ✅ 리셋 트리거

  @override
  void initState() {
    super.initState();
    _checkTodayRecordAndSetTab();
  }
  
  /// 앱 진입 시 오늘 기록 확인 ✅
  Future<void> _checkTodayRecordAndSetTab() async {
    final today = Helpers.formatDate(DateTime.now());
    final db = DatabaseService.instance;
    final todayEntry = await db.getDailyEntryByDate(today);
    
    setState(() {
      // 기록 없음 → 기록 탭(0)
      // 기록 있음 → 달력 탭(1)
      _currentIndex = todayEntry == null ? 0 : 1;
      _isInitialized = true;
    });
  }
  
  // 달력에서 날짜 선택 시 호출
  void _onDateSelected(DateTime date) {
    setState(() {
      _selectedDate = date;
      _currentIndex = 0; // 기록 탭으로 자동 이동
    });
  }
  
  void _onTabChanged(int index) async {
    // 수정 중이면 경고
    if (_isEditingRecord && index != 0) {
      final shouldChange = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('수정 중인 내용이 있습니다'),
          content: const Text('수정사항은 저장되지 않습니다.\n다른 탭으로 이동하시겠습니까?'),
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
              child: const Text('이동'),
            ),
          ],
        ),
      );
      
      if (shouldChange != true) return;
      
      // ✅ 리셋 트리거 증가
      setState(() {
        _isEditingRecord = false;
        _resetTrigger++; // 이 값이 변경되면 RecordTab이 리셋됨
      });
    }
    
    setState(() {
      _currentIndex = index;
      if (index != 0) {
        _selectedDate = null;
      }
    });
  }


  @override
  Widget build(BuildContext context) {
    if (!_isInitialized) {
      return const Scaffold(
        body: Center(
          child: CircularProgressIndicator(),
        ),
      );
    }
    
    return Scaffold(
      body: IndexedStack(
        index: _currentIndex,
        children: [
          RecordTab(
            key: ValueKey('record_$_resetTrigger'), // ✅ 리셋 트리거 포함
            selectedDate: _selectedDate,
            onEditingStateChanged: (isEditing) {
              setState(() {
                _isEditingRecord = isEditing;
              });
            },
            onRequestReset: _resetTrigger > 0 ? () {} : null, // ✅ 리셋 콜백
          ),
          CalendarTab(onDateSelected: _onDateSelected),
          const SettingsTab(),
        ],
      ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentIndex,
        onTap: _onTabChanged,
        type: BottomNavigationBarType.fixed,
        backgroundColor: AppColors.cardBackground,
        selectedItemColor: AppColors.primary,
        unselectedItemColor: AppColors.textSecondary,
        selectedFontSize: 12,
        unselectedFontSize: 12,
        elevation: 8,
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.edit_note),
            label: '기록',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.calendar_month),
            label: '달력',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.settings),
            label: '설정',
          ),
        ],
      ),
    );
  }
}// lib/screens/record_tab.dart

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../utils/colors.dart';
import '../utils/constants.dart';
import '../utils/helpers.dart';
import '../providers/daily_provider.dart';
import '../providers/diary_provider.dart';
import '../models/daily_entry.dart';
import 'diary_screen.dart';
import 'diary_view_screen.dart';

class RecordTab extends ConsumerStatefulWidget {
  final DateTime? selectedDate;
  final Function(bool)? onEditingStateChanged;
  final VoidCallback? onRequestReset; // ✅ 새로 추가: 리셋 요청 시 호출
  
  const RecordTab({
    super.key, 
    this.selectedDate,
    this.onEditingStateChanged,
    this.onRequestReset, // ✅ 추가
  });
  @override
  ConsumerState<RecordTab> createState() => _RecordTabState();
}

class _RecordTabState extends ConsumerState<RecordTab> {
  String? selectedEmotion;
  String? selectedActivity;
  int? selectedSatisfaction;
  bool isEditing = false;
  bool _shouldReset = false; // ✅ 리셋 플래그

  // 수정 상태 변경 시 부모에게 알림
  void _notifyEditingState(bool editing) {
    widget.onEditingStateChanged?.call(editing);
  }

  // ===== 반응형 헬퍼 =====
  int _getEmotionGridCount(BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    if (width < 360) return 4;
    if (width > 420) return 5;
    return 5;
  }

  int _getActivityGridCount(BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    if (width < 360) return 2;
    if (width > 420) return 3;
    return 3;
  }

  double _getEmojiSize(BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    if (width < 360) return 28;
    if (width > 420) return 36;
    return 32;
  }

  double _getPadding(BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    if (width < 360) return 16;
    if (width > 420) return 28;
    return 24;
  }

  double _getGridSpacing(BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    if (width < 360) return 8;
    if (width > 420) return 16;
    return 12;
  }

  @override
  void initState() {
    super.initState();
    _loadEntry();
  }

   @override
  void didUpdateWidget(RecordTab oldWidget) {
    super.didUpdateWidget(oldWidget);
    
    // ✅ 리셋 요청 콜백이 변경되면 리셋 실행
    if (oldWidget.onRequestReset != widget.onRequestReset && widget.onRequestReset != null) {
      _shouldReset = true;
    }
    
    if (oldWidget.selectedDate != widget.selectedDate) {
      _loadEntry();
    }
  }

  void _loadEntry() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final targetDate = widget.selectedDate ?? DateTime.now();
      final dateStr = Helpers.formatDate(targetDate);
      ref.read(dailyProvider.notifier).loadEntryByDate(dateStr);
      ref.read(diaryProvider.notifier).loadDiary(dateStr);
      
      // ✅ 리셋 플래그가 있으면 수정 모드 취소
      if (_shouldReset && mounted) {
        setState(() {
          isEditing = false;
          selectedEmotion = null;
          selectedActivity = null;
          selectedSatisfaction = null;
          _shouldReset = false;
        });
        _notifyEditingState(false);
      }
    });
  }

  DateTime get _targetDate => widget.selectedDate ?? DateTime.now();
  bool get _isToday => Helpers.isToday(_targetDate);
  bool get _isPast => _targetDate.isBefore(DateTime.now()) && !_isToday;

  @override
  Widget build(BuildContext context) {
    final dailyState = ref.watch(dailyProvider);
    final diaryState = ref.watch(diaryProvider);
    
    return Scaffold(
      body: SafeArea(
        child: dailyState.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (error, stack) => Center(child: Text('에러: $error')),
          data: (todayEntry) {
            if (_isPast) {
              return _buildReadOnlyView(todayEntry, diaryState.value);
            }
            
            if (todayEntry != null && !isEditing) {
              return _buildAlreadyRecorded(todayEntry, diaryState.value);
            }
            
            return _buildRecordScreen(todayEntry);
          },
        ),
      ),
    );
  }

  // ========== 읽기 전용 뷰 (과거 날짜) ==========
  Widget _buildReadOnlyView(DailyEntry? entry, diary) {
    if (entry == null) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.event_busy, size: 80, color: AppColors.textHint),
            const SizedBox(height: 16),
            Text(
              '${Helpers.formatDateKorean(_targetDate)}\n기록이 없습니다',
              textAlign: TextAlign.center,
              style: const TextStyle(color: AppColors.textSecondary),
            ),
          ],
        ),
      );
    }

    final hasDiary = diary != null;

    return SingleChildScrollView(
      child: Padding(
        padding: EdgeInsets.all(_getPadding(context)),
        child: Column(
          children: [
            Text(
              Helpers.formatDateKorean(_targetDate),
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 32),
            
            _buildRecordedContent(entry, hasDiary),
            
            const SizedBox(height: 24),
            
            // 일기 보기 버튼 (과거)
            if (hasDiary)
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => DiaryViewScreen(
                          diary: diary,
                          canEdit: false, // 과거는 수정 불가
                        ),
                      ),
                    );
                  },
                  child: const Text('일기 보기'),
                ),
              ),
          ],
        ),
      ),
    );
  }

  // ========== 이미 기록된 상태 (오늘) ==========
  Widget _buildAlreadyRecorded(DailyEntry entry, diary) {
    final hasDiary = diary != null;
    
    return Center(
      child: Padding(
        padding: EdgeInsets.all(_getPadding(context)),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                color: AppColors.success.withAlpha((0.1 * 255).round()),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.check_circle,
                size: 50,
                color: AppColors.success,
              ),
            ),
            
            const SizedBox(height: 16),
            
            Text(
              '오늘의 기록이 완료되었어요',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            
            const SizedBox(height: 32),
            
            _buildRecordedContent(entry, hasDiary),
            
            const SizedBox(height: 32),
            
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () {
                  setState(() {
                    isEditing = true;
                    selectedEmotion = entry.emotionEmoji;
                    selectedActivity = entry.activityEmoji;
                    selectedSatisfaction = entry.satisfactionLevel;
                  });
                  _notifyEditingState(true); // 수정 시작
                },
                child: const Text('수정하기'),
              ),
            ),
            
            const SizedBox(height: 12),
            
            // 일기 보기 / 일기 작성 버튼
            SizedBox(
              width: double.infinity,
              child: OutlinedButton(
                onPressed: () async {
                  if (hasDiary) {
                    // 일기 있음 → 보기 화면
                    final result = await Navigator.push<bool>(
                      context,
                      MaterialPageRoute(
                        builder: (context) => DiaryViewScreen(
                          diary: diary,
                          canEdit: true, // 오늘은 수정 가능
                        ),
                      ),
                    );
                    
                    if (result == true) {
                      _loadEntry();
                    }
                  } else {
                    // 일기 없음 → 작성 화면
                    final result = await Navigator.push<bool>(
                      context,
                      MaterialPageRoute(
                        builder: (context) => DiaryScreen(
                          date: Helpers.formatDate(_targetDate),
                        ),
                      ),
                    );
                    
                    if (result == true) {
                      _loadEntry();
                    }
                  }
                },
                child: Text(hasDiary ? '일기 보기' : '일기 작성'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // 기록된 내용 위젯 (4개 이모지 표시)
  Widget _buildRecordedContent(DailyEntry entry, bool hasDiary) {
    return Container(
      padding: EdgeInsets.all(_getPadding(context)),
      decoration: BoxDecoration(
        color: AppColors.cardBackground,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        children: [
          // 감정 / 행동 / 만족도 / 일기여부 (4개)
          Wrap(
            spacing: 16,
            runSpacing: 16,
            alignment: WrapAlignment.center,
            children: [
              if (entry.emotionEmoji != null)
                _buildEmojiInfo(
                  entry.emotionEmoji!,
                  AppConstants.emotions
                      .firstWhere((e) => e['emoji'] == entry.emotionEmoji)['label']!,
                ),
              
              if (entry.activityEmoji != null)
                _buildEmojiInfo(
                  entry.activityEmoji!,
                  AppConstants.activities
                      .firstWhere((e) => e['emoji'] == entry.activityEmoji)['label']!,
                ),
              
              _buildEmojiInfo(
                AppConstants.getSatisfactionEmoji(entry.satisfactionLevel),
                AppConstants.getSatisfactionLabel(entry.satisfactionLevel),
              ),
              
              _buildEmojiInfo(
                hasDiary ? AppConstants.diaryExistsEmoji : AppConstants.diaryEmptyEmoji,
                hasDiary ? '일기 있음' : '일기 없음',
              ),
            ],
          ),
        ],
      ),
    );
  }
  
  // 이모지 정보 위젯
  Widget _buildEmojiInfo(String emoji, String label) {
    return Column(
      children: [
        Text(
          emoji,
          style: TextStyle(fontSize: _getEmojiSize(context) * 1.5),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: Theme.of(context).textTheme.bodyMedium,
        ),
      ],
    );
  }

  // ========== 기록 화면 ==========
  Widget _buildRecordScreen(DailyEntry? existingEntry) {
    if (selectedSatisfaction == null && existingEntry != null) {
      selectedEmotion = existingEntry.emotionEmoji;
      selectedActivity = existingEntry.activityEmoji;
      selectedSatisfaction = existingEntry.satisfactionLevel;
    }
    
    return SingleChildScrollView(
      child: Padding(
        padding: EdgeInsets.all(_getPadding(context)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Column(
                children: [
                  Text(
                    Helpers.formatDateKorean(_targetDate),
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    isEditing ? '기분을 수정해볼까요?' : AppConstants.getTimeGreeting(),
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
            
            const SizedBox(height: 32),
            
            _buildSectionTitle('😊 감정', '선택'),
            const SizedBox(height: 12),
            _buildEmotionGrid(),
            
            const SizedBox(height: 32),
            
            _buildSectionTitle('🏃 행동', '선택'),
            const SizedBox(height: 12),
            _buildActivityGrid(),
            
            const SizedBox(height: 32),
            
            _buildSectionTitle('⭐ 만족도', '필수'),
            const SizedBox(height: 12),
            _buildSatisfactionGrid(),
            
            const SizedBox(height: 40),
            
            Row(
              children: [
                if (isEditing) ...[
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () {
                        setState(() {
                          isEditing = false;
                          selectedEmotion = null;
                          selectedActivity = null;
                          selectedSatisfaction = null;
                        });
                        _notifyEditingState(false); // 취소
                      },
                      child: const Text('취소'),
                    ),
                  ),
                  const SizedBox(width: 12),
                ] else ...[
                  Expanded(
                    child: OutlinedButton(
                      onPressed: selectedSatisfaction == null ? null : () async {
                        // 먼저 일일 기록 저장
                        await _saveEntry();
                        
                        // 일기 작성 화면으로 이동
                        if (mounted) {
                          final result = await Navigator.push<bool>(
                            context,
                            MaterialPageRoute(
                              builder: (context) => DiaryScreen(
                                date: Helpers.formatDate(_targetDate),
                              ),
                            ),
                          );
                          
                          if (result == true) {
                            _loadEntry();
                          }
                        }
                      },
                      child: const Text('+ 일기 추가'),
                    ),
                  ),
                  const SizedBox(width: 12),
                ],
                Expanded(
                  child: ElevatedButton(
                    onPressed: selectedSatisfaction == null ? null : _saveEntry,
                    child: const Text('저장'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionTitle(String title, String badge) {
    return Row(
      children: [
        Text(
          title,
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(width: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
          decoration: BoxDecoration(
            color: badge == '필수' ? AppColors.primary : AppColors.textHint,
            borderRadius: BorderRadius.circular(4),
          ),
          child: Text(
            badge,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 10,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildEmotionGrid() {
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: _getEmotionGridCount(context),
        mainAxisSpacing: _getGridSpacing(context),
        crossAxisSpacing: _getGridSpacing(context),
        childAspectRatio: 0.9,
      ),
      itemCount: AppConstants.emotions.length,
      itemBuilder: (context, index) {
        final emotion = AppConstants.emotions[index];
        final isSelected = selectedEmotion == emotion['emoji'];
        
        return _buildEmojiTile(
          emoji: emotion['emoji']!,
          label: emotion['label']!,
          isSelected: isSelected,
          onTap: () {
            setState(() {
              selectedEmotion = isSelected ? null : emotion['emoji'];
            });
          },
        );
      },
    );
  }

  Widget _buildActivityGrid() {
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: _getActivityGridCount(context),
        mainAxisSpacing: _getGridSpacing(context),
        crossAxisSpacing: _getGridSpacing(context),
        childAspectRatio: 1.1,
      ),
      itemCount: AppConstants.activities.length,
      itemBuilder: (context, index) {
        final activity = AppConstants.activities[index];
        final isSelected = selectedActivity == activity['emoji'];
        
        return _buildEmojiTile(
          emoji: activity['emoji']!,
          label: activity['label']!,
          isSelected: isSelected,
          onTap: () {
            setState(() {
              selectedActivity = isSelected ? null : activity['emoji'];
            });
          },
        );
      },
    );
  }

  Widget _buildSatisfactionGrid() {
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: _getEmotionGridCount(context),
        mainAxisSpacing: _getGridSpacing(context),
        crossAxisSpacing: _getGridSpacing(context),
        childAspectRatio: 0.9,
      ),
      itemCount: AppConstants.satisfactions.length,
      itemBuilder: (context, index) {
        final satisfaction = AppConstants.satisfactions[index];
        final level = satisfaction['level'] as int;
        final isSelected = selectedSatisfaction == level;
        
        return _buildEmojiTile(
          emoji: satisfaction['emoji'] as String,
          label: satisfaction['label'] as String,
          isSelected: isSelected,
          onTap: () {
            setState(() {
              selectedSatisfaction = isSelected ? null : level;
            });
          },
        );
      },
    );
  }

  Widget _buildEmojiTile({
    required String emoji,
    required String label,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          color: isSelected 
              ? AppColors.primary.withAlpha((0.1 * 255).round())
              : AppColors.cardBackground,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected ? AppColors.primary : Colors.transparent,
            width: 2,
          ),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              emoji,
              style: TextStyle(fontSize: _getEmojiSize(context)),
            ),
            const SizedBox(height: 4),
            Text(
              label,
              style: TextStyle(
                fontSize: 11,
                color: isSelected ? AppColors.primary : AppColors.textSecondary,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
              ),
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _saveEntry() async {
    if (selectedSatisfaction == null) return;
    
    try {
      HapticFeedback.mediumImpact();
      
      if (isEditing) {
        await ref.read(dailyProvider.notifier).updateEntry(
          emotionEmoji: selectedEmotion,
          activityEmoji: selectedActivity,
          satisfactionLevel: selectedSatisfaction!,
        );
      } else {
        await ref.read(dailyProvider.notifier).saveEntry(
          emotionEmoji: selectedEmotion,
          activityEmoji: selectedActivity,
          satisfactionLevel: selectedSatisfaction!,
        );
      }
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(isEditing ? '기록이 수정되었습니다' : '기록이 저장되었습니다'),
            backgroundColor: AppColors.success,
            duration: const Duration(seconds: 1),
          ),
        );
        
        setState(() {
          isEditing = false;
        });
        _notifyEditingState(false); // 저장 완료
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('저장 실패: $e'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    }
  }
}// lib/screens/settings_tab.dart

import 'package:flutter/material.dart';
import 'package:flutter/services.dart'; // ✅ 추가
import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import '../utils/colors.dart';
import '../services/database_service.dart';

class SettingsTab extends StatelessWidget {
  const SettingsTab({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('설정'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // 데이터 관리
          _buildSection(
            context,
            title: '데이터 관리',
            children: [
              _buildTile(
                icon: Icons.warning_amber,
                title: '백업 기능 준비 중',
                subtitle: '앱 삭제 시 데이터가 손실됩니다',
                iconColor: AppColors.warning,
              ),
              // DB 초기화 버튼
              _buildTile(
                icon: Icons.delete_forever,
                title: 'DB 초기화 (테스트용)',
                subtitle: '모든 기록이 삭제되고 앱이 종료됩니다',
                iconColor: AppColors.error,
                onTap: () async {
                  // 확인 다이얼로그
                  final shouldDelete = await showDialog<bool>(
                    context: context,
                    builder: (context) => AlertDialog(
                      title: const Text('DB 초기화'),
                      content: const Text(
                        '모든 기록이 영구적으로 삭제됩니다.\n'
                        '앱이 종료되며 다시 실행해야 합니다.\n'
                        '계속하시겠습니까?'
                      ),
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
                          child: const Text('삭제'),
                        ),
                      ],
                    ),
                  );

                  if (shouldDelete == true) {
                    try {
                      // DB 파일 삭제
                      final dbPath = await getDatabasesPath();
                      final path = join(dbPath, 'feely.db');
                      await deleteDatabase(path);
                      
                      // ✅ 앱 강제 종료
                      SystemChannels.platform.invokeMethod('SystemNavigator.pop');
                    } catch (e) {
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text('삭제 실패: $e'),
                            backgroundColor: AppColors.error,
                          ),
                        );
                      }
                    }
                  }
                },
              ),
            ],
          ),
          
          const SizedBox(height: 24),
          
          // 앱 정보
          _buildSection(
            context,
            title: '앱 정보',
            children: [
              _buildTile(
                icon: Icons.info_outline,
                title: '버전',
                subtitle: '1.0.0',
              ),
              _buildTile(
                icon: Icons.description_outlined,
                title: '개인정보처리방침',
                onTap: () {
                  // TODO: 개인정보처리방침
                },
              ),
            ],
          ),
        ],
      ),
    );
  }
  
  Widget _buildSection(
    BuildContext context, {
    required String title,
    required List<Widget> children,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Text(
            title,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.bold,
              color: AppColors.textSecondary,
            ),
          ),
        ),
        Card(
          child: Column(children: children),
        ),
      ],
    );
  }
  
  Widget _buildTile({
    required IconData icon,
    required String title,
    String? subtitle,
    Color? iconColor,
    VoidCallback? onTap,
  }) {
    return ListTile(
      leading: Icon(icon, color: iconColor ?? AppColors.primary),
      title: Text(title),
      subtitle: subtitle != null ? Text(subtitle) : null,
      trailing: onTap != null ? const Icon(Icons.chevron_right) : null,
      onTap: onTap,
    );
  }
}// lib/utils/colors.dart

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
}// lib/utils/constants.dart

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
}// lib/utils/helpers.dart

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
}// lib/main.dart

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_localizations/flutter_localizations.dart';  // ← 추가
import 'package:intl/date_symbol_data_local.dart';  // ← 추가
import 'screens/home_screen.dart';
import 'utils/colors.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('ko_KR', null);  // ← 추가
  
  runApp(
    const ProviderScope(
      child: MyApp(),
    ),
  );
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Feely',
      debugShowCheckedModeBanner: false,
      // ===== 여기 추가 =====
  locale: const Locale('ko', 'KR'),
  localizationsDelegates: const [
    GlobalMaterialLocalizations.delegate,
    GlobalWidgetsLocalizations.delegate,
    GlobalCupertinoLocalizations.delegate,
  ],
  supportedLocales: const [
    Locale('ko', 'KR'),
  ],
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: AppColors.primary,
          brightness: Brightness.light,
        ),
        scaffoldBackgroundColor: AppColors.background,
        useMaterial3: true,
        
        // 앱바 테마
        appBarTheme: const AppBarTheme(
          backgroundColor: Colors.transparent,
          elevation: 0,
          centerTitle: true,
          iconTheme: IconThemeData(color: AppColors.textPrimary),
          titleTextStyle: TextStyle(
            color: AppColors.textPrimary,
            fontSize: 18,
            fontWeight: FontWeight.w600,
          ),
        ),
        
        // 카드 테마
        cardTheme: CardThemeData(
          color: AppColors.cardBackground,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
        
        // 버튼 테마
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.primary,
            foregroundColor: Colors.white,
            elevation: 0,
            padding: const EdgeInsets.symmetric(
              horizontal: 32,
              vertical: 16,
            ),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            textStyle: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        
        outlinedButtonTheme: OutlinedButtonThemeData(
          style: OutlinedButton.styleFrom(
            foregroundColor: AppColors.primary,
            padding: const EdgeInsets.symmetric(
              horizontal: 32,
              vertical: 16,
            ),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            side: const BorderSide(
              color: AppColors.primary,
              width: 1.5,
            ),
            textStyle: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        
        // 입력 필드 테마
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: AppColors.cardBackground,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide.none,
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide.none,
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(
              color: AppColors.primary,
              width: 2,
            ),
          ),
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 16,
          ),
        ),
      ),
      home: const HomeScreen(),
    );
  }
}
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