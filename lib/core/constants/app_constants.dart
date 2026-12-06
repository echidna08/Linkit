import 'package:flutter/material.dart';

class AppConstants {
  static const String appName = 'Linkdrop';
  
  // Hive Box 이름
  static const String linksBoxName = 'links';
  static const String foldersBoxName = 'folders';
  static const String settingsBoxName = 'settings';
  
  // 기본 폴더 ID
  static const String defaultFolderId = 'uncategorized';
  static const String defaultFolderName = 'Uncategorized';

  // 법적 문서 / 구독 관리 URL
  // TODO(Phase 0): GitHub Pages 배포 후 실제 URL로 교체
  static const String privacyPolicyUrl = 'https://linkdrop.app/privacy';
  static const String termsOfServiceUrl = 'https://linkdrop.app/terms';
  static const String manageSubscriptionsUrl = 'https://apps.apple.com/account/subscriptions';

  // 무료 티어 링크 저장 제한 (테스트: --dart-define=FREE_LINK_LIMIT=3)
  static const int freeLinkLimit = int.fromEnvironment('FREE_LINK_LIMIT', defaultValue: 50);
}

// 폴더 색상 옵션
class FolderColors {
  static const List<Color> colors = [
    Color(0xFF6366F1), // Indigo
    Color(0xFF8B5CF6), // Violet
    Color(0xFFEC4899), // Pink
    Color(0xFFEF4444), // Red
    Color(0xFFF97316), // Orange
    Color(0xFFFBBF24), // Amber
    Color(0xFF22C55E), // Green
    Color(0xFF14B8A6), // Teal
    Color(0xFF06B6D4), // Cyan
    Color(0xFF3B82F6), // Blue
    Color(0xFF64748B), // Slate
    Color(0xFF78716C), // Stone
  ];
  
  static Color getColor(int index) {
    return colors[index % colors.length];
  }
}

// 폴더 아이콘 옵션
class FolderIcons {
  static const Map<String, IconData> icons = {
    'folder': Icons.folder_outlined,
    'work': Icons.work_outline,
    'favorite': Icons.favorite_outline,
    'bookmark': Icons.bookmark_outline,
    'star': Icons.star_outline,
    'code': Icons.code,
    'article': Icons.article_outlined,
    'video': Icons.video_library_outlined,
    'music': Icons.music_note_outlined,
    'photo': Icons.photo_outlined,
    'shopping': Icons.shopping_bag_outlined,
    'travel': Icons.flight_outlined,
    'food': Icons.restaurant_outlined,
    'fitness': Icons.fitness_center_outlined,
    'school': Icons.school_outlined,
    'game': Icons.sports_esports_outlined,
  };
  
  static IconData getIcon(String? iconName) {
    return icons[iconName] ?? Icons.folder_outlined;
  }
}
