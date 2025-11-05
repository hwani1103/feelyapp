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
  final VoidCallback? onRequestReset;
  
  const RecordTab({
    super.key, 
    this.selectedDate,
    this.onEditingStateChanged,
    this.onRequestReset,
  });
  
  @override
  ConsumerState<RecordTab> createState() => _RecordTabState();
}

class _RecordTabState extends ConsumerState<RecordTab> {
  String? selectedEmotion;
  String? selectedActivity;
  int? selectedSatisfaction;
  bool isEditing = false;
  bool _shouldReset = false;
  
  // ========== 케이스 1: 날짜 고정 ==========
  DateTime? _fixedRecordDate; // 기록 탭 진입 시점 날짜 고정

  void _notifyEditingState(bool editing) {
    widget.onEditingStateChanged?.call(editing);
  }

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
    // ✅ 케이스 1: 진입 시점 날짜 고정
    _fixedRecordDate = widget.selectedDate ?? Helpers.getRecordDate(DateTime.now());
    _loadEntry();
  }

  @override
  void didUpdateWidget(RecordTab oldWidget) {
    super.didUpdateWidget(oldWidget);
    
    if (oldWidget.onRequestReset != widget.onRequestReset && widget.onRequestReset != null) {
      _shouldReset = true;
    }
    
    if (oldWidget.selectedDate != widget.selectedDate) {
      // ✅ 케이스 1: 달력에서 선택한 날짜로 재고정
      _fixedRecordDate = widget.selectedDate ?? Helpers.getRecordDate(DateTime.now());
      _loadEntry();
    }
  }

  void _loadEntry() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final targetDate = _fixedRecordDate ?? Helpers.getRecordDate(DateTime.now());
      final dateStr = Helpers.formatDate(targetDate);
      ref.read(dailyProvider.notifier).loadEntryByDate(dateStr);
      ref.read(diaryProvider.notifier).loadDiary(dateStr);
      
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

  DateTime get _targetDate => _fixedRecordDate ?? Helpers.getRecordDate(DateTime.now());
  
  // ✅ 케이스 2: 새벽 4시 전까지는 "오늘"로 간주
  bool get _isToday {
    final now = DateTime.now();
    final recordDate = Helpers.getRecordDate(now);
    final targetDate = DateTime(_targetDate.year, _targetDate.month, _targetDate.day);
    final recordDateNormalized = DateTime(recordDate.year, recordDate.month, recordDate.day);
    return targetDate == recordDateNormalized;
  }
  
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
            
            return _buildRecordScreen(todayEntry, diaryState.value);
          },
        ),
      ),
    );
  }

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
                          canEdit: false,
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
                  _notifyEditingState(true);
                },
                child: const Text('수정하기'),
              ),
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton(
                onPressed: () async {
                  if (hasDiary) {
                    final result = await Navigator.push<bool>(
                      context,
                      MaterialPageRoute(
                        builder: (context) => DiaryViewScreen(
                          diary: diary,
                          canEdit: true,
                        ),
                      ),
                    );
                    
                    if (result == true && mounted) {
                      _loadEntry();
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('일기가 수정되었습니다'),
                          backgroundColor: AppColors.success,
                          duration: Duration(seconds: 2),
                          behavior: SnackBarBehavior.floating,
                          margin: EdgeInsets.only(bottom: 80, left: 20, right: 20),
                        ),
                      );
                    }
                  } else {
                    final result = await Navigator.push<bool>(
                      context,
                      MaterialPageRoute(
                        builder: (context) => DiaryScreen(
                          date: Helpers.formatDate(_targetDate),
                        ),
                      ),
                    );
                    
                    if (result == true && mounted) {
                      _loadEntry();
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('일기가 저장되었습니다'),
                          backgroundColor: AppColors.success,
                          duration: Duration(seconds: 2),
                          behavior: SnackBarBehavior.floating,
                          margin: EdgeInsets.only(bottom: 80, left: 20, right: 20),
                        ),
                      );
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

  Widget _buildRecordedContent(DailyEntry entry, bool hasDiary) {
    return Container(
      padding: EdgeInsets.all(_getPadding(context)),
      decoration: BoxDecoration(
        color: AppColors.cardBackground,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        children: [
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

  Widget _buildRecordScreen(DailyEntry? existingEntry, diary) {
    if (selectedSatisfaction == null && existingEntry != null) {
      selectedEmotion = existingEntry.emotionEmoji;
      selectedActivity = existingEntry.activityEmoji;
      selectedSatisfaction = existingEntry.satisfactionLevel;
    }
    
    final hasDiary = diary != null;
    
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

            _buildSectionTitle('⭐ 만족도', '필수'),
            const SizedBox(height: 12),
            _buildSatisfactionGrid(),

            const SizedBox(height: 32),

            _buildSectionTitle('🏃 행동', '선택'),
            const SizedBox(height: 12),
            _buildActivityGrid(),

            const SizedBox(height: 32),

            _buildSectionTitle('😊 감정', '선택'),
            const SizedBox(height: 12),
            _buildEmotionGrid(),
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
                        _notifyEditingState(false);
                      },
                      child: const Text('취소'),
                    ),
                  ),
                  const SizedBox(width: 12),
                ] else ...[
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () async {
                        final result = await Navigator.push<bool>(
                          context,
                          MaterialPageRoute(
                            builder: (context) => DiaryScreen(
                              date: Helpers.formatDate(_targetDate),
                              existingDiary: diary,
                            ),
                          ),
                        );
                        
                        if (result == true && mounted) {
                          _loadEntry();
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(hasDiary ? '일기가 수정되었습니다' : '일기가 저장되었습니다'),
                              backgroundColor: AppColors.success,
                              duration: const Duration(seconds: 2),
                              behavior: SnackBarBehavior.floating,
                              margin: const EdgeInsets.only(bottom: 80, left: 20, right: 20),
                            ),
                          );
                        }
                      },
                      child: Text(hasDiary ? '+ 일기 수정' : '+ 일기 작성'),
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
    child: AnimatedContainer(  // ✅ Container → AnimatedContainer
      duration: const Duration(milliseconds: 200),  // ✅ 애니메이션 속도
      curve: Curves.easeInOut,  // ✅ 부드러운 곡선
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
          AnimatedScale(  // ✅ 이모지 크기 애니메이션
            scale: isSelected ? 1.1 : 1.0,
            duration: const Duration(milliseconds: 200),
            child: Text(
              emoji,
              style: TextStyle(fontSize: _getEmojiSize(context)),
            ),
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
        await Future.delayed(const Duration(milliseconds: 200));
        
        setState(() {
          isEditing = false;
        });
        _notifyEditingState(false);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('저장 실패: $e'),
            backgroundColor: AppColors.error,
            behavior: SnackBarBehavior.floating,
            margin: const EdgeInsets.only(bottom: 80, left: 20, right: 20),
          ),
        );
      }
    }
  }
}