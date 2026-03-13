import 'package:flutter/material.dart';

class NavBarItem {
  final IconData icon;
  final String? label;
  final bool isCenter;

  const NavBarItem({required this.icon, this.label, this.isCenter = false});
}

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

  int? get _centerIndex {
    for (int i = 0; i < items.length; i++) {
      if (items[i].isCenter) return i;
    }
    return null;
  }

  int _getActualIndex(int displayIndex) {
    final center = _centerIndex;
    if (center == null) return displayIndex;
    if (displayIndex < center) return displayIndex;
    return displayIndex - 1;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final itemCount = items.length;

    // 색상 정의
    const Color activeColor = Colors.white;
    const Color inactiveColor = Color(0xFF636366); // systemGray2

    const double itemSpacing = 90.0;
    const double buttonSize = 56.0;
    const double centerButtonSize = 64.0;

    final screenWidth = MediaQuery.of(context).size.width;

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: SizedBox(
          height: centerButtonSize,
          width: screenWidth,
          child: Stack(
            clipBehavior: Clip.none,
            children: List.generate(itemCount, (index) {
              final item = items[index];
              final isCenter = item.isCenter;
              final actualIndex = _getActualIndex(index);
              final isSelected = !isCenter && currentIndex == actualIndex;

              // 화면 중앙 기준으로 위치 계산
              final double iconX = screenWidth / 2 + (index - 1) * itemSpacing;

              if (isCenter) {
                return Positioned(
                  left: iconX - centerButtonSize / 2,
                  bottom: 0,
                  child: GestureDetector(
                    onTap: onCenterTap,
                    child: Container(
                      width: centerButtonSize,
                      height: centerButtonSize,
                      decoration: BoxDecoration(
                        color: isDark ? Colors.white : Colors.black,
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.3),
                            blurRadius: 16,
                            offset: const Offset(0, 6),
                          ),
                        ],
                      ),
                      child: Icon(
                        Icons.add,
                        size: 32,
                        color: isDark ? Colors.black : Colors.white,
                      ),
                    ),
                  ),
                );
              } else {
                return Positioned(
                  left: iconX - buttonSize / 2,
                  bottom: (centerButtonSize - buttonSize) / 2,
                  child: GestureDetector(
                    onTap: () => onTap(actualIndex),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      width: buttonSize,
                      height: buttonSize,
                      decoration: BoxDecoration(
                        color: isSelected
                            ? (isDark ? const Color(0xFF3A3A3C) : const Color(0xFF1C1C1E))
                            : (isDark ? const Color(0xFF1C1C1E) : Colors.white),
                        shape: BoxShape.circle,
                        border: isDark
                            ? null
                            : Border.all(
                                color: const Color(0xFFD1D1D6),
                                width: 1,
                              ),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(isDark ? 0.4 : 0.12),
                            blurRadius: isDark ? 12 : 8,
                            offset: const Offset(0, 3),
                          ),
                        ],
                      ),
                      child: Icon(
                        item.icon,
                        size: 24,
                        color: isSelected
                            ? activeColor
                            : inactiveColor,
                      ),
                    ),
                  ),
                );
              }
            }),
          ),
        ),
      ),
    );
  }
}
