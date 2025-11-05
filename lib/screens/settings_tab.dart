// lib/screens/settings_tab.dart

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
              // _buildTile(
              //   icon: Icons.delete_forever,
              //   title: 'DB 초기화 (테스트용)',
              //   subtitle: '모든 기록이 삭제되고 앱이 종료됩니다',
              //   iconColor: AppColors.error,
              //   onTap: () async {
              //     // 확인 다이얼로그
              //     final shouldDelete = await showDialog<bool>(
              //       context: context,
              //       builder: (context) => AlertDialog(
              //         title: const Text('DB 초기화'),
              //         content: const Text(
              //           '모든 기록이 영구적으로 삭제됩니다.\n'
              //           '앱이 종료되며 다시 실행해야 합니다.\n'
              //           '계속하시겠습니까?'
              //         ),
              //         actions: [
              //           TextButton(
              //             onPressed: () => Navigator.pop(context, false),
              //             child: const Text('취소'),
              //           ),
              //           TextButton(
              //             onPressed: () => Navigator.pop(context, true),
              //             style: TextButton.styleFrom(
              //               foregroundColor: AppColors.error,
              //             ),
              //             child: const Text('삭제'),
              //           ),
              //         ],
              //       ),
              //     );

              //     if (shouldDelete == true) {
              //       try {
              //         // DB 파일 삭제
              //         final dbPath = await getDatabasesPath();
              //         final path = join(dbPath, 'feely.db');
              //         await deleteDatabase(path);
                      
              //         // ✅ 앱 강제 종료
              //         SystemChannels.platform.invokeMethod('SystemNavigator.pop');
              //       } catch (e) {
              //         if (context.mounted) {
              //           ScaffoldMessenger.of(context).showSnackBar(
              //             SnackBar(
              //               content: Text('삭제 실패: $e'),
              //               backgroundColor: AppColors.error,
              //             ),
              //           );
              //         }
              //       }
              //     }
              //   },
              // ),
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
}