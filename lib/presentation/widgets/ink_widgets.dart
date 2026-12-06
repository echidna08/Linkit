import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import '../../core/theme/app_colors.dart';

/// 화면 맨 위 큰 제목 줄.
class ScreenHeader extends StatelessWidget {
  final String title;
  final String? subtitle;
  final List<Widget> actions;

  const ScreenHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.actions = const [],
  });

  @override
  Widget build(BuildContext context) {
    final c = AppInk.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(kGutter, 20, 12, 20),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: InkType.display(c.ink),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                if (subtitle != null) ...[
                  const SizedBox(height: 6),
                  Text(subtitle!, style: InkType.meta(c.ink2).copyWith(fontSize: 14)),
                ],
              ],
            ),
          ),
          ...actions,
        ],
      ),
    );
  }
}

/// 머리글의 아이콘 버튼. 44pt 터치 영역.
class HeaderIconButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  final String? semanticLabel;

  const HeaderIconButton({
    super.key,
    required this.icon,
    required this.onTap,
    this.semanticLabel,
  });

  @override
  Widget build(BuildContext context) {
    final c = AppInk.of(context);
    return Semantics(
      label: semanticLabel,
      button: true,
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: SizedBox(
          width: 44,
          height: 44,
          child: Icon(icon, size: 22, color: c.ink),
        ),
      ),
    );
  }
}

/// 구역 이름표와 오른쪽 조작부.
class SectionBar extends StatelessWidget {
  final String label;
  final List<Widget> trailing;

  const SectionBar({super.key, required this.label, this.trailing = const []});

  @override
  Widget build(BuildContext context) {
    final c = AppInk.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(kGutter, 0, kGutter - 8, 0),
      child: SizedBox(
        height: 40,
        child: Row(
          children: [
            Text(label, style: InkType.label(c.ink3)),
            const Spacer(),
            ...trailing,
          ],
        ),
      ),
    );
  }
}

/// 글자만 있는 선택 버튼. 선택되면 먹색 굵은 글씨, 아니면 옅은 글씨.
class TextToggle extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;
  final IconData? trailingIcon;

  const TextToggle({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
    this.trailingIcon,
  });

  @override
  Widget build(BuildContext context) {
    final c = AppInk.of(context);
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              label,
              style: TextStyle(
                fontFamily: 'Pretendard',
                fontSize: 13,
                fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
                color: selected ? c.ink : c.ink3,
              ),
            ),
            if (trailingIcon != null && selected) ...[
              const SizedBox(width: 4),
              Icon(trailingIcon, size: 13, color: c.accent),
            ],
          ],
        ),
      ),
    );
  }
}

/// 밀어서 삭제할 때 뒤에 보이는 면.
class SwipeDeleteBackground extends StatelessWidget {
  const SwipeDeleteBackground({super.key});

  @override
  Widget build(BuildContext context) {
    final c = AppInk.of(context);
    return Container(
      alignment: Alignment.centerRight,
      padding: const EdgeInsets.only(right: kGutter),
      color: c.danger,
      child: const Icon(CupertinoIcons.trash, color: Colors.white, size: 22),
    );
  }
}

/// 시트 맨 위 손잡이.
class SheetGrabber extends StatelessWidget {
  const SheetGrabber({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 36,
      height: 4,
      margin: const EdgeInsets.symmetric(vertical: 10),
      decoration: BoxDecoration(
        color: AppInk.of(context).line,
        borderRadius: BorderRadius.circular(2),
      ),
    );
  }
}
