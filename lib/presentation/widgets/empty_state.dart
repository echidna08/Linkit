import 'package:flutter/material.dart';
import '../../core/theme/app_colors.dart';

/// 빈 화면. 색 상자 없이 선 아이콘과 글자만 둔다.
class EmptyState extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? subtitle;
  final Widget? action;

  const EmptyState({
    super.key,
    required this.icon,
    required this.title,
    this.subtitle,
    this.action,
  });

  @override
  Widget build(BuildContext context) {
    final c = AppInk.of(context);

    return Align(
      alignment: const Alignment(-1, -0.25),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: kGutter),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, size: 28, color: c.ink3),
            const SizedBox(height: 20),
            Text(
              title,
              style: InkType.headline(c.ink).copyWith(fontSize: 22),
            ),
            if (subtitle != null) ...[
              const SizedBox(height: 8),
              Text(subtitle!, style: InkType.body(c.ink2)),
            ],
            if (action != null) ...[
              const SizedBox(height: 24),
              action!,
            ],
          ],
        ),
      ),
    );
  }
}
