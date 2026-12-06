import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../core/theme/app_colors.dart';
import 'glass_surface.dart';

class NavBarItem {
  final IconData icon;
  final String? label;
  final bool isCenter;

  const NavBarItem({required this.icon, this.label, this.isCenter = false});
}

/// 떠 있는 하단 바.
/// 유리 캡슐 안에 글자 탭, 그 옆에 먹색 저장 버튼. 유리는 이 바에만 쓴다.
class CustomNavBar extends StatelessWidget {
  final int currentIndex;
  final ValueChanged<int> onTap;
  final VoidCallback? onCenterTap;
  final List<NavBarItem> items;

  const CustomNavBar({
    super.key,
    required this.currentIndex,
    required this.onTap,
    this.onCenterTap,
    required this.items,
  });

  static const double _height = 60;

  @override
  Widget build(BuildContext context) {
    final c = AppInk.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bottomInset = MediaQuery.of(context).padding.bottom;

    final tabs = <Widget>[];
    NavBarItem? center;
    var tabIndex = 0;
    for (final item in items) {
      if (item.isCenter) {
        center = item;
        continue;
      }
      final index = tabIndex++;
      tabs.add(
        Expanded(
          child: _TabLabel(
            label: item.label ?? '',
            selected: currentIndex == index,
            onTap: () => onTap(index),
          ),
        ),
      );
    }

    final radius = BorderRadius.circular(_height / 2);

    return Padding(
      padding: EdgeInsets.fromLTRB(
        kGutter,
        0,
        kGutter,
        bottomInset > 0 ? bottomInset - 10 : 12,
      ),
      child: SizedBox(
        height: _height,
        child: Row(
          children: [
            Expanded(
              child: DecoratedBox(
                // 흰 바탕 위에서도 떠 있는 게 보이도록 옅은 그림자 하나
                decoration: BoxDecoration(
                  borderRadius: radius,
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(isDark ? 0.40 : 0.10),
                      blurRadius: 24,
                      offset: const Offset(0, 8),
                    ),
                  ],
                ),
                child: GlassSurface(
                  borderRadius: radius,
                  blur: 28,
                  tint: isDark
                      ? Colors.white.withOpacity(0.09)
                      : Colors.white.withOpacity(0.62),
                  child: Container(
                    foregroundDecoration: BoxDecoration(
                      borderRadius: radius,
                      border: Border.all(
                        color: c.ink.withOpacity(isDark ? 0.0 : 0.06),
                      ),
                    ),
                    child: Row(children: tabs),
                  ),
                ),
              ),
            ),
            if (center != null) ...[
              const SizedBox(width: 12),
              _SaveButton(label: center.label, onTap: onCenterTap),
            ],
          ],
        ),
      ),
    );
  }
}

class _TabLabel extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _TabLabel({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final c = AppInk.of(context);
    return Semantics(
      label: label,
      button: true,
      selected: selected,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {
          if (!selected) HapticFeedback.selectionClick();
          onTap();
        },
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            AnimatedDefaultTextStyle(
              duration: const Duration(milliseconds: 180),
              style: TextStyle(
                fontFamily: 'Pretendard',
                fontSize: 16,
                letterSpacing: -0.3,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                color: selected ? c.ink : c.ink3,
              ),
              child: Text(label),
            ),
            const SizedBox(height: 5),
            AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              width: selected ? 22 : 0,
              height: 2,
              color: c.accent,
            ),
          ],
        ),
      ),
    );
  }
}

class _SaveButton extends StatefulWidget {
  final String? label;
  final VoidCallback? onTap;

  const _SaveButton({this.label, this.onTap});

  @override
  State<_SaveButton> createState() => _SaveButtonState();
}

class _SaveButtonState extends State<_SaveButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final c = AppInk.of(context);
    return Semantics(
      label: widget.label,
      button: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) => setState(() => _pressed = true),
        onTapCancel: () => setState(() => _pressed = false),
        onTapUp: (_) => setState(() => _pressed = false),
        onTap: () {
          HapticFeedback.lightImpact();
          widget.onTap?.call();
        },
        child: AnimatedScale(
          scale: _pressed ? 0.92 : 1,
          duration: const Duration(milliseconds: 120),
          child: Container(
            width: 60,
            height: 60,
            decoration: BoxDecoration(
              color: c.ink,
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.18),
                  blurRadius: 20,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: Icon(CupertinoIcons.plus, size: 24, color: c.paper),
          ),
        ),
      ),
    );
  }
}
