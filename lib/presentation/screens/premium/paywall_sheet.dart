import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import '../../widgets/ink_widgets.dart';
import '../../../core/theme/app_colors.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:purchases_flutter/purchases_flutter.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/utils/snackbar_utils.dart';
import '../../../data/services/premium_service.dart';
import '../../../l10n/app_localizations.dart';
import '../../providers/premium_provider.dart';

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

    final c = AppInk.of(context);

    return Container(
      decoration: BoxDecoration(
        color: c.paper,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
      ),
      clipBehavior: Clip.antiAlias,
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SheetGrabber(),
              // 제목 줄: 왼쪽 큰 제목, 오른쪽 닫기
              Padding(
                padding: const EdgeInsets.fromLTRB(kGutter, 8, 12, 0),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'LINKDROP PRO',
                            style: InkType.label(c.accent)
                                .copyWith(letterSpacing: 1.2),
                          ),
                          const SizedBox(height: 10),
                          Text(s.upgradeToPro, style: InkType.display(c.ink)),
                          const SizedBox(height: 8),
                          Text(
                            widget.contextMessage ?? s.proSubtitle,
                            style: InkType.body(c.ink2),
                          ),
                        ],
                      ),
                    ),
                    HeaderIconButton(
                      icon: CupertinoIcons.xmark,
                      semanticLabel: s.close,
                      onTap: () => Navigator.pop(context),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: kGutter),
                child: Container(height: 1, color: c.ink),
              ),

              // ── 하단: 기능 + 플랜 ──
              Padding(
                padding: const EdgeInsets.fromLTRB(kGutter, 0, kGutter, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _FeatureRow(
                      icon: CupertinoIcons.infinite,
                      text: s.proFeatureUnlimitedLinks,
                      isDark: isDark,
                    ),
                    _FeatureRow(
                      icon: CupertinoIcons.checkmark_square,
                      text: s.proFeatureMultiSelect,
                      isDark: isDark,
                    ),
                    _FeatureRow(
                      icon: CupertinoIcons.tag,
                      text: s.proFeatureTags,
                      isDark: isDark,
                    ),
                    _FeatureRow(
                      icon: CupertinoIcons.link,
                      text: s.proFeatureDeadLinkCheck,
                      isDark: isDark,
                    ),
                    _FeatureRow(
                      icon: CupertinoIcons.cloud_upload,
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
                                isDark ? const Color(0xFFF2F2F3) : const Color(0xFF0A0A0A),
                            foregroundColor:
                                isDark ? const Color(0xFF0B0B0D) : const Color(0xFFFFFFFF),
                            elevation: 0,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8),
                            ),
                          ),
                          child: _purchasing
                              ? CupertinoActivityIndicator(
                                  color: isDark ? const Color(0xFF0B0B0D) : const Color(0xFFFFFFFF))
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
                              color: Color(0xFF85858B),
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
                          color: Color(0xFF85858B),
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
                                fontSize: 12, color: Color(0xFF85858B)),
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
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppInk.of(context).line),
      ),
      child: Column(
        children: [
          const Icon(
            CupertinoIcons.wifi_exclamationmark,
            size: 26,
            color: Color(0xFF85858B),
          ),
          const SizedBox(height: 10),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Text(
              s.couldNotLoadPrices,
              style: TextStyle(
                fontSize: 15,
                height: 1.4,
                color: isDark ? Colors.white70 : const Color(0xFF6B6B70),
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
                color: AppInk.of(context).accent,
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
    final c = AppInk.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 13),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: c.line)),
      ),
      child: Row(
        children: [
          Icon(icon, size: 20, color: c.ink),
          const SizedBox(width: 14),
          Expanded(child: Text(text, style: InkType.body(c.ink))),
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
    final accent = isDark ? const Color(0xFFF2F2F3) : const Color(0xFF0A0A0A);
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
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
          decoration: BoxDecoration(
            color: Colors.transparent,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: selected ? accent : AppInk.of(context).line,
              width: selected ? 1.5 : 1,
            ),
          ),
          child: Row(
            children: [
              Icon(
                selected
                    ? CupertinoIcons.checkmark_circle_fill
                    : CupertinoIcons.circle,
                size: 22,
                color: selected ? accent : const Color(0xFF85858B),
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
                            color: isDark ? const Color(0xFFF2F2F3) : const Color(0xFF0A0A0A),
                          ),
                        ),
                        if (badge != null) ...[
                          const SizedBox(width: 8),
                          Container(
                            child: Text(
                              badge!,
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: AppInk.of(context).accent,
                                decoration: TextDecoration.underline,
                                decorationColor: AppInk.of(context).accent,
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
                          color: Color(0xFF85858B),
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
                    color: isDark ? const Color(0xFFF2F2F3) : const Color(0xFF0A0A0A),
                  ),
                  children: [
                    if (priceSuffix != null)
                      TextSpan(
                        text: priceSuffix,
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w400,
                          color: Color(0xFF85858B),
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
          color: Color(0xFF85858B),
          decoration: TextDecoration.underline,
          decorationColor: Color(0xFF85858B),
        ),
      ),
    );
  }
}
