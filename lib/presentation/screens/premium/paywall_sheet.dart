import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:purchases_flutter/purchases_flutter.dart';
import '../../../data/services/premium_service.dart';
import '../../../l10n/app_localizations.dart';
import '../../providers/premium_provider.dart';
import '../../widgets/star_particle_background.dart';

class PaywallSheet extends ConsumerStatefulWidget {
  const PaywallSheet({super.key});

  @override
  ConsumerState<PaywallSheet> createState() => _PaywallSheetState();
}

class _PaywallSheetState extends ConsumerState<PaywallSheet> {
  List<Package> _packages = [];
  bool _loading = true;
  bool _purchasing = false;
  bool _yearlySelected = true;

  @override
  void initState() {
    super.initState();
    _loadPackages();
  }

  Future<void> _loadPackages() async {
    final packages = await PremiumService.instance.getPackages();
    if (mounted) {
      setState(() {
        _packages = packages;
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final screenHeight = MediaQuery.of(context).size.height;
    final s = S.of(context);

    return Container(
      height: screenHeight * 0.85,
      decoration: const BoxDecoration(
        color: Color(0xFF1A1A2E),
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: SingleChildScrollView(
        child: Column(
          children: [
            // Hero area: content decides height, particles fill behind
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
                  // Particles behind everything
                  const Positioned.fill(
                    child: StarParticleBackground(height: 300),
                  ),
                  // Foreground content
                  Column(
                    children: [
                      // Handle bar + close button row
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
                          ],
                        ),
                      ),
                      // Pro icon + text
                      Padding(
                        padding: const EdgeInsets.fromLTRB(32, 28, 32, 36),
                        child: Column(
                          children: [
                            Container(
                              width: 80,
                              height: 80,
                              decoration: BoxDecoration(
                                gradient: const LinearGradient(
                                  colors: [Color(0xFFFFD700), Color(0xFFFFA500)],
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                ),
                                borderRadius: BorderRadius.circular(20),
                                boxShadow: [
                                  BoxShadow(
                                    color: const Color(0xFFFFD700).withOpacity(0.4),
                                    blurRadius: 24,
                                    spreadRadius: 2,
                                  ),
                                ],
                              ),
                              child: const Icon(
                                CupertinoIcons.star_fill,
                                size: 40,
                                color: Colors.white,
                              ),
                            ),
                            const SizedBox(height: 24),
                            Text(
                              s.upgradeToPro,
                              style: const TextStyle(
                                fontSize: 28,
                                fontWeight: FontWeight.bold,
                                color: Colors.white,
                              ),
                              textAlign: TextAlign.center,
                            ),
                            const SizedBox(height: 8),
                            Text(
                              s.proSubtitle,
                              style: TextStyle(
                                fontSize: 16,
                                color: Colors.white.withOpacity(0.7),
                                height: 1.4,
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
            // Bottom section: features + pricing
            Container(
              width: double.infinity,
              color: isDark ? const Color(0xFF1C1C1E) : Colors.white,
              padding: const EdgeInsets.fromLTRB(32, 28, 32, 0),
              child: Column(
                children: [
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
                    icon: CupertinoIcons.cloud_fill,
                    text: s.proFeatureCloud,
                    isDark: isDark,
                  ),
                  _FeatureRow(
                    icon: CupertinoIcons.doc_text_fill,
                    text: s.proFeatureExport,
                    isDark: isDark,
                  ),
                  _FeatureRow(
                    icon: CupertinoIcons.paintbrush_fill,
                    text: s.proFeatureTheme,
                    isDark: isDark,
                  ),
                  const SizedBox(height: 32),
                  // --- 준비 중 메시지 (결제 준비 완료 시 아래 주석 해제) ---
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(vertical: 24),
                    decoration: BoxDecoration(
                      color: isDark ? const Color(0xFF2C2C2E) : const Color(0xFFF2F2F7),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Column(
                      children: [
                        Icon(
                          CupertinoIcons.clock_fill,
                          size: 28,
                          color: const Color(0xFF8E8E93),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          s.purchaseNotReady,
                          style: TextStyle(
                            fontSize: 15,
                            color: isDark ? Colors.white70 : const Color(0xFF636366),
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  ),
                  // --- 가격표 (결제 준비 완료 시 주석 해제) ---
                  // if (_loading)
                  //   const Padding(
                  //     padding: EdgeInsets.all(24),
                  //     child: CircularProgressIndicator(),
                  //   )
                  // else if (_packages.isEmpty)
                  //   _buildFallbackPricing(isDark, s)
                  // else
                  //   ..._packages.map((pkg) => _buildPackageButton(pkg, isDark)),
                  // const SizedBox(height: 16),
                  // CupertinoButton(
                  //   onPressed: _purchasing
                  //       ? null
                  //       : () async {
                  //           setState(() => _purchasing = true);
                  //           final success =
                  //               await ref.read(isPremiumProvider.notifier).restore();
                  //           if (mounted) {
                  //             setState(() => _purchasing = false);
                  //             if (success) Navigator.pop(context);
                  //           }
                  //         },
                  //   child: Text(
                  //     s.restorePurchase,
                  //     style: const TextStyle(
                  //       fontSize: 14,
                  //       color: Color(0xFF8E8E93),
                  //     ),
                  //   ),
                  // ),
                  SizedBox(
                      height: MediaQuery.of(context).padding.bottom + 16),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showNotReadySnackBar(BuildContext context, S s) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(s.purchaseNotReady),
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  Widget _buildFallbackPricing(bool isDark, S s) {
    return Column(
      children: [
        _buildPricingCard(
          isDark: isDark,
          title: s.monthlyPlan,
          price: '₩1,900/${s.month}',
          onTap: () {
            setState(() => _yearlySelected = false);
            _showNotReadySnackBar(context, s);
          },
          isPopular: !_yearlySelected,
        ),
        const SizedBox(height: 10),
        _buildPricingCard(
          isDark: isDark,
          title: s.yearlyPlan,
          price: '₩12,900/${s.year}',
          badge: s.save43,
          onTap: () {
            setState(() => _yearlySelected = true);
            _showNotReadySnackBar(context, s);
          },
          isPopular: _yearlySelected,
        ),
      ],
    );
  }

  Widget _buildPricingCard({
    required bool isDark,
    required String title,
    required String price,
    String? badge,
    required VoidCallback onTap,
    required bool isPopular,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: isPopular
              ? (isDark ? Colors.white : Colors.black)
              : (isDark ? const Color(0xFF2C2C2E) : const Color(0xFFF2F2F7)),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (badge != null)
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 3),
                      margin: const EdgeInsets.only(bottom: 6),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFF9500),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        badge,
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w600,
                      color: isPopular
                          ? (isDark ? Colors.black : Colors.white)
                          : (isDark ? Colors.white : Colors.black),
                    ),
                  ),
                ],
              ),
            ),
            Text(
              price,
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.bold,
                color: isPopular
                    ? (isDark ? Colors.black : Colors.white)
                    : (isDark ? Colors.white : Colors.black),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPackageButton(Package pkg, bool isDark) {
    final isAnnual = pkg.packageType == PackageType.annual;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: SizedBox(
        width: double.infinity,
        height: 56,
        child: ElevatedButton(
          onPressed: _purchasing
              ? null
              : () async {
                  setState(() => _purchasing = true);
                  final success = await ref
                      .read(isPremiumProvider.notifier)
                      .purchase(pkg);
                  if (mounted) {
                    setState(() => _purchasing = false);
                    if (success) Navigator.pop(context);
                  }
                },
          style: ElevatedButton.styleFrom(
            backgroundColor: isAnnual
                ? (isDark ? Colors.white : Colors.black)
                : (isDark ? const Color(0xFF2C2C2E) : const Color(0xFFF2F2F7)),
            foregroundColor: isAnnual
                ? (isDark ? Colors.black : Colors.white)
                : (isDark ? Colors.white : Colors.black),
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
          ),
          child: _purchasing
              ? const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : Text(
                  '${pkg.storeProduct.title} - ${pkg.storeProduct.priceString}',
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w600,
                  ),
                ),
        ),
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
