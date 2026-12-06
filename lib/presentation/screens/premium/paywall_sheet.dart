import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:purchases_flutter/purchases_flutter.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/utils/snackbar_utils.dart';
import '../../../data/services/premium_service.dart';
import '../../../l10n/app_localizations.dart';
import '../../providers/premium_provider.dart';
import '../../widgets/star_particle_background.dart';

class PaywallSheet extends ConsumerStatefulWidget {
  /// 제한 도달 등 페이월을 연 맥락을 타이틀 아래에 표시 (예: "무료 링크 50개를 모두 사용했어요")
  final String? contextMessage;

  const PaywallSheet({super.key, this.contextMessage});

  @override
  ConsumerState<PaywallSheet> createState() => _PaywallSheetState();
}

class _PaywallSheetState extends ConsumerState<PaywallSheet> {
  List<Package> _packages = [];
  bool _loading = true;
  bool _purchasing = false;
  Package? _selected;

  Package? get _annual {
    for (final p in _packages) {
      if (p.packageType == PackageType.annual) return p;
    }
    return null;
  }

  Package? get _lifetime {
    for (final p in _packages) {
      if (p.packageType == PackageType.lifetime) return p;
    }
    // offering에서 커스텀 식별자를 쓴 경우 fallback
    for (final p in _packages) {
      if (p.identifier.toLowerCase().contains('lifetime')) return p;
    }
    return null;
  }

  @override
  void initState() {
    super.initState();
    _loadPackages();
  }

  Future<void> _loadPackages() async {
    setState(() => _loading = true);
    final packages = await PremiumService.instance.getPackages();
    if (mounted) {
      setState(() {
        _packages = packages;
        _loading = false;
        _selected = _annual ?? (_packages.isNotEmpty ? _packages.first : null);
      });
    }
  }

  Future<void> _purchase() async {
    final pkg = _selected;
    if (pkg == null || _purchasing) return;
    final s = S.of(context);
    setState(() => _purchasing = true);
    final outcome = await ref.read(isPremiumProvider.notifier).purchase(pkg);
    if (!mounted) return;
    setState(() => _purchasing = false);
    switch (outcome) {
      case PurchaseOutcome.success:
        HapticFeedback.lightImpact();
        Navigator.pop(context);
        showIOSSnackBar(context, s.purchaseSuccess,
            icon: CupertinoIcons.star_fill);
        break;
      case PurchaseOutcome.cancelled:
        // 유저 취소 — 오류 아님, 조용히 복귀
        break;
      case PurchaseOutcome.failed:
        showIOSSnackBar(context, s.purchaseError,
            icon: CupertinoIcons.exclamationmark_circle);
        break;
    }
  }

  Future<void> _restore() async {
    if (_purchasing) return;
    final s = S.of(context);
    setState(() => _purchasing = true);
    final outcome = await ref.read(isPremiumProvider.notifier).restore();
    if (!mounted) return;
    setState(() => _purchasing = false);
    switch (outcome) {
      case RestoreOutcome.restored:
        Navigator.pop(context);
        showIOSSnackBar(context, s.restoreSuccess,
            icon: CupertinoIcons.checkmark_circle);
        break;
      case RestoreOutcome.noneFound:
        showIOSSnackBar(context, s.restoreNoneFound);
        break;
      case RestoreOutcome.failed:
        showIOSSnackBar(context, s.restoreError,
            icon: CupertinoIcons.exclamationmark_circle);
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final s = S.of(context);

    // 루트 배경은 하단 섹션과 같은 색 — 콘텐츠가 짧아도 남색이 새어 나오지 않는다.
    final surface = isDark ? const Color(0xFF1C1C1E) : Colors.white;

    return Container(
      decoration: BoxDecoration(
        color: surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      clipBehavior: Clip.antiAlias,
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // ── 다크 히어로 ──
              Container(
                width: double.infinity,
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    colors: [Color(0xFF1A1A2E), Color(0xFF16213E)],
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                  ),
                  borderRadius: BorderRadius.vertical(
                    top: Radius.circular(24),
                    bottom: Radius.circular(24),
                  ),
                ),
                clipBehavior: Clip.antiAlias,
                child: Stack(
                  children: [
                    const Positioned.fill(
                      child: StarParticleBackground(height: 300),
                    ),
                    Column(
                      children: [
                        // 그래버 + 닫기
                        Padding(
                          padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                          child: Stack(
                            alignment: Alignment.center,
                            children: [
                              Container(
                                width: 40,
                                height: 4,
                                decoration: BoxDecoration(
                                  color: Colors.white.withOpacity(0.3),
                                  borderRadius: BorderRadius.circular(2),
                                ),
                              ),
                              Align(
                                alignment: Alignment.centerRight,
                                child: Semantics(
                                  label: s.close,
                                  button: true,
                                  child: GestureDetector(
                                    onTap: () => Navigator.pop(context),
                                    child: Container(
                                      width: 30,
                                      height: 30,
                                      decoration: BoxDecoration(
                                        color: Colors.white.withOpacity(0.15),
                                        shape: BoxShape.circle,
                                      ),
                                      child: const Icon(
                                        CupertinoIcons.xmark,
                                        size: 14,
                                        color: Colors.white70,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.fromLTRB(32, 26, 32, 32),
                          child: Column(
                            children: [
                              Container(
                                width: 76,
                                height: 76,
                                decoration: BoxDecoration(
                                  gradient: const LinearGradient(
                                    colors: [
                                      Color(0xFFFFD700),
                                      Color(0xFFFFA500)
                                    ],
                                    begin: Alignment.topLeft,
                                    end: Alignment.bottomRight,
                                  ),
                                  borderRadius: BorderRadius.circular(19),
                                  boxShadow: [
                                    BoxShadow(
                                      color: const Color(0xFFFFD700)
                                          .withOpacity(0.35),
                                      blurRadius: 22,
                                      spreadRadius: 1,
                                    ),
                                  ],
                                ),
                                child: const Icon(
                                  CupertinoIcons.star_fill,
                                  size: 38,
                                  color: Colors.white,
                                ),
                              ),
                              const SizedBox(height: 22),
                              Text(
                                s.upgradeToPro,
                                style: const TextStyle(
                                  fontSize: 28,
                                  fontWeight: FontWeight.bold,
                                  letterSpacing: -0.5,
                                  color: Colors.white,
                                ),
                                textAlign: TextAlign.center,
                              ),
                              const SizedBox(height: 8),
                              Text(
                                widget.contextMessage ?? s.proSubtitle,
                                style: TextStyle(
                                  fontSize: 15,
                                  color: Colors.white.withOpacity(0.72),
                                  height: 1.45,
                                ),
                                textAlign: TextAlign.center,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              // ── 하단: 기능 + 플랜 ──
              Padding(
                padding: const EdgeInsets.fromLTRB(28, 24, 28, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _FeatureRow(
                      icon: CupertinoIcons.infinite,
                      text: s.proFeatureUnlimitedLinks,
                      isDark: isDark,
                    ),
                    _FeatureRow(
                      icon: CupertinoIcons.checkmark_square_fill,
                      text: s.proFeatureMultiSelect,
                      isDark: isDark,
                    ),
                    _FeatureRow(
                      icon: CupertinoIcons.tag_fill,
                      text: s.proFeatureTags,
                      isDark: isDark,
                    ),
                    _FeatureRow(
                      icon: CupertinoIcons.link_circle_fill,
                      text: s.proFeatureDeadLinkCheck,
                      isDark: isDark,
                    ),
                    _FeatureRow(
                      icon: CupertinoIcons.cloud_upload_fill,
                      text: s.proFeatureBackup,
                      isDark: isDark,
                    ),
                    const SizedBox(height: 24),
                    if (_loading)
                      const Center(
                        child: Padding(
                          padding: EdgeInsets.all(24),
                          child: CupertinoActivityIndicator(),
                        ),
                      )
                    else if (_annual == null && _lifetime == null)
                      _buildLoadFailed(isDark, s)
                    else ...[
                      if (_annual != null)
                        _PlanCard(
                          title: s.annualPlan,
                          price: _annual!.storeProduct.priceString,
                          priceSuffix: s.perYearSuffix,
                          badge: s.bestValue,
                          selected: _selected == _annual,
                          isDark: isDark,
                          onTap: () {
                            HapticFeedback.selectionClick();
                            setState(() => _selected = _annual);
                          },
                        ),
                      if (_annual != null && _lifetime != null)
                        const SizedBox(height: 10),
                      if (_lifetime != null)
                        _PlanCard(
                          title: s.lifetimePlan,
                          price: _lifetime!.storeProduct.priceString,
                          subtitle: s.payOnceForever,
                          selected: _selected == _lifetime,
                          isDark: isDark,
                          onTap: () {
                            HapticFeedback.selectionClick();
                            setState(() => _selected = _lifetime);
                          },
                        ),
                      const SizedBox(height: 20),
                      SizedBox(
                        width: double.infinity,
                        height: 54,
                        child: ElevatedButton(
                          onPressed: (_purchasing || _selected == null)
                              ? null
                              : _purchase,
                          style: ElevatedButton.styleFrom(
                            backgroundColor:
                                isDark ? Colors.white : Colors.black,
                            foregroundColor:
                                isDark ? Colors.black : Colors.white,
                            elevation: 0,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                          ),
                          child: _purchasing
                              ? CupertinoActivityIndicator(
                                  color: isDark ? Colors.black : Colors.white)
                              : Text(
                                  s.continueLabel,
                                  style: const TextStyle(
                                    fontSize: 17,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                        ),
                      ),
                      Center(
                        child: CupertinoButton(
                          onPressed: _purchasing ? null : _restore,
                          child: Text(
                            s.restorePurchase,
                            style: const TextStyle(
                              fontSize: 14,
                              color: Color(0xFF8E8E93),
                            ),
                          ),
                        ),
                      ),
                      // 자동갱신/1회결제 고지 (App Store 3.1.2)
                      Text(
                        _selected == _lifetime
                            ? s.lifetimeDisclosure
                            : s.annualDisclosure,
                        style: const TextStyle(
                          fontSize: 12,
                          color: Color(0xFF8E8E93),
                          height: 1.5,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ],
                    const SizedBox(height: 14),
                    // 약관 · 개인정보 링크 (App Store 3.1.2)
                    Center(
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          _LegalLink(
                            text: s.termsOfUse,
                            url: AppConstants.termsOfServiceUrl,
                          ),
                          const Text(
                            '  ·  ',
                            style: TextStyle(
                                fontSize: 12, color: Color(0xFF8E8E93)),
                          ),
                          _LegalLink(
                            text: s.privacyPolicy,
                            url: AppConstants.privacyPolicyUrl,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildLoadFailed(bool isDark, S s) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 26),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF2C2C2E) : const Color(0xFFF2F2F7),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: [
          const Icon(
            CupertinoIcons.wifi_exclamationmark,
            size: 26,
            color: Color(0xFF8E8E93),
          ),
          const SizedBox(height: 10),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Text(
              s.couldNotLoadPrices,
              style: TextStyle(
                fontSize: 15,
                height: 1.4,
                color: isDark ? Colors.white70 : const Color(0xFF636366),
              ),
              textAlign: TextAlign.center,
            ),
          ),
          const SizedBox(height: 2),
          CupertinoButton(
            onPressed: _loadPackages,
            child: Text(
              s.retry,
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w600,
                color: isDark ? const Color(0xFF0091FF) : const Color(0xFF0088FF),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _FeatureRow extends StatelessWidget {
  final IconData icon;
  final String text;
  final bool isDark;

  const _FeatureRow({
    required this.icon,
    required this.text,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Icon(icon, size: 22, color: const Color(0xFFFFCC00)),
          const SizedBox(width: 14),
          Expanded(
            child: Text(
              text,
              style: TextStyle(
                fontSize: 16,
                color: isDark ? Colors.white : Colors.black,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PlanCard extends StatelessWidget {
  final String title;
  final String price;
  final String? priceSuffix;
  final String? subtitle;
  final String? badge;
  final bool selected;
  final bool isDark;
  final VoidCallback onTap;

  const _PlanCard({
    required this.title,
    required this.price,
    this.priceSuffix,
    this.subtitle,
    this.badge,
    required this.selected,
    required this.isDark,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final accent = isDark ? Colors.white : Colors.black;
    return Semantics(
      label: '$title $price${priceSuffix ?? ''}',
      button: true,
      selected: selected,
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          curve: Curves.easeOut,
          width: double.infinity,
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: isDark ? const Color(0xFF2C2C2E) : const Color(0xFFF2F2F7),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: selected ? accent : Colors.transparent,
              width: 1.5,
            ),
          ),
          child: Row(
            children: [
              Icon(
                selected
                    ? CupertinoIcons.checkmark_circle_fill
                    : CupertinoIcons.circle,
                size: 22,
                color: selected ? accent : const Color(0xFF8E8E93),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          title,
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w600,
                            color: isDark ? Colors.white : Colors.black,
                          ),
                        ),
                        if (badge != null) ...[
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 7, vertical: 2),
                            decoration: BoxDecoration(
                              color: const Color(0xFFFF9500),
                              borderRadius: BorderRadius.circular(5),
                            ),
                            child: Text(
                              badge!,
                              style: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                    if (subtitle != null) ...[
                      const SizedBox(height: 3),
                      Text(
                        subtitle!,
                        style: const TextStyle(
                          fontSize: 13,
                          color: Color(0xFF8E8E93),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              Text.rich(
                TextSpan(
                  text: price,
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.3,
                    fontFeatures: const [FontFeature.tabularFigures()],
                    color: isDark ? Colors.white : Colors.black,
                  ),
                  children: [
                    if (priceSuffix != null)
                      TextSpan(
                        text: priceSuffix,
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w400,
                          color: Color(0xFF8E8E93),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _LegalLink extends StatelessWidget {
  final String text;
  final String url;

  const _LegalLink({required this.text, required this.url});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => launchUrl(
        Uri.parse(url),
        mode: LaunchMode.externalApplication,
      ),
      child: Text(
        text,
        style: const TextStyle(
          fontSize: 12,
          color: Color(0xFF8E8E93),
          decoration: TextDecoration.underline,
          decorationColor: Color(0xFF8E8E93),
        ),
      ),
    );
  }
}
