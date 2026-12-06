import 'package:flutter/material.dart';
import 'package:flutter/cupertino.dart';
import '../../../l10n/app_localizations.dart';
import '../../../core/theme/app_colors.dart';

class OnboardingScreen extends StatefulWidget {
  final VoidCallback onComplete;

  const OnboardingScreen({super.key, required this.onComplete});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final _controller = PageController();
  int _currentPage = 0;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final c = AppInk.of(context);
    final pages = [
      _PageData(
        icon: CupertinoIcons.share,
        title: s.onboardingTitle1,
        body: s.onboardingBody1,
      ),
      _PageData(
        icon: CupertinoIcons.folder,
        title: s.onboardingTitle2,
        body: s.onboardingBody2,
      ),
      _PageData(
        icon: CupertinoIcons.bell,
        title: s.onboardingTitle3,
        body: s.onboardingBody3,
      ),
    ];
    final isLast = _currentPage == pages.length - 1;

    return Scaffold(
      backgroundColor: c.paper,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 진행 표시 + 건너뛰기
            Padding(
              padding: const EdgeInsets.fromLTRB(kGutter, 8, 8, 0),
              child: Row(
                children: [
                  for (int i = 0; i < pages.length; i++)
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 250),
                      margin: const EdgeInsets.only(right: 6),
                      width: i == _currentPage ? 28 : 12,
                      height: 3,
                      color: i == _currentPage ? c.ink : c.line,
                    ),
                  const Spacer(),
                  CupertinoButton(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                    onPressed: widget.onComplete,
                    child: Text(s.skip, style: InkType.body(c.ink2)),
                  ),
                ],
              ),
            ),
            // 쪽
            Expanded(
              child: PageView.builder(
                controller: _controller,
                itemCount: pages.length,
                onPageChanged: (i) => setState(() => _currentPage = i),
                itemBuilder: (context, index) {
                  return _OnboardingPage(
                    data: pages[index],
                    number: index + 1,
                    showReminderChips: index == 2,
                  );
                },
              ),
            ),
            // 버튼
            Padding(
              padding: const EdgeInsets.fromLTRB(kGutter, 0, kGutter, 16),
              child: SizedBox(
                width: double.infinity,
                height: 56,
                child: CupertinoButton(
                  padding: EdgeInsets.zero,
                  borderRadius: BorderRadius.circular(10),
                  color: c.ink,
                  onPressed: () {
                    if (isLast) {
                      widget.onComplete();
                    } else {
                      _controller.nextPage(
                        duration: const Duration(milliseconds: 350),
                        curve: Curves.easeInOut,
                      );
                    }
                  },
                  child: Text(
                    isLast ? s.getStarted : s.next,
                    style: TextStyle(
                      fontFamily: 'Pretendard',
                      fontSize: 17,
                      fontWeight: FontWeight.w600,
                      color: c.paper,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PageData {
  final IconData icon;
  final String title;
  final String body;

  const _PageData({
    required this.icon,
    required this.title,
    required this.body,
  });
}

class _OnboardingPage extends StatelessWidget {
  final _PageData data;
  final int number;
  final bool showReminderChips;

  const _OnboardingPage({
    required this.data,
    required this.number,
    this.showReminderChips = false,
  });

  @override
  Widget build(BuildContext context) {
    final c = AppInk.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(kGutter, 0, kGutter, 40),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.end,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                number.toString().padLeft(2, '0'),
                style: TextStyle(
                  fontFamily: 'Pretendard',
                  fontSize: 96,
                  height: 0.9,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -4,
                  color: c.accent,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
              const SizedBox(width: 14),
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Icon(data.icon, size: 30, color: c.ink),
              ),
            ],
          ),
          const SizedBox(height: 28),
          const Hairline(),
          const SizedBox(height: 28),
          Text(
            data.title,
            style: InkType.display(c.ink),
          ),
          const SizedBox(height: 14),
          Text(
            data.body,
            style: InkType.body(c.ink2).copyWith(fontSize: 17, height: 1.55),
          ),
          if (showReminderChips) ...[
            const SizedBox(height: 22),
            _buildReminderChips(context),
          ],
        ],
      ),
    );
  }

  Widget _buildReminderChips(BuildContext context) {
    final s = S.of(context);
    final c = AppInk.of(context);
    final chips = [s.inOneHour, s.tonight8pm, s.tomorrowMorning];
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: chips.map((label) {
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(6),
            border: Border.all(color: c.line),
          ),
          child: Text(
            label,
            style: InkType.meta(c.ink).copyWith(fontWeight: FontWeight.w500),
          ),
        );
      }).toList(),
    );
  }
}
