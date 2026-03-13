import 'package:flutter/material.dart';

class AppTheme {
  // iOS 시스템 색상 (HIG 준수)
  // 파란색 - 라이트: RGB(0,136,255), 다크: RGB(0,145,255)
  static const Color primaryColorLight = Color(0xFF0088FF);
  static const Color primaryColorDark = Color(0xFF0091FF);
  
  // iOS 삭제 색상 (빨간색) - 라이트: RGB(255,56,60), 다크: RGB(255,66,69)
  static const Color destructiveLight = Color(0xFFFF383C);
  static const Color destructiveDark = Color(0xFFFF4245);
  
  // iOS 시스템 회색 (다크 모드)
  static const Color systemGray = Color(0xFF8E8E93);      // Gray
  static const Color systemGray2Dark = Color(0xFF636366);  // Gray2 Dark
  static const Color systemGray3Dark = Color(0xFF48484A);  // Gray3 Dark
  static const Color systemGray4Dark = Color(0xFF3A3A3C);  // Gray4 Dark
  static const Color systemGray5Dark = Color(0xFF2C2C2E);  // Gray5 Dark
  static const Color systemGray6Dark = Color(0xFF1C1C1E);  // Gray6 Dark
  
  // iOS 시스템 회색 (라이트 모드)
  static const Color systemGray2Light = Color(0xFFAEAEB2); // Gray2 Light
  static const Color systemGray3Light = Color(0xFFC7C7CC); // Gray3 Light
  static const Color systemGray4Light = Color(0xFFD1D1D6); // Gray4 Light
  static const Color systemGray5Light = Color(0xFFE5E5EA); // Gray5 Light
  static const Color systemGray6Light = Color(0xFFF2F2F7); // Gray6 Light
  
  // 다크 테마 배경 (iOS 시스템 배경)
  static const Color darkBackground = Color(0xFF000000);    // Pure black for OLED
  static const Color darkSurface = systemGray6Dark;         // Gray6 Dark
  static const Color darkCard = systemGray5Dark;            // Gray5 Dark
  
  // 라이트 테마 배경
  static const Color lightBackground = systemGray6Light;    // Gray6 Light
  static const Color lightSurface = Color(0xFFFFFFFF);
  static const Color lightCard = Color(0xFFFFFFFF);          // 흰색

  static ThemeData get lightTheme {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      fontFamily: 'Pretendard',
      colorScheme: ColorScheme.fromSeed(
        seedColor: primaryColorLight,
        brightness: Brightness.light,
        surface: lightSurface,
        primary: primaryColorLight,
        error: destructiveLight, // iOS 삭제 색상
      ),
      scaffoldBackgroundColor: lightBackground,
      cardTheme: CardThemeData(
        color: lightCard,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
      ),
      appBarTheme: const AppBarTheme(
        centerTitle: true,
        elevation: 0,
        scrolledUnderElevation: 0,
        backgroundColor: lightBackground,
        foregroundColor: Color(0xFF000000),
        titleTextStyle: TextStyle(
          fontSize: 20, // iOS 기본 제목 크기
          fontWeight: FontWeight.w600,
          color: Color(0xFF000000),
        ),
      ),
      bottomNavigationBarTheme: BottomNavigationBarThemeData(
        backgroundColor: lightSurface,
        selectedItemColor: primaryColorLight,
        unselectedItemColor: systemGray,
        type: BottomNavigationBarType.fixed,
        elevation: 0,
        selectedLabelStyle: const TextStyle(fontSize: 11), // iOS 최소 크기
        unselectedLabelStyle: const TextStyle(fontSize: 11),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: primaryColorLight,
        foregroundColor: Colors.white,
        elevation: 4,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: lightCard,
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
          borderSide: const BorderSide(color: primaryColorLight, width: 2),
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16), // 최소 44pt 히트 영역
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: primaryColorLight,
          foregroundColor: Colors.white,
          elevation: 0,
          minimumSize: const Size(44, 44), // iOS 최소 히트 영역
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          textStyle: const TextStyle(
            fontSize: 17, // iOS 기본 텍스트 크기
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: primaryColorLight,
          minimumSize: const Size(44, 44), // iOS 최소 히트 영역
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          textStyle: const TextStyle(fontSize: 17),
        ),
      ),
    );
  }

  static ThemeData get darkTheme {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      fontFamily: 'Pretendard',
      colorScheme: ColorScheme.fromSeed(
        seedColor: primaryColorDark,
        brightness: Brightness.dark,
        surface: darkSurface,
        primary: primaryColorDark,
        error: destructiveDark, // iOS 삭제 색상 (다크 모드)
        background: darkBackground,
      ),
      scaffoldBackgroundColor: darkBackground,
      cardTheme: CardThemeData(
        color: darkCard,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
      ),
      appBarTheme: const AppBarTheme(
        centerTitle: true,
        elevation: 0,
        scrolledUnderElevation: 0,
        backgroundColor: darkBackground,
        foregroundColor: Colors.white,
        titleTextStyle: TextStyle(
          fontSize: 20, // iOS 기본 제목 크기
          fontWeight: FontWeight.w600,
          color: Colors.white,
        ),
      ),
      bottomNavigationBarTheme: BottomNavigationBarThemeData(
        backgroundColor: darkSurface,
        selectedItemColor: primaryColorDark,
        unselectedItemColor: systemGray,
        type: BottomNavigationBarType.fixed,
        elevation: 0,
        selectedLabelStyle: const TextStyle(fontSize: 11), // iOS 최소 크기
        unselectedLabelStyle: const TextStyle(fontSize: 11),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: primaryColorDark,
        foregroundColor: Colors.white,
        elevation: 4,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: darkCard,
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
          borderSide: const BorderSide(color: primaryColorDark, width: 2),
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16), // 최소 44pt 히트 영역
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: primaryColorDark,
          foregroundColor: Colors.white,
          elevation: 0,
          minimumSize: const Size(44, 44), // iOS 최소 히트 영역
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          textStyle: const TextStyle(
            fontSize: 17, // iOS 기본 텍스트 크기
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: primaryColorDark,
          minimumSize: const Size(44, 44), // iOS 최소 히트 영역
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          textStyle: const TextStyle(fontSize: 17),
        ),
      ),
    );
  }
}
