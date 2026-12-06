import 'package:flutter/material.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../l10n/app_localizations.dart';
import '../../../core/theme/app_colors.dart';
import '../../widgets/ink_widgets.dart';
import '../../providers/settings_provider.dart';
import '../../providers/link_provider.dart';
import '../../providers/folder_provider.dart';
import '../../providers/tag_provider.dart';
import '../../../core/constants/app_constants.dart';
import 'package:uuid/uuid.dart';
import '../../../core/utils/snackbar_utils.dart';
import '../../../data/models/link_item.dart';
import '../../../data/services/backup_service.dart';
import '../../../data/services/bookmark_import_service.dart';
import '../../../data/services/export_service.dart';
import '../../../data/services/premium_service.dart';
import '../../providers/link_limit_provider.dart';
import '../../providers/premium_provider.dart';
import '../../widgets/success_overlay.dart';
import '../premium/paywall_sheet.dart';
import 'link_checker_sheet.dart';

final _packageInfoProvider = FutureProvider<PackageInfo>(
  (ref) => PackageInfo.fromPlatform(),
);

// 기존 SettingsScreen (Navigator.push 용으로 남겨둠)
class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return const SettingsSheet();
  }
}

// 바텀시트 형태의 설정 화면
class SettingsSheet extends ConsumerWidget {
  const SettingsSheet({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final themeMode = ref.watch(themeModeProvider);
    final openInExternal = ref.watch(openInExternalBrowserProvider);
    final linkCount = ref.watch(linksProvider).length;
    final packageInfo = ref.watch(_packageInfoProvider);
    final appVersion = packageInfo.whenOrNull(data: (info) => info.version) ?? '1.0.0';
    final folderCount = ref.watch(foldersProvider).length;
    final screenHeight = MediaQuery.of(context).size.height;
    final isPremium = ref.watch(isPremiumProvider);
    final icloudBackup = ref.watch(icloudBackupProvider);

    return Material(
      color: isDark ? const Color(0xFF0B0B0D) : const Color(0xFFFFFFFF),
      borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
      clipBehavior: Clip.antiAlias,
      child: SizedBox(
        height: screenHeight * 0.92,
        child: Column(
        children: [
          const SheetGrabber(),
          Padding(
            padding: const EdgeInsets.fromLTRB(kGutter, 8, 12, 12),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    S.of(context).settings,
                    style: InkType.display(AppInk.of(context).ink).copyWith(fontSize: 28),
                  ),
                ),
                HeaderIconButton(
                  icon: CupertinoIcons.xmark,
                  onTap: () => Navigator.pop(context),
                ),
              ],
            ),
          ),
          // 본문
          Expanded(
            child: ListView(
              padding: const EdgeInsets.only(top: 4),
              children: [
                // 프로필 섹션
                _buildProfileSection(context, isDark),
                
                // Pro 업그레이드 배너
                if (!isPremium)
                  _buildProBanner(context, isDark),

                // 저장 통계 (작게)
                _buildCompactStatsCard(context, ref, isDark, linkCount, folderCount),
                
                // 화면 설정
                _buildSection(
                  context,
                  isDark,
                  title: S.of(context).display,
                  children: [
                    _buildSwitchTile(
                      context,
                      isDark,
                      icon: CupertinoIcons.moon,
                      iconBgColor: const Color(0xFF6B6B70),
                      title: S.of(context).darkMode,
                      value: themeMode == ThemeMode.dark,
                      onChanged: (value) {
                        ref.read(themeModeProvider.notifier).setThemeMode(
                          value ? ThemeMode.dark : ThemeMode.light,
                        );
                      },
                    ),
                    _buildDivider(isDark),
                    _buildLanguageTile(context, isDark, ref),
                  ],
                ),
                
                // 링크 설정
                _buildSection(
                  context,
                  isDark,
                  title: S.of(context).links,
                  children: [
                    _buildSwitchTile(
                      context,
                      isDark,
                      icon: CupertinoIcons.compass,
                      iconBgColor: isDark 
                          ? const Color(0xFF1A1AFF)
                          : const Color(0xFF1A1AFF),
                      title: S.of(context).openInExternalBrowser,
                      value: openInExternal,
                      onChanged: (value) {
                        ref.read(openInExternalBrowserProvider.notifier)
                            .setOpenInExternalBrowser(value);
                      },
                    ),
                    _buildDivider(isDark),
                    _buildNavigationTile(
                      context,
                      isDark,
                      icon: CupertinoIcons.link,
                      iconBgColor: const Color(0xFFD92D20),
                      title: S.of(context).checkDeadLinks,
                      onTap: () {
                        if (!isPremium) {
                          _showPaywall(context);
                          return;
                        }
                        showModalBottomSheet(
                          context: context,
                          isScrollControlled: true,
                          backgroundColor: Colors.transparent,
                          builder: (context) => const LinkCheckerSheet(),
                        );
                      },
                    ),
                  ],
                ),
                
                // 구매 (구매 복원은 항상 노출 — App Store 3.1.1)
                _buildSection(
                  context,
                  isDark,
                  title: S.of(context).purchases,
                  children: [
                    _buildNavigationTile(
                      context,
                      isDark,
                      icon: CupertinoIcons.arrow_counterclockwise,
                      iconBgColor: const Color(0xFF1A1AFF),
                      title: S.of(context).restorePurchase,
                      onTap: () => _restorePurchases(context, ref),
                    ),
                    if (isPremium) ...[
                      _buildDivider(isDark),
                      _buildNavigationTile(
                        context,
                        isDark,
                        icon: CupertinoIcons.star,
                        iconBgColor: const Color(0xFF1A1AFF),
                        title: S.of(context).manageSubscription,
                        onTap: () => launchUrl(
                          Uri.parse(AppConstants.manageSubscriptionsUrl),
                          mode: LaunchMode.externalApplication,
                        ),
                      ),
                    ],
                  ],
                ),

                // 앱 이용 정보
                _buildSection(
                  context,
                  isDark,
                  title: S.of(context).appInfo,
                  children: [
                    _buildNavigationTile(
                      context,
                      isDark,
                      icon: CupertinoIcons.bell,
                      iconBgColor: const Color(0xFFD92D20),
                      title: S.of(context).pushNotificationSettings,
                      onTap: () {
                        Navigator.pop(context); // 바텀시트 닫기
                        Navigator.push(
                          context,
                          MaterialPageRoute(builder: (_) => const NotificationSettingsScreen()),
                        );
                      },
                    ),
                    _buildDivider(isDark),
                    _buildNavigationTile(
                      context,
                      isDark,
                      icon: CupertinoIcons.square_arrow_up,
                      iconBgColor: const Color(0xFF6B6B70),
                      title: S.of(context).exportData,
                      onTap: () => _exportData(context, ref),
                    ),
                    _buildDivider(isDark),
                    _buildNavigationTile(
                      context,
                      isDark,
                      icon: CupertinoIcons.square_arrow_down,
                      iconBgColor: const Color(0xFF1F9D55),
                      title: S.of(context).importData,
                      onTap: () => _importData(context, ref),
                    ),
                    _buildDivider(isDark),
                    _buildNavigationTile(
                      context,
                      isDark,
                      icon: CupertinoIcons.globe,
                      iconBgColor: const Color(0xFF1A1AFF),
                      title: S.of(context).importBookmarks,
                      onTap: () => _importBookmarks(context, ref),
                    ),
                    _buildDivider(isDark),
                    _buildSwitchTile(
                      context,
                      isDark,
                      icon: CupertinoIcons.cloud_upload,
                      iconBgColor: const Color(0xFF1A1AFF),
                      title: S.of(context).icloudBackup,
                      value: isPremium && icloudBackup,
                      onChanged: (value) {
                        if (!isPremium) {
                          _showPaywall(context);
                          return;
                        }
                        ref.read(icloudBackupProvider.notifier).set(value);
                        if (value) _backupNow(context, ref);
                      },
                    ),
                    if (isPremium) ...[
                      _buildDivider(isDark),
                      _buildNavigationTile(
                        context,
                        isDark,
                        icon: CupertinoIcons.cloud_download,
                        iconBgColor: const Color(0xFF1F9D55),
                        title: S.of(context).icloudRestore,
                        onTap: () => _restoreFromICloud(context, ref),
                      ),
                    ],
                  ],
                ),
                
                // 고객지원
                _buildSection(
                  context,
                  isDark,
                  title: S.of(context).support,
                  children: [
                    _buildNavigationTile(
                      context,
                      isDark,
                      icon: CupertinoIcons.news,
                      iconBgColor: const Color(0xFF1F9D55),
                      title: S.of(context).announcements,
                      onTap: () {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(S.of(context).comingSoon),
                            behavior: SnackBarBehavior.floating,
                          ),
                        );
                      },
                    ),
                    _buildDivider(isDark),
                    _buildNavigationTile(
                      context,
                      isDark,
                      icon: CupertinoIcons.bubble_left,
                      iconBgColor: const Color(0xFF00C7BE),
                      title: S.of(context).contactUs,
                      onTap: () => _sendFeedback(context),
                    ),
                    _buildDivider(isDark),
                    _buildNavigationTile(
                      context,
                      isDark,
                      icon: CupertinoIcons.doc_text,
                      iconBgColor: const Color(0xFF85858B),
                      title: S.of(context).openSourceLicenses,
                      onTap: () => showLicensePage(
                        context: context,
                        applicationName: AppConstants.appName,
                        applicationVersion: appVersion,
                      ),
                    ),
                  ],
                ),
                
                const SizedBox(height: 48),
                
                // 앱 아이콘 + Linkdrop (탭하면 바텀시트)
                Center(
                  child: GestureDetector(
                    onTap: () => _showAboutSheet(context, isDark),
                    child: Column(
                      children: [
                        // 앱 아이콘
                        Container(
                          width: 64,
                          height: 64,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(16),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withOpacity(0.15),
                                blurRadius: 12,
                                offset: const Offset(0, 4),
                              ),
                            ],
                          ),
                          clipBehavior: Clip.antiAlias,
                          child: Image.asset(
                            'assets/image/icon2_final.png',
                            fit: BoxFit.cover,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          'Linkdrop',
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w600,
                            color: isDark ? const Color(0xFFF2F2F3) : const Color(0xFF0A0A0A),
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${S.of(context).version} $appVersion',
                          style: TextStyle(
                            fontSize: 13,
                            color: const Color(0xFF85858B),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                SizedBox(height: MediaQuery.of(context).padding.bottom + 48),
              ],
            ),
          ),
        ],
        ),
      ),
    );
  }

  Widget _buildProBanner(BuildContext context, bool isDark) {
    return GestureDetector(
      onTap: () => _showPaywall(context),
      child: Container(
        margin: const EdgeInsets.fromLTRB(kGutter, 4, kGutter, 12),
        decoration: BoxDecoration(
          color: const Color(0xFF0A0A0A),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: isDark ? const Color(0xFF2E2E33) : const Color(0xFF0A0A0A),
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: Stack(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 18, 16, 18),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          S.of(context).upgradeToPro,
                          style: const TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          S.of(context).proSubtitle,
                          style: TextStyle(
                            fontSize: 13,
                            color: Colors.white.withOpacity(0.7),
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                  const Icon(CupertinoIcons.chevron_right,
                      color: Colors.white70, size: 18),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showPaywall(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => const PaywallSheet(),
    );
  }

  Future<void> _restorePurchases(BuildContext context, WidgetRef ref) async {
    final s = S.of(context);
    final outcome = await ref.read(isPremiumProvider.notifier).restore();
    if (!context.mounted) return;
    switch (outcome) {
      case RestoreOutcome.restored:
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

  Widget _buildProfileSection(BuildContext context, bool isDark) {
    return const SizedBox.shrink();
  }

  Widget _buildCompactStatsCard(BuildContext context, WidgetRef ref, bool isDark, int linkCount, int folderCount) {
    final limit = ref.watch(linkLimitProvider);
    final c = AppInk.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(kGutter, 12, kGutter, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: _buildStatItem(isDark, '$linkCount', S.of(context).savedLinks)),
              Expanded(child: _buildStatItem(isDark, '$folderCount', S.of(context).folders)),
            ],
          ),
          // 무료 티어 사용량 (탭 → 페이월)
          if (!limit.isPremium) ...[
            const SizedBox(height: 18),
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => _showPaywall(context),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  LinearProgressIndicator(
                    value: (limit.count / limit.limit).clamp(0.0, 1.0),
                    minHeight: 2,
                    backgroundColor: c.line,
                    valueColor: AlwaysStoppedAnimation(
                      limit.isNearLimit ? c.accent : c.ink,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    S.of(context).linkUsage(limit.count, limit.limit),
                    style: InkType.meta(c.ink2),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildStatItem(bool isDark, String value, String label) {
    final c = isDark ? AppInk.dark : AppInk.light;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(value, style: InkType.numeral(c.ink, size: 40).copyWith(fontWeight: FontWeight.w700, letterSpacing: -1.5)),
        const SizedBox(height: 4),
        Text(label, style: InkType.meta(c.ink2)),
      ],
    );
  }

  Widget _buildSection(BuildContext context, bool isDark, {
    required String title,
    required List<Widget> children,
  }) {
    final c = AppInk.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(kGutter, 36, kGutter, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: InkType.label(c.ink3)),
          const SizedBox(height: 10),
          const Hairline(),
          ...children,
          const Hairline(),
        ],
      ),
    );
  }

  Widget _buildLanguageTile(BuildContext context, bool isDark, WidgetRef ref) {
    final currentLocale = ref.watch(localeProvider);
    final s = S.of(context);

    String currentLabel;
    if (currentLocale == null) {
      currentLabel = s.systemDefault;
    } else if (currentLocale.languageCode == 'en') {
      currentLabel = s.english;
    } else {
      currentLabel = s.korean;
    }

    return GestureDetector(
      onTap: () {
        showCupertinoModalPopup(
          context: context,
          builder: (_) => CupertinoActionSheet(
            title: Text(s.language),
            actions: [
              CupertinoActionSheetAction(
                onPressed: () {
                  ref.read(localeProvider.notifier).setLocale(null);
                  Navigator.pop(context);
                },
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(s.systemDefault),
                    if (currentLocale == null) ...[
                      const SizedBox(width: 8),
                      const Icon(CupertinoIcons.checkmark, size: 16),
                    ],
                  ],
                ),
              ),
              CupertinoActionSheetAction(
                onPressed: () {
                  ref.read(localeProvider.notifier).setLocale(const Locale('ko'));
                  Navigator.pop(context);
                },
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Text('한국어'),
                    if (currentLocale?.languageCode == 'ko') ...[
                      const SizedBox(width: 8),
                      const Icon(CupertinoIcons.checkmark, size: 16),
                    ],
                  ],
                ),
              ),
              CupertinoActionSheetAction(
                onPressed: () {
                  ref.read(localeProvider.notifier).setLocale(const Locale('en'));
                  Navigator.pop(context);
                },
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Text('English'),
                    if (currentLocale?.languageCode == 'en') ...[
                      const SizedBox(width: 8),
                      const Icon(CupertinoIcons.checkmark, size: 16),
                    ],
                  ],
                ),
              ),
            ],
            cancelButton: CupertinoActionSheetAction(
              onPressed: () => Navigator.pop(context),
              child: Text(s.cancel),
            ),
          ),
        );
      },
      child: Container(
        color: Colors.transparent,
        padding: const EdgeInsets.symmetric(vertical: 16),
        child: Row(
          children: [
            SizedBox(
              width: 26,
              child: Icon(
                CupertinoIcons.globe,
                size: 21,
                color: isDark ? const Color(0xFFF2F2F3) : const Color(0xFF0A0A0A),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                s.language,
                style: TextStyle(
                  fontSize: 16,
                  color: isDark ? const Color(0xFFF2F2F3) : const Color(0xFF0A0A0A),
                ),
              ),
            ),
            Text(
              currentLabel,
              style: const TextStyle(fontSize: 15, color: Color(0xFF85858B)),
            ),
            const SizedBox(width: 4),
            const Icon(CupertinoIcons.chevron_right, size: 14, color: Color(0xFF85858B)),
          ],
        ),
      ),
    );
  }

  Widget _buildSwitchTile(BuildContext context, bool isDark, {
    required IconData icon,
    required Color iconBgColor,
    required String title,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        children: [
          SizedBox(
            width: 26,
            child: Icon(
              icon,
              size: 21,
              color: isDark ? const Color(0xFFF2F2F3) : const Color(0xFF0A0A0A),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              title,
              style: TextStyle(
                fontSize: 16,
                color: isDark ? const Color(0xFFF2F2F3) : const Color(0xFF0A0A0A),
              ),
            ),
          ),
          CupertinoSwitch(
            value: value,
            activeColor: const Color(0xFF1A1AFF), // iOS 초록색 (다크 모드) RGB(48,209,88)
            onChanged: onChanged,
          ),
        ],
      ),
    );
  }

  Widget _buildNavigationTile(BuildContext context, bool isDark, {
    required IconData icon,
    required Color iconBgColor,
    required String title,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 16),
        child: Row(
          children: [
            SizedBox(
              width: 26,
              child: Icon(
                icon,
                size: 21,
                color: isDark ? const Color(0xFFF2F2F3) : const Color(0xFF0A0A0A),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                title,
                style: TextStyle(
                  fontSize: 16,
                  color: isDark ? const Color(0xFFF2F2F3) : const Color(0xFF0A0A0A),
                ),
              ),
            ),
            Icon(
              CupertinoIcons.chevron_right,
              size: 16,
              color: const Color(0xFF85858B), // iOS systemGray
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDivider(bool isDark) {
    return Container(
      height: 1,
      color: (isDark ? AppInk.dark : AppInk.light).line,
    );
  }

  Future<void> _exportData(BuildContext context, WidgetRef ref) async {
    try {
      final links = ref.read(linksProvider);
      final folders = ref.read(foldersProvider);
      final tags = ref.read(tagsProvider);

      final box = context.findRenderObject() as RenderBox?;
      final origin = box != null
          ? box.localToGlobal(Offset.zero) & box.size
          : Rect.fromLTWH(0, 0, MediaQuery.of(context).size.width, 80);

      final shared = await ExportService().exportData(
        links: links,
        folders: folders,
        tags: tags,
        subject: S.of(context).exportSubject,
        sharePositionOrigin: origin,
      );
      if (shared && context.mounted) {
        showSuccessOverlay(context, S.of(context).exportSuccess);
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(S.of(context).exportFailed),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  Future<void> _backupNow(BuildContext context, WidgetRef ref) async {
    final s = S.of(context);
    final json = ExportService().buildBackupJson(
      links: ref.read(linksProvider),
      folders: ref.read(foldersProvider),
      tags: ref.read(tagsProvider),
    );
    final ok = await BackupService().backup(json);
    if (context.mounted) {
      showIOSSnackBar(
        context,
        ok ? s.backupDone : s.backupFailed,
        icon: ok ? CupertinoIcons.cloud_upload : CupertinoIcons.exclamationmark_circle,
      );
    }
  }

  Future<void> _restoreFromICloud(BuildContext context, WidgetRef ref) async {
    final s = S.of(context);
    final service = ExportService();

    final jsonString = await BackupService().restore();
    if (!context.mounted) return;
    if (jsonString == null) {
      showIOSSnackBar(context, s.noBackupFound);
      return;
    }

    try {
      final stats = service.parseAndValidate(jsonString);
      final confirmed = await showCupertinoDialog<bool>(
        context: context,
        builder: (ctx) => CupertinoAlertDialog(
          title: Text(s.icloudRestore),
          content:
              Text(s.importConfirm(stats.folders, stats.links, stats.tags)),
          actions: [
            CupertinoDialogAction(
              isDefaultAction: true,
              onPressed: () => Navigator.pop(ctx, false),
              child: Text(s.cancel),
            ),
            CupertinoDialogAction(
              onPressed: () => Navigator.pop(ctx, true),
              child: Text(s.confirm),
            ),
          ],
        ),
      );
      if (confirmed != true || !context.mounted) return;

      final parsed = service.parseData(jsonString);
      await ref.read(foldersProvider.notifier).importFolders(parsed.folders);
      await ref.read(linksProvider.notifier).importLinks(parsed.links);
      await ref.read(tagsProvider.notifier).importTags(parsed.tags);

      if (context.mounted) {
        showSuccessOverlay(context, s.importSuccess);
      }
    } catch (_) {
      if (context.mounted) {
        showIOSSnackBar(context, s.importFailed);
      }
    }
  }

  Future<void> _importBookmarks(BuildContext context, WidgetRef ref) async {
    final s = S.of(context);
    final service = BookmarkImportService();

    try {
      final file = await service.pickBookmarkFile();
      if (file == null) return;

      final bookmarks = await service.parseFile(file);
      final linksNotifier = ref.read(linksProvider.notifier);
      final metadataService = ref.read(metadataServiceProvider);

      // 중복 제거 (기존 저장분 + 파일 내 중복)
      final seen = <String>{};
      final fresh = <ImportedBookmark>[];
      for (final b in bookmarks) {
        final normalized = metadataService.normalizeUrl(b.url);
        if (seen.contains(normalized)) continue;
        if (linksNotifier.findByUrl(normalized) != null) continue;
        seen.add(normalized);
        fresh.add(b);
      }

      if (!context.mounted) return;
      if (fresh.isEmpty) {
        showIOSSnackBar(context, s.nothingToImport);
        return;
      }

      final confirmed = await showCupertinoDialog<bool>(
        context: context,
        builder: (ctx) => CupertinoAlertDialog(
          title: Text(s.importBookmarks),
          content: Text(s.nLinksImported(fresh.length)),
          actions: [
            CupertinoDialogAction(
              isDefaultAction: true,
              onPressed: () => Navigator.pop(ctx, false),
              child: Text(s.cancel),
            ),
            CupertinoDialogAction(
              onPressed: () => Navigator.pop(ctx, true),
              child: Text(s.confirm),
            ),
          ],
        ),
      );
      if (confirmed != true || !context.mounted) return;

      // 폴더명 → id 매핑 (기존 폴더 재사용, 없으면 생성)
      final foldersNotifier = ref.read(foldersProvider.notifier);
      final folderIdByName = <String, String>{
        for (final f in ref.read(foldersProvider)) f.name: f.id,
      };
      var colorIndex = 0;
      for (final b in fresh) {
        final name = b.folder;
        if (name == null || name.isEmpty) continue;
        if (folderIdByName.containsKey(name)) continue;
        await foldersNotifier.addFolder(
          name: name,
          colorValue:
              FolderColors.getColor(colorIndex++).toARGB32(),
        );
        for (final f in ref.read(foldersProvider)) {
          folderIdByName[f.name] = f.id;
        }
      }

      // LinkItem 일괄 생성 — 임포트는 메타데이터 페칭 없이 빠르게 (제한 게이트 미적용)
      const uuid = Uuid();
      final now = DateTime.now();
      final items = <LinkItem>[
        for (final b in fresh)
          LinkItem(
            id: uuid.v4(),
            url: metadataService.normalizeUrl(b.url),
            title: b.title,
            folderId: (b.folder != null && folderIdByName.containsKey(b.folder))
                ? folderIdByName[b.folder]!
                : AppConstants.defaultFolderId,
            createdAt: now,
            domain: metadataService.extractDomain(b.url),
          ),
      ];
      await ref.read(linksProvider.notifier).importLinks(items);

      if (context.mounted) {
        showSuccessOverlay(context, s.nLinksImported(items.length));
      }
    } catch (e) {
      if (context.mounted) {
        showIOSSnackBar(context, s.importFailed);
      }
    }
  }

  Future<void> _importData(BuildContext context, WidgetRef ref) async {
    final s = S.of(context);
    final service = ExportService();

    try {
      final jsonString = await service.pickJsonFile();
      if (jsonString == null) return;

      final stats = service.parseAndValidate(jsonString);

      if (!context.mounted) return;

      final confirmed = await showCupertinoDialog<bool>(
        context: context,
        builder: (ctx) => CupertinoAlertDialog(
          title: Text(s.importData),
          content: Text(s.importConfirm(stats.folders, stats.links, stats.tags)),
          actions: [
            CupertinoDialogAction(
              isDefaultAction: true,
              onPressed: () => Navigator.pop(ctx, false),
              child: Text(s.cancel),
            ),
            CupertinoDialogAction(
              onPressed: () => Navigator.pop(ctx, true),
              child: Text(s.confirm),
            ),
          ],
        ),
      );

      if (confirmed != true || !context.mounted) return;

      final parsed = service.parseData(jsonString);

      await ref.read(foldersProvider.notifier).importFolders(parsed.folders);
      await ref.read(linksProvider.notifier).importLinks(parsed.links);
      await ref.read(tagsProvider.notifier).importTags(parsed.tags);

      if (context.mounted) {
        showSuccessOverlay(context, s.importSuccess);
      }
    } on FormatException {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(s.invalidFileFormat),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(s.importFailed),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  Future<void> _sendFeedback(BuildContext context) async {
    final uri = Uri.parse('mailto:support@linkdrop.app?subject=${Uri.encodeComponent(S.of(context).inquirySubject)}');
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri);
    }
  }

  void _showAboutSheet(BuildContext context, bool isDark) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => _AboutSheet(isDark: isDark),
    );
  }
}

class _AboutSheet extends StatelessWidget {
  final bool isDark;

  const _AboutSheet({required this.isDark});

  @override
  Widget build(BuildContext context) {
    // 화면 높이의 90%까지 올라오게
    final screenHeight = MediaQuery.of(context).size.height;
    final sheetHeight = screenHeight * 0.9;

    return Container(
      height: sheetHeight,
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF161618) : const Color(0xFFF5F5F6),
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(
        children: [
          // 핸들 바
          Container(
            width: 40,
            height: 4,
            margin: const EdgeInsets.only(top: 12),
            decoration: BoxDecoration(
              color: const Color(0xFF85858B).withOpacity(0.3),
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          // 닫기 버튼
          Align(
            alignment: Alignment.topRight,
            child: Padding(
              padding: const EdgeInsets.only(right: 16, top: 8),
              child: GestureDetector(
                onTap: () => Navigator.pop(context),
                child: Container(
                  width: 30,
                  height: 30,
                  decoration: BoxDecoration(
                    color: isDark
                        ? const Color(0xFF2E2E33)
                        : const Color(0xFFE6E6E8),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    CupertinoIcons.xmark,
                    size: 14,
                    color: isDark ? const Color(0xFFF2F2F3) : const Color(0xFF0A0A0A),
                  ),
                ),
              ),
            ),
          ),
          // 스크롤 가능한 콘텐츠
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 32),
              child: Column(
                children: [
                  const SizedBox(height: 16),
                  // 앱 아이콘
                  Container(
                    width: 80,
                    height: 80,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.15),
                          blurRadius: 16,
                          offset: const Offset(0, 6),
                        ),
                      ],
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: Image.asset(
                      'assets/image/icon2_final.png',
                      fit: BoxFit.cover,
                    ),
                  ),
                  const SizedBox(height: 20),
                  // 인사말 제목
                  Text(
                    S.of(context).aboutGreeting,
                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      color: isDark ? const Color(0xFFF2F2F3) : const Color(0xFF0A0A0A),
                      height: 1.3,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 20),
                  // 인사말 본문
                  Text(
                    S.of(context).aboutBody,
                    style: TextStyle(
                      fontSize: 16,
                      height: 1.6,
                      color: isDark
                          ? Colors.white.withOpacity(0.8)
                          : Colors.black.withOpacity(0.7),
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 40),
                  // 리뷰 남기기 섹션
                  _buildActionSection(
                    context,
                    title: S.of(context).likeApp,
                    subtitle: S.of(context).leaveReview,
                    buttonLabel: S.of(context).writeReview,
                    onPressed: () {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(S.of(context).comingSoon),
                          behavior: SnackBarBehavior.floating,
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: 24),
                  // 이메일 보내기 섹션
                  _buildActionSection(
                    context,
                    title: S.of(context).haveIdeas,
                    subtitle: S.of(context).sendEmailSubtitle,
                    buttonLabel: S.of(context).sendEmail,
                    isOutlined: true,
                    onPressed: () async {
                      Navigator.pop(context);
                      final uri = Uri.parse('mailto:support@linkdrop.app?subject=${Uri.encodeComponent(S.of(context).feedbackSubject)}');
                      if (await canLaunchUrl(uri)) {
                        await launchUrl(uri);
                      }
                    },
                  ),
                  const SizedBox(height: 32),
                  // 개인정보 보호정책 / 이용약관
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      GestureDetector(
                        onTap: () async {
                          final uri = Uri.parse(AppConstants.privacyPolicyUrl);
                          if (await canLaunchUrl(uri)) {
                            await launchUrl(uri, mode: LaunchMode.externalApplication);
                          }
                        },
                        child: Text(
                          S.of(context).privacyPolicy,
                          style: TextStyle(
                            fontSize: 13,
                            color: const Color(0xFF85858B),
                            decoration: TextDecoration.underline,
                            decorationColor: const Color(0xFF85858B),
                          ),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        child: Text(
                          '·',
                          style: TextStyle(
                            fontSize: 13,
                            color: const Color(0xFF85858B),
                          ),
                        ),
                      ),
                      GestureDetector(
                        onTap: () async {
                          final uri = Uri.parse(AppConstants.termsOfServiceUrl);
                          if (await canLaunchUrl(uri)) {
                            await launchUrl(uri, mode: LaunchMode.externalApplication);
                          }
                        },
                        child: Text(
                          S.of(context).termsOfService,
                          style: TextStyle(
                            fontSize: 13,
                            color: const Color(0xFF85858B),
                            decoration: TextDecoration.underline,
                            decorationColor: const Color(0xFF85858B),
                          ),
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: MediaQuery.of(context).padding.bottom + 32),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActionSection(
    BuildContext context, {
    required String title,
    required String subtitle,
    required String buttonLabel,
    required VoidCallback onPressed,
    bool isOutlined = false,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: isDark
            ? const Color(0xFF202024)
            : const Color(0xFFFFFFFF),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: [
          Text(
            title,
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w600,
              color: isDark ? const Color(0xFFF2F2F3) : const Color(0xFF0A0A0A),
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 8),
          Text(
            subtitle,
            style: TextStyle(
              fontSize: 14,
              height: 1.5,
              color: const Color(0xFF85858B),
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 20),
          SizedBox(
            width: double.infinity,
            height: 52,
            child: isOutlined
                ? OutlinedButton(
                    onPressed: onPressed,
                    style: OutlinedButton.styleFrom(
                      foregroundColor: isDark ? const Color(0xFFF2F2F3) : const Color(0xFF0A0A0A),
                      side: BorderSide(
                        color: isDark
                            ? const Color(0xFF46464C)
                            : const Color(0xFFD4D4D8),
                        width: 1.5,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: Text(
                      buttonLabel,
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  )
                : ElevatedButton(
                    onPressed: onPressed,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: isDark ? const Color(0xFFF2F2F3) : const Color(0xFF0A0A0A),
                      foregroundColor: isDark ? const Color(0xFF0B0B0D) : const Color(0xFFFFFFFF),
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: Text(
                      buttonLabel,
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}

class NotificationSettingsScreen extends ConsumerStatefulWidget {
  const NotificationSettingsScreen({super.key});

  @override
  ConsumerState<NotificationSettingsScreen> createState() => _NotificationSettingsScreenState();
}

class _NotificationSettingsScreenState extends ConsumerState<NotificationSettingsScreen> {
  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final notifEnabled = ref.watch(notificationsEnabledProvider);
    final linkReminder = ref.watch(linkReminderProvider);
    final appUpdates = ref.watch(appUpdatesProvider);

    return Scaffold(
      backgroundColor: isDark ? const Color(0xFF0B0B0D) : const Color(0xFFFFFFFF),
      appBar: AppBar(
        backgroundColor: isDark ? const Color(0xFF0B0B0D) : const Color(0xFFFFFFFF),
        elevation: 0,
        scrolledUnderElevation: 0,
        leading: IconButton(
          icon: const Icon(CupertinoIcons.back),
          constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          S.of(context).pushNotificationSettings,
          style: TextStyle(fontSize: 20, fontWeight: FontWeight.w600),
        ),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
          children: [
            // 알림 활성화 메인 스위치
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              decoration: BoxDecoration(
                color: isDark ? const Color(0xFF161618) : const Color(0xFFF5F5F6),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  Container(
                    width: 32,
                    height: 32,
                    decoration: BoxDecoration(
                      color: const Color(0xFFD92D20),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Icon(
                      CupertinoIcons.bell_fill,
                      size: 18,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          S.of(context).enableNotifications,
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w600,
                            color: isDark ? const Color(0xFFF2F2F3) : const Color(0xFF0A0A0A),
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          S.of(context).enableNotificationsSubtitle,
                          style: TextStyle(
                            fontSize: 13,
                            color: const Color(0xFF85858B),
                          ),
                        ),
                      ],
                    ),
                  ),
                  CupertinoSwitch(
                    value: notifEnabled,
                    activeColor: const Color(0xFF1A1AFF),
                    onChanged: (value) {
                      ref.read(notificationsEnabledProvider.notifier).set(value);
                      if (!value) {
                        ref.read(linkReminderProvider.notifier).set(false);
                        ref.read(appUpdatesProvider.notifier).set(false);
                      }
                    },
                  ),
                ],
              ),
            ),

            const SizedBox(height: 24),

            // 섹션 제목
            Padding(
              padding: const EdgeInsets.only(left: 4, bottom: 8),
              child: Text(
                S.of(context).notificationTypes,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                  color: const Color(0xFF85858B),
                ),
              ),
            ),

            // 세부 알림 설정
            AnimatedOpacity(
              opacity: notifEnabled ? 1.0 : 0.4,
              duration: const Duration(milliseconds: 200),
              child: IgnorePointer(
                ignoring: !notifEnabled,
                child: Container(
                  decoration: BoxDecoration(
                    color: isDark ? const Color(0xFF161618) : const Color(0xFFF5F5F6),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Column(
                    children: [
                      _buildNotifOption(
                        isDark,
                        icon: CupertinoIcons.link,
                        title: S.of(context).unreadLinkReminder,
                        subtitle: S.of(context).unreadLinkReminderSubtitle,
                        value: linkReminder,
                        onChanged: (v) => ref.read(linkReminderProvider.notifier).set(v),
                      ),
                      Padding(
                        padding: const EdgeInsets.only(left: 60),
                        child: Divider(
                          height: 1,
                          color: isDark ? const Color(0xFF26262A) : const Color(0xFFE6E6E8),
                        ),
                      ),
                      _buildNotifOption(
                        isDark,
                        icon: CupertinoIcons.sparkles,
                        title: S.of(context).appUpdates,
                        subtitle: S.of(context).appUpdatesSubtitle,
                        value: appUpdates,
                        onChanged: (v) => ref.read(appUpdatesProvider.notifier).set(v),
                      ),
                    ],
                  ),
                ),
              ),
            ),

            const SizedBox(height: 32),

            // iOS 설정 앱으로 이동 안내
            GestureDetector(
              onTap: () async {
                final uri = Uri.parse('app-settings:');
                if (await canLaunchUrl(uri)) {
                  await launchUrl(uri);
                }
              },
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                decoration: BoxDecoration(
                  color: isDark ? const Color(0xFF161618) : const Color(0xFFF5F5F6),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    Icon(
                      CupertinoIcons.settings,
                      size: 20,
                      color: const Color(0xFF85858B),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        S.of(context).goToSystemSettings,
                        style: TextStyle(
                          fontSize: 16,
                          color: isDark ? const Color(0xFFF2F2F3) : const Color(0xFF0A0A0A),
                        ),
                      ),
                    ),
                    Icon(
                      CupertinoIcons.chevron_right,
                      size: 16,
                      color: const Color(0xFF85858B),
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 16),

            // 안내 문구
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: Text(
                S.of(context).notificationGuide,
                style: TextStyle(
                  fontSize: 13,
                  color: const Color(0xFF85858B),
                  height: 1.4,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildNotifOption(
    bool isDark, {
    required IconData icon,
    required String title,
    required String subtitle,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: [
          Icon(
            icon,
            size: 20,
            color: isDark ? Colors.white.withOpacity(0.8) : Colors.black.withOpacity(0.6),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 16,
                    color: isDark ? const Color(0xFFF2F2F3) : const Color(0xFF0A0A0A),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: TextStyle(
                    fontSize: 13,
                    color: const Color(0xFF85858B),
                  ),
                ),
              ],
            ),
          ),
          CupertinoSwitch(
            value: value,
            activeColor: const Color(0xFF1A1AFF),
            onChanged: onChanged,
          ),
        ],
      ),
    );
  }
}
