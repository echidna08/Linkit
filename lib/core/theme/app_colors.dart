import 'package:flutter/material.dart';

/// 흰 바탕, 검정 글자, 그리고 옛 웹의 링크 파랑 하나.
/// 파랑은 "누를 수 있는 링크"와 선택 표시에만 쓰고, 밑줄을 반복 모티프로 삼는다.
/// 화면에서는 `AppInk.of(context)`로 현재 밝기에 맞는 색을 꺼내 쓴다.
class AppInk {
  final Color paper; // 화면 배경
  final Color surface; // 시트·입력창처럼 한 겹 올라온 면
  final Color fill; // 썸네일 빈칸, 눌림, 옅은 채움
  final Color line; // 머리카락 굵기 구분선
  final Color ink; // 본문 글자
  final Color ink2; // 보조 글자
  final Color ink3; // 가장 옅은 글자, 비활성
  final Color accent; // 링크 파랑
  final Color danger; // 삭제
  final Color positive; // 켜짐, 정상

  const AppInk._({
    required this.paper,
    required this.surface,
    required this.fill,
    required this.line,
    required this.ink,
    required this.ink2,
    required this.ink3,
    required this.accent,
    required this.danger,
    required this.positive,
  });

  static const light = AppInk._(
    paper: Color(0xFFFFFFFF),
    surface: Color(0xFFF5F5F6),
    fill: Color(0xFFF0F0F2),
    line: Color(0xFFE6E6E8),
    ink: Color(0xFF0A0A0A),
    ink2: Color(0xFF6B6B70),
    ink3: Color(0xFFA0A0A6),
    accent: Color(0xFF1A1AFF),
    danger: Color(0xFFD92D20),
    positive: Color(0xFF1F9D55),
  );

  static const dark = AppInk._(
    paper: Color(0xFF0B0B0D),
    surface: Color(0xFF161618),
    fill: Color(0xFF202024),
    line: Color(0xFF26262A),
    ink: Color(0xFFF2F2F3),
    ink2: Color(0xFFA0A0A6),
    ink3: Color(0xFF6B6B70),
    accent: Color(0xFF8C8CFF),
    danger: Color(0xFFFF6B5E),
    positive: Color(0xFF4CC38A),
  );

  static AppInk of(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark ? dark : light;
}

/// 글자 크기 단계. 제목과 본문의 차이를 크게 둔다.
class InkType {
  static const _family = 'Pretendard';

  /// 화면 맨 위 큰 제목
  static TextStyle display(Color color) => TextStyle(
        fontFamily: _family,
        fontSize: 34,
        height: 1.12,
        fontWeight: FontWeight.w700,
        letterSpacing: -1.0,
        color: color,
      );

  /// 목록의 큰 줄(폴더 이름 등)
  static TextStyle headline(Color color) => TextStyle(
        fontFamily: _family,
        fontSize: 20,
        height: 1.25,
        fontWeight: FontWeight.w600,
        letterSpacing: -0.4,
        color: color,
      );

  /// 링크 제목 등 본문 강조
  static TextStyle title(Color color) => TextStyle(
        fontFamily: _family,
        fontSize: 16,
        height: 1.35,
        fontWeight: FontWeight.w600,
        letterSpacing: -0.2,
        color: color,
      );

  static TextStyle body(Color color) => TextStyle(
        fontFamily: _family,
        fontSize: 15,
        height: 1.45,
        fontWeight: FontWeight.w400,
        letterSpacing: -0.1,
        color: color,
      );

  /// 도메인, 날짜, 개수 등 보조 정보
  static TextStyle meta(Color color) => TextStyle(
        fontFamily: _family,
        fontSize: 13,
        height: 1.3,
        fontWeight: FontWeight.w400,
        color: color,
        fontFeatures: const [FontFeature.tabularFigures()],
      );

  /// 구역 이름표
  static TextStyle label(Color color) => TextStyle(
        fontFamily: _family,
        fontSize: 12,
        height: 1.2,
        fontWeight: FontWeight.w600,
        letterSpacing: 0.6,
        color: color,
      );

  /// 큰 숫자(개수)
  static TextStyle numeral(Color color, {double size = 20}) => TextStyle(
        fontFamily: _family,
        fontSize: size,
        height: 1.1,
        fontWeight: FontWeight.w500,
        letterSpacing: -0.4,
        color: color,
        fontFeatures: const [FontFeature.tabularFigures()],
      );
}

/// 화면 좌우 여백
const double kGutter = 24;

/// 머리카락 굵기 구분선
class Hairline extends StatelessWidget {
  final double indent;
  const Hairline({super.key, this.indent = 0});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 1,
      margin: EdgeInsets.only(left: indent),
      color: AppInk.of(context).line,
    );
  }
}
