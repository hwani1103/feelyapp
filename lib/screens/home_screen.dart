// lib/screens/home_screen.dart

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
}