import 'package:flutter/material.dart';
import 'package:flutter/cupertino.dart';
import '../../../l10n/app_localizations.dart';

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
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final pages = [
      _PageData(
        icon: CupertinoIcons.share,
        title: s.onboardingTitle1,
        body: s.onboardingBody1,
        color: const Color(0xFF007AFF),
      ),
      _PageData(
        icon: CupertinoIcons.folder_fill,
        title: s.onboardingTitle2,
        body: s.onboardingBody2,
        color: const Color(0xFFFF9500),
      ),
      _PageData(
        icon: CupertinoIcons.bell_fill,
        title: s.onboardingTitle3,
        body: s.onboardingBody3,
        color: const Color(0xFF30D158),
      ),
    ];
    final isLast = _currentPage == pages.length - 1;

    return Scaffold(
      backgroundColor: isDark ? Colors.black : Colors.white,
      body: SafeArea(
        child: Column(
          children: [
            // Skip button
            Align(
              alignment: Alignment.topRight,
              child: Padding(
                padding: const EdgeInsets.only(top: 8, right: 16),
                child: CupertinoButton(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  onPressed: widget.onComplete,
                  child: Text(
                    s.skip,
                    style: TextStyle(
                      fontSize: 15,
                      color: const Color(0xFF8E8E93),
                    ),
                  ),
                ),
              ),
            ),
            // Pages
            Expanded(
              child: PageView.builder(
                controller: _controller,
                itemCount: pages.length,
                onPageChanged: (i) => setState(() => _currentPage = i),
                itemBuilder: (context, index) {
                  final page = pages[index];
                  return _OnboardingPage(
                    data: page,
                    isDark: isDark,
                    showReminderChips: index == 2,
                  );
                },
              ),
            ),
            // Dots
            Padding(
              padding: const EdgeInsets.only(bottom: 24),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(
                  pages.length,
                  (i) => AnimatedContainer(
                    duration: const Duration(milliseconds: 250),
                    margin: const EdgeInsets.symmetric(horizontal: 4),
                    width: i == _currentPage ? 24 : 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: i == _currentPage
                          ? (isDark ? Colors.white : Colors.black)
                          : (isDark ? const Color(0xFF3A3A3C) : const Color(0xFFD1D1D6)),
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                ),
              ),
            ),
            // Button
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 16),
              child: SizedBox(
                width: double.infinity,
                height: 56,
                child: CupertinoButton(
                  borderRadius: BorderRadius.circular(16),
                  color: isDark ? Colors.white : Colors.black,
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
                      fontSize: 17,
                      fontWeight: FontWeight.w600,
                      color: isDark ? Colors.black : Colors.white,
                    ),
                  ),
                ),
              ),
            ),
            SizedBox(height: MediaQuery.of(context).padding.bottom),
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
  final Color color;

  const _PageData({
    required this.icon,
    required this.title,
    required this.body,
    required this.color,
  });
}

class _OnboardingPage extends StatelessWidget {
  final _PageData data;
  final bool isDark;
  final bool showReminderChips;

  const _OnboardingPage({
    required this.data,
    required this.isDark,
    this.showReminderChips = false,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 40),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 120,
            height: 120,
            decoration: BoxDecoration(
              color: data.color.withOpacity(0.12),
              borderRadius: BorderRadius.circular(36),
            ),
            child: Icon(
              data.icon,
              size: 56,
              color: data.color,
            ),
          ),
          if (showReminderChips) ...[
            const SizedBox(height: 20),
            _buildReminderChips(context),
          ],
          const SizedBox(height: 48),
          Text(
            data.title,
            style: TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.bold,
              color: isDark ? Colors.white : Colors.black,
              height: 1.2,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 16),
          Text(
            data.body,
            style: TextStyle(
              fontSize: 17,
              height: 1.5,
              color: isDark ? Colors.white70 : const Color(0xFF636366),
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildReminderChips(BuildContext context) {
    final s = S.of(context);
    final chips = [s.inOneHour, s.tonight8pm, s.tomorrowMorning];
    return Wrap(
      spacing: 8,
      children: chips.map((label) {
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
          decoration: BoxDecoration(
            color: data.color.withOpacity(0.12),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: data.color.withOpacity(0.3)),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w500,
              color: data.color,
            ),
          ),
        );
      }).toList(),
    );
  }
}
