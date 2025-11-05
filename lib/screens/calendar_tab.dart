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
    final db = DatabaseService.instance;
    final entries = await db.getDailyEntriesByMonth(
      _focusedDay.year,
      _focusedDay.month,
    );
    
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

  void _goToToday() {
    setState(() {
      _focusedDay = DateTime.now();
      _selectedDay = DateTime.now();
    });
    _loadMonthData();
  }

  void _showToast(String message) {
    ScaffoldMessenger.of(context).clearSnackBars();
    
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
          Expanded(
            child: TableCalendar<DailyEntry>(
              firstDay: DateTime(2020),
              lastDay: DateTime(2030),
              focusedDay: _focusedDay,
              locale: 'ko_KR',
              selectedDayPredicate: (day) => isSameDay(_selectedDay, day),
              availableGestures: AvailableGestures.horizontalSwipe,
              
              // ========== 케이스 2, 3: 날짜 선택 로직 ==========
              onDaySelected: (selectedDay, focusedDay) {
                final now = DateTime.now();
                final recordDate = Helpers.getRecordDate(now); // 케이스 2 적용
                
                final selectedDate = DateTime(selectedDay.year, selectedDay.month, selectedDay.day);
                final todayDate = DateTime(recordDate.year, recordDate.month, recordDate.day);
                final focusedDate = DateTime(_focusedDay.year, _focusedDay.month, 1);
                final selectedMonth = DateTime(selectedDay.year, selectedDay.month, 1);
                
                // ========== 케이스 3: 회색 날짜 (이전 달만) ==========
  if (selectedMonth != focusedDate && selectedDay.isBefore(_focusedDay)) {
    _showToast('이전 달 기록은 달력을 넘겨서 확인해주세요');
    return;
  }
                
                // ========== 미래 날짜 체크 (현재 달) ==========
                if (selectedDate.isAfter(todayDate)) {
                  _showToast('미래 날짜는 선택할 수 없습니다');
                  return;
                }
                
                // ========== 과거 날짜 + 기록 없음 ==========
                final dateStr = Helpers.formatDate(selectedDay);
                final hasEntry = _entriesMap.containsKey(dateStr);
                final isToday = selectedDate == todayDate;
                
                if (!hasEntry && !isToday) {
                  _showToast('기록이 없습니다');
                  return;
                }
                
                // 오늘이거나 기록 있는 날만 이동
                widget.onDateSelected?.call(selectedDay);
              },
              
              onPageChanged: (focusedDay) {
                setState(() {
                  _focusedDay = focusedDay;
                });
                _loadMonthData();
              },
              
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
              
              rowHeight: _getCellHeight(context),
              daysOfWeekHeight: 40,
              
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

  Widget _buildDateCell(
    DateTime day, {
    bool isToday = false,
    bool isSelected = false,
    bool isOutside = false,
  }) {
    final dateStr = Helpers.formatDate(day);
    final entry = _entriesMap[dateStr];
    final hasDiary = _diaryDates.contains(dateStr);
    
    // ========== 케이스 2: 미래 날짜 체크 (새벽 4시 고려) ==========
    final now = DateTime.now();
    final recordDate = Helpers.getRecordDate(now);
    final todayDate = DateTime(recordDate.year, recordDate.month, recordDate.day);
    final cellDate = DateTime(day.year, day.month, day.day);
    final isFuture = cellDate.isAfter(todayDate);
    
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
          
          // 이모지들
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
            
            // 둘째 줄: 만족도 / 일기
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  AppConstants.getSatisfactionEmoji(entry.satisfactionLevel),
                  style: TextStyle(fontSize: _getEmojiFontSize(context)),
                ),
                
                const SizedBox(width: 3),
                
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
}