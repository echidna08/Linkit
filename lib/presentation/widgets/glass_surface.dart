import 'dart:ui';
import 'package:flutter/material.dart';

/// iOS 26 리퀴드 글래스 느낌의 프로스트 글래스 서피스.
/// BackdropFilter 기반이므로 비용이 있다 — 네비바·시트 등 핵심 표면에만 절제해서 사용할 것.
class GlassSurface extends StatelessWidget {
  final Widget child;
  final BorderRadius? borderRadius;
  final BoxShape shape;
  final double blur;

  /// 채움 색을 직접 지정하지 않으면 테마에 맞는 반투명 화이트/블랙을 사용한다.
  final Color? tint;

  const GlassSurface({
    super.key,
    required this.child,
    this.borderRadius,
    this.shape = BoxShape.rectangle,
    this.blur = 24,
    this.tint,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final fill = tint ??
        (isDark
            ? Colors.white.withOpacity(0.10)
            : Colors.white.withOpacity(0.38));
    // 위쪽에서 빛이 닿는 듯한 하이라이트 보더
    final borderTop = isDark
        ? Colors.white.withOpacity(0.28)
        : Colors.white.withOpacity(0.85);
    final borderBottom = isDark
        ? Colors.white.withOpacity(0.06)
        : Colors.white.withOpacity(0.25);

    final decoration = BoxDecoration(
      shape: shape,
      borderRadius: shape == BoxShape.circle ? null : borderRadius,
      gradient: LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          fill.withOpacity((fill.opacity + 0.08).clamp(0.0, 1.0)),
          fill,
        ],
      ),
      border: GradientBoxBorder(topColor: borderTop, bottomColor: borderBottom),
    );

    final filtered = BackdropFilter(
      filter: ImageFilter.blur(sigmaX: blur, sigmaY: blur),
      child: DecoratedBox(decoration: decoration, child: child),
    );

    if (shape == BoxShape.circle) {
      return ClipOval(child: filtered);
    }
    return ClipRRect(
      borderRadius: borderRadius ?? BorderRadius.zero,
      child: filtered,
    );
  }
}

/// 상/하단 색이 다른 1px 글래스 하이라이트 보더.
class GradientBoxBorder extends BoxBorder {
  final Color topColor;
  final Color bottomColor;
  final double width;

  const GradientBoxBorder({
    required this.topColor,
    required this.bottomColor,
    this.width = 1,
  });

  @override
  BorderSide get top => BorderSide(color: topColor, width: width);

  @override
  BorderSide get bottom => BorderSide(color: bottomColor, width: width);

  @override
  bool get isUniform => false;

  @override
  EdgeInsetsGeometry get dimensions => EdgeInsets.all(width);

  @override
  void paint(
    Canvas canvas,
    Rect rect, {
    TextDirection? textDirection,
    BoxShape shape = BoxShape.rectangle,
    BorderRadius? borderRadius,
  }) {
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = width
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [topColor, bottomColor],
      ).createShader(rect);

    final inner = rect.deflate(width / 2);
    if (shape == BoxShape.circle) {
      canvas.drawOval(inner, paint);
    } else if (borderRadius != null) {
      canvas.drawRRect(borderRadius.toRRect(inner), paint);
    } else {
      canvas.drawRect(inner, paint);
    }
  }

  @override
  ShapeBorder scale(double t) => GradientBoxBorder(
      topColor: topColor, bottomColor: bottomColor, width: width * t);
}
