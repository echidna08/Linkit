import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:share_plus/share_plus.dart';
import '../../../data/models/link_item.dart';
import '../../../data/services/notification_service.dart';
import '../../../l10n/app_localizations.dart';
import '../../providers/link_provider.dart';
import '../../providers/folder_provider.dart';
import '../../providers/tag_provider.dart';
import '../../providers/premium_provider.dart';
import '../premium/paywall_sheet.dart';
import '../../../core/utils/folder_utils.dart';

class LinkContextMenu extends ConsumerWidget {
  final LinkItem link;

  const LinkContextMenu({super.key, required this.link});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final folders = ref.watch(foldersProvider);
    final hasReminder =
        link.reminderAt != null && link.reminderAt!.isAfter(DateTime.now());

    final sheetBg = isDark ? const Color(0xFF1C1C1E) : const Color(0xFFF2F2F7);
    final cardColor = isDark ? const Color(0xFF2C2C2E) : Colors.white;
    final dividerColor =
        isDark ? Colors.white.withOpacity(0.08) : Colors.black.withOpacity(0.06);

    return Container(
      decoration: BoxDecoration(
        color: sheetBg,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(14)),
      ),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 6, 16, 8),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // 핸들 바
              Container(
                width: 36,
                height: 5,
                margin: const EdgeInsets.only(bottom: 16),
                decoration: BoxDecoration(
                  color: isDark
                      ? Colors.white.withOpacity(0.2)
                      : Colors.black.withOpacity(0.15),
                  borderRadius: BorderRadius.circular(2.5),
                ),
              ),

              // 링크 미리보기 카드
              Container(
                width: double.infinity,
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                decoration: BoxDecoration(
                  color: cardColor,
                  borderRadius: BorderRadius.circular(13),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: isDark
                            ? Colors.white.withOpacity(0.08)
                            : const Color(0xFFF2F2F7),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Icon(
                        CupertinoIcons.link,
                        size: 18,
                        color: isDark ? Colors.white70 : const Color(0xFF8E8E93),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            link.title,
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                              color: isDark ? Colors.white : Colors.black,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 2),
                          Text(
                            link.domain ?? link.url,
                            style: TextStyle(
                              fontSize: 13,
                              color: isDark
                                  ? const Color(0xFF8E8E93)
                                  : const Color(0xFF8E8E93),
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 10),

              // 액션 그룹 (iOS grouped 스타일)
              Container(
                decoration: BoxDecoration(
                  color: cardColor,
                  borderRadius: BorderRadius.circular(13),
                ),
                clipBehavior: Clip.antiAlias,
                child: Column(
                  children: [
                    _ActionRow(
                      icon: link.isFavorite
                          ? CupertinoIcons.star_fill
                          : CupertinoIcons.star,
                      label: link.isFavorite
                          ? S.of(context).removeFromFavorites
                          : S.of(context).addToFavorites,
                      isDark: isDark,
                      onTap: () {
                        ref.read(linksProvider.notifier).toggleFavorite(link.id);
                        Navigator.pop(context);
                      },
                    ),
                    _divider(dividerColor),
                    _ActionRow(
                      icon: CupertinoIcons.doc_on_doc,
                      label: S.of(context).copyUrl,
                      isDark: isDark,
                      onTap: () {
                        Clipboard.setData(ClipboardData(text: link.url));
                        Navigator.pop(context);
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(S.of(context).urlCopied),
                            behavior: SnackBarBehavior.floating,
                          ),
                        );
                      },
                    ),
                    _divider(dividerColor),
                    _ActionRow(
                      icon: CupertinoIcons.share,
                      label: S.of(context).share,
                      isDark: isDark,
                      onTap: () {
                        Navigator.pop(context);
                        Share.share(link.url, subject: link.title);
                      },
                    ),
                    _divider(dividerColor),
                    _ActionRow(
                      icon: CupertinoIcons.folder,
                      label: S.of(context).moveToFolder,
                      isDark: isDark,
                      onTap: () {
                        Navigator.pop(context);
                        _showFolderPicker(context, ref, link, folders);
                      },
                    ),
                    _divider(dividerColor),
                    _ActionRow(
                      icon: CupertinoIcons.tag,
                      label: S.of(context).editTags,
                      isDark: isDark,
                      onTap: () {
                        Navigator.pop(context);
                        final isPremium = ref.read(isPremiumProvider);
                        if (!isPremium) {
                          showModalBottomSheet(
                            context: context,
                            isScrollControlled: true,
                            backgroundColor: Colors.transparent,
                            builder: (context) => const PaywallSheet(),
                          );
                          return;
                        }
                        _showTagEditor(context, ref, link);
                      },
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 10),

              // 리마인더 그룹
              Container(
                decoration: BoxDecoration(
                  color: cardColor,
                  borderRadius: BorderRadius.circular(13),
                ),
                clipBehavior: Clip.antiAlias,
                child: Column(
                  children: [
                    _ActionRow(
                      icon: hasReminder
                          ? CupertinoIcons.bell_fill
                          : CupertinoIcons.bell,
                      label: hasReminder ? S.of(context).changeReminder : S.of(context).setReminder,
                      trailing: hasReminder
                          ? Text(
                              _formatReminderTime(context, link.reminderAt!),
                              style: TextStyle(
                                fontSize: 13,
                                color: theme.colorScheme.primary,
                              ),
                            )
                          : null,
                      isDark: isDark,
                      onTap: () {
                        Navigator.pop(context);
                        _showReminderPicker(context, ref, link);
                      },
                    ),
                    if (hasReminder) ...[
                      _divider(dividerColor),
                      _ActionRow(
                        icon: CupertinoIcons.bell_slash,
                        label: S.of(context).cancelReminder,
                        isDark: isDark,
                        onTap: () {
                          Navigator.pop(context);
                          _cancelReminder(context, ref, link);
                        },
                      ),
                    ],
                  ],
                ),
              ),

              const SizedBox(height: 10),

              // 삭제 버튼 (별도 그룹)
              Container(
                decoration: BoxDecoration(
                  color: cardColor,
                  borderRadius: BorderRadius.circular(13),
                ),
                clipBehavior: Clip.antiAlias,
                child: _ActionRow(
                  icon: CupertinoIcons.trash,
                  label: S.of(context).delete,
                  isDark: isDark,
                  isDestructive: true,
                  onTap: () {
                    final messenger = ScaffoldMessenger.of(context);
                    final notifier = ref.read(linksProvider.notifier);
                    final deletedText = S.of(context).linkDeleted;
                    final undoText = S.of(context).undo;
                    Navigator.pop(context);
                    _deleteWithUndo(messenger, notifier, link, deletedText, undoText);
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _divider(Color color) {
    return Padding(
      padding: const EdgeInsets.only(left: 52),
      child: Container(height: 0.5, color: color),
    );
  }

  String _formatReminderTime(BuildContext context, DateTime time) {
    final s = S.of(context);
    final now = DateTime.now();
    final diff = time.difference(now);
    final period = time.hour >= 12 ? s.pm : s.am;
    final hour =
        time.hour > 12 ? time.hour - 12 : (time.hour == 0 ? 12 : time.hour);
    final minute = time.minute.toString().padLeft(2, '0');

    if (diff.inMinutes < 60) {
      return s.inMinutes(diff.inMinutes);
    } else if (diff.inHours < 24) {
      return '$period $hour:$minute';
    } else if (diff.inDays <= 1) {
      return '${s.tomorrow} $period $hour:$minute';
    } else {
      return '${time.month}/${time.day} $period $hour:$minute';
    }
  }

  void _showReminderPicker(
      BuildContext context, WidgetRef ref, LinkItem link) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (context) => _ReminderPickerSheet(link: link),
    );
  }

  void _cancelReminder(
      BuildContext context, WidgetRef ref, LinkItem link) async {
    await NotificationService.instance.cancelReminder(link);
    final updated = link.copyWith();
    updated.reminderAt = null;
    await ref.read(linksProvider.notifier).updateLink(updated);

    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(S.of(context).cancelReminder),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  void _showFolderPicker(
      BuildContext context, WidgetRef ref, LinkItem link, folders) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) {
        final sheetBg =
            isDark ? const Color(0xFF1C1C1E) : const Color(0xFFF2F2F7);
        final cardColor = isDark ? const Color(0xFF2C2C2E) : Colors.white;
        final dividerColor = isDark
            ? Colors.white.withOpacity(0.08)
            : Colors.black.withOpacity(0.06);

        return Container(
          decoration: BoxDecoration(
            color: sheetBg,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(14)),
          ),
          child: SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 6, 16, 8),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 36,
                    height: 5,
                    margin: const EdgeInsets.only(bottom: 16),
                    decoration: BoxDecoration(
                      color: isDark
                          ? Colors.white.withOpacity(0.2)
                          : Colors.black.withOpacity(0.15),
                      borderRadius: BorderRadius.circular(2.5),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Text(
                      S.of(context).selectFolder,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: isDark ? Colors.white : Colors.black,
                      ),
                    ),
                  ),
                  Container(
                    decoration: BoxDecoration(
                      color: cardColor,
                      borderRadius: BorderRadius.circular(13),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: ListView.separated(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      padding: EdgeInsets.zero,
                      itemCount: folders.length,
                      separatorBuilder: (_, __) => Padding(
                        padding: const EdgeInsets.only(left: 52),
                        child: Container(height: 0.5, color: dividerColor),
                      ),
                      itemBuilder: (context, index) {
                        final folder = folders[index];
                        final isSelected = folder.id == link.folderId;
                        return CupertinoButton(
                          padding: EdgeInsets.zero,
                          onPressed: () {
                            ref
                                .read(linksProvider.notifier)
                                .moveToFolder(link.id, folder.id);
                            Navigator.pop(context);
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content:
                                    Text(S.of(context).movedToFolder(folderDisplayName(folder, context))),
                                behavior: SnackBarBehavior.floating,
                              ),
                            );
                          },
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 16, vertical: 12),
                            child: Row(
                              children: [
                                Container(
                                  width: 32,
                                  height: 32,
                                  decoration: BoxDecoration(
                                    color: Color(folder.colorValue)
                                        .withOpacity(0.15),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Icon(
                                    CupertinoIcons.folder_fill,
                                    color: Color(folder.colorValue),
                                    size: 16,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Text(
                                    folderDisplayName(folder, context),
                                    style: TextStyle(
                                      fontSize: 15,
                                      color: isDark
                                          ? Colors.white
                                          : Colors.black,
                                    ),
                                  ),
                                ),
                                if (isSelected)
                                  Icon(
                                    CupertinoIcons.checkmark_alt,
                                    size: 18,
                                    color: isDark
                                        ? Colors.white
                                        : Colors.black,
                                  ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  void _showTagEditor(BuildContext context, WidgetRef ref, LinkItem link) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => _TagEditorSheet(link: link),
    );
  }

  void _deleteWithUndo(ScaffoldMessengerState messenger, LinksNotifier notifier, LinkItem link, String deletedText, String undoText) {
    notifier.deleteLink(link.id);
    messenger.clearSnackBars();
    messenger.showSnackBar(
      SnackBar(
        content: Text(deletedText),
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 4),
        action: SnackBarAction(
          label: undoText,
          onPressed: () {
            notifier.undoDelete();
          },
        ),
      ),
    );
  }
}

// iOS 설정 스타일 액션 행
class _ActionRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool isDark;
  final bool isDestructive;
  final Widget? trailing;
  final VoidCallback onTap;

  const _ActionRow({
    required this.icon,
    required this.label,
    required this.isDark,
    required this.onTap,
    this.isDestructive = false,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    final textColor = isDestructive
        ? CupertinoColors.destructiveRed
        : (isDark ? Colors.white : Colors.black);
    final iconColor = isDestructive
        ? CupertinoColors.destructiveRed
        : (isDark ? const Color(0xFF8E8E93) : const Color(0xFF8E8E93));

    return CupertinoButton(
      padding: EdgeInsets.zero,
      onPressed: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
        child: Row(
          children: [
            Icon(icon, size: 20, color: iconColor),
            const SizedBox(width: 14),
            Expanded(
              child: Text(
                label,
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w400,
                  color: textColor,
                ),
              ),
            ),
            if (trailing != null) trailing!,
          ],
        ),
      ),
    );
  }
}

// 리마인더 피커 시트
class _ReminderPickerSheet extends ConsumerStatefulWidget {
  final LinkItem link;

  const _ReminderPickerSheet({required this.link});

  @override
  ConsumerState<_ReminderPickerSheet> createState() =>
      _ReminderPickerSheetState();
}

class _ReminderPickerSheetState extends ConsumerState<_ReminderPickerSheet> {
  bool _showCustomPicker = false;
  late DateTime _selectedDateTime;

  @override
  void initState() {
    super.initState();
    _selectedDateTime = DateTime.now().add(const Duration(hours: 1));
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final sheetBg =
        isDark ? const Color(0xFF1C1C1E) : const Color(0xFFF2F2F7);
    final cardColor = isDark ? const Color(0xFF2C2C2E) : Colors.white;
    final dividerColor = isDark
        ? Colors.white.withOpacity(0.08)
        : Colors.black.withOpacity(0.06);

    return Container(
      decoration: BoxDecoration(
        color: sheetBg,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(14)),
      ),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 6, 16, 8),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // 핸들
              Container(
                width: 36,
                height: 5,
                margin: const EdgeInsets.only(bottom: 14),
                decoration: BoxDecoration(
                  color: isDark
                      ? Colors.white.withOpacity(0.2)
                      : Colors.black.withOpacity(0.15),
                  borderRadius: BorderRadius.circular(2.5),
                ),
              ),

              // 헤더
              Padding(
                padding: const EdgeInsets.only(bottom: 14),
                child: Row(
                  children: [
                    if (_showCustomPicker)
                      CupertinoButton(
                        padding: EdgeInsets.zero,
                        onPressed: () =>
                            setState(() => _showCustomPicker = false),
                        child: Icon(
                          CupertinoIcons.chevron_left,
                          size: 20,
                          color: isDark ? Colors.white : Colors.black,
                        ), minimumSize: Size(0, 0),
                      ),
                    if (_showCustomPicker) const SizedBox(width: 8),
                    Text(
                      S.of(context).reminder,
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w600,
                        color: isDark ? Colors.white : Colors.black,
                      ),
                    ),
                    const Spacer(),
                    if (_showCustomPicker)
                      CupertinoButton(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 7),
                        color: isDark ? Colors.white : Colors.black,
                        borderRadius: BorderRadius.circular(18),
                        onPressed: () => _setReminder(_selectedDateTime),
                        child: Text(
                          S.of(context).save,
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: isDark ? Colors.black : Colors.white,
                          ),
                        ), minimumSize: Size(0, 0),
                      ),
                  ],
                ),
              ),

              if (!_showCustomPicker) ...[
                // 빠른 선택 카드 그룹
                Container(
                  decoration: BoxDecoration(
                    color: cardColor,
                    borderRadius: BorderRadius.circular(13),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: Column(
                    children: [
                      _QuickOptionRow(
                        icon: CupertinoIcons.clock,
                        label: S.of(context).inOneHour,
                        sublabel: _formatQuickTime(context,
                            DateTime.now().add(const Duration(hours: 1))),
                        isDark: isDark,
                        onTap: () => _setReminder(
                            DateTime.now().add(const Duration(hours: 1))),
                      ),
                      Padding(
                        padding: const EdgeInsets.only(left: 52),
                        child:
                            Container(height: 0.5, color: dividerColor),
                      ),
                      _QuickOptionRow(
                        icon: CupertinoIcons.moon_fill,
                        label: S.of(context).tonight8pm,
                        sublabel: _formatQuickTime(context, _todayAt(20, 0)),
                        isDark: isDark,
                        enabled: _todayAt(20, 0).isAfter(DateTime.now()),
                        onTap: () => _setReminder(_todayAt(20, 0)),
                      ),
                      Padding(
                        padding: const EdgeInsets.only(left: 52),
                        child:
                            Container(height: 0.5, color: dividerColor),
                      ),
                      _QuickOptionRow(
                        icon: CupertinoIcons.sun_max_fill,
                        label: S.of(context).tomorrowMorning,
                        sublabel: _formatQuickTime(context, _tomorrowAt(9, 0)),
                        isDark: isDark,
                        onTap: () => _setReminder(_tomorrowAt(9, 0)),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 10),

                // 직접 설정 카드
                Container(
                  decoration: BoxDecoration(
                    color: cardColor,
                    borderRadius: BorderRadius.circular(13),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: _QuickOptionRow(
                    icon: CupertinoIcons.calendar,
                    label: S.of(context).customTime,
                    isDark: isDark,
                    showChevron: true,
                    onTap: () =>
                        setState(() => _showCustomPicker = true),
                  ),
                ),
              ] else ...[
                // 커스텀 날짜/시간 피커
                Container(
                  decoration: BoxDecoration(
                    color: cardColor,
                    borderRadius: BorderRadius.circular(13),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: SizedBox(
                    height: 220,
                    child: CupertinoDatePicker(
                      mode: CupertinoDatePickerMode.dateAndTime,
                      initialDateTime: _selectedDateTime,
                      minimumDate: DateTime.now(),
                      use24hFormat: false,
                      onDateTimeChanged: (dt) {
                        setState(() => _selectedDateTime = dt);
                      },
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 8),
            ],
          ),
        ),
      ),
    );
  }

  DateTime _todayAt(int hour, int minute) {
    final now = DateTime.now();
    return DateTime(now.year, now.month, now.day, hour, minute);
  }

  DateTime _tomorrowAt(int hour, int minute) {
    final now = DateTime.now();
    return DateTime(now.year, now.month, now.day + 1, hour, minute);
  }

  String _formatQuickTime(BuildContext context, DateTime time) {
    final s = S.of(context);
    final hour = time.hour;
    final minute = time.minute;
    final period = hour >= 12 ? s.pm : s.am;
    final displayHour = hour > 12 ? hour - 12 : (hour == 0 ? 12 : hour);
    return '$period $displayHour:${minute.toString().padLeft(2, '0')}';
  }

  Future<void> _setReminder(DateTime time) async {
    if (time.isBefore(DateTime.now())) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(S.of(context).cannotSelectPast),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
      return;
    }

    final link = widget.link;
    final s = S.of(context);

    await NotificationService.instance.scheduleReminder(
      link: link,
      scheduledTime: time,
      notificationTitle: s.linkReminderTitle,
      channelName: s.linkReminderChannel,
      channelDescription: s.linkReminderChannelDesc,
    );

    final updated = link.copyWith(reminderAt: time);
    await ref.read(linksProvider.notifier).updateLink(updated);

    if (mounted) {
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(S.of(context).reminderSet(_formatQuickTime(context, time))),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }
}

// 빠른 선택 옵션 행
class _QuickOptionRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String? sublabel;
  final bool isDark;
  final bool enabled;
  final bool showChevron;
  final VoidCallback onTap;

  const _QuickOptionRow({
    required this.icon,
    required this.label,
    required this.isDark,
    required this.onTap,
    this.sublabel,
    this.enabled = true,
    this.showChevron = false,
  });

  @override
  Widget build(BuildContext context) {
    final textColor = enabled
        ? (isDark ? Colors.white : Colors.black)
        : (isDark ? Colors.white24 : Colors.black26);
    final iconColor = enabled
        ? (isDark ? const Color(0xFF8E8E93) : const Color(0xFF8E8E93))
        : (isDark ? Colors.white12 : Colors.black12);

    return CupertinoButton(
      padding: EdgeInsets.zero,
      onPressed: enabled ? onTap : null,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
        child: Row(
          children: [
            Icon(icon, size: 20, color: iconColor),
            const SizedBox(width: 14),
            Expanded(
              child: Text(
                label,
                style: TextStyle(
                  fontSize: 15,
                  color: textColor,
                ),
              ),
            ),
            if (sublabel != null && sublabel!.isNotEmpty)
              Text(
                sublabel!,
                style: TextStyle(
                  fontSize: 14,
                  color: isDark
                      ? const Color(0xFF636366)
                      : const Color(0xFF8E8E93),
                ),
              ),
            if (showChevron)
              Icon(
                CupertinoIcons.chevron_right,
                size: 14,
                color: isDark
                    ? const Color(0xFF636366)
                    : const Color(0xFFC7C7CC),
              ),
          ],
        ),
      ),
    );
  }
}

class _TagEditorSheet extends ConsumerStatefulWidget {
  final LinkItem link;

  const _TagEditorSheet({required this.link});

  @override
  ConsumerState<_TagEditorSheet> createState() => _TagEditorSheetState();
}

class _TagEditorSheetState extends ConsumerState<_TagEditorSheet> {
  late Set<String> _selectedTagIds;
  final _newTagController = TextEditingController();

  static const List<int> _tagColors = [
    0xFF8E8E93,
    0xFFFF3B30,
    0xFFFF9500,
    0xFFFFCC00,
    0xFF30D158,
    0xFF00C7BE,
    0xFF007AFF,
    0xFF5856D6,
    0xFFAF52DE,
    0xFFFF2D55,
  ];

  @override
  void initState() {
    super.initState();
    _selectedTagIds = Set<String>.from(widget.link.tagIds);
  }

  @override
  void dispose() {
    _newTagController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final tags = ref.watch(tagsProvider);
    final sheetBg = isDark ? const Color(0xFF1C1C1E) : const Color(0xFFF2F2F7);
    final cardColor = isDark ? const Color(0xFF2C2C2E) : Colors.white;

    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.7,
      ),
      decoration: BoxDecoration(
        color: sheetBg,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(14)),
      ),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 6, 16, 8),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 36, height: 5,
                margin: const EdgeInsets.only(bottom: 14),
                decoration: BoxDecoration(
                  color: isDark ? Colors.white.withOpacity(0.2) : Colors.black.withOpacity(0.15),
                  borderRadius: BorderRadius.circular(2.5),
                ),
              ),
              Row(
                children: [
                  Text(
                    S.of(context).editTags,
                    style: TextStyle(
                      fontSize: 17, fontWeight: FontWeight.w600,
                      color: isDark ? Colors.white : Colors.black,
                    ),
                  ),
                  const Spacer(),
                  CupertinoButton(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                    color: isDark ? Colors.white : Colors.black,
                    borderRadius: BorderRadius.circular(18),
                    onPressed: _saveTags,
                    child: Text(
                      S.of(context).save,
                      style: TextStyle(
                        fontSize: 14, fontWeight: FontWeight.w600,
                        color: isDark ? Colors.black : Colors.white,
                      ),
                    ), minimumSize: Size(0, 0),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              // New tag input
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                decoration: BoxDecoration(
                  color: cardColor,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _newTagController,
                        decoration: InputDecoration(
                          hintText: S.of(context).enterTagName,
                          border: InputBorder.none,
                          hintStyle: const TextStyle(color: Color(0xFF8E8E93)),
                        ),
                        style: TextStyle(
                          color: isDark ? Colors.white : Colors.black,
                        ),
                      ),
                    ),
                    CupertinoButton(
                      padding: EdgeInsets.zero,
                      onPressed: _addNewTag,
                      child: Icon(
                        CupertinoIcons.plus_circle_fill,
                        color: isDark ? Colors.white : Colors.black,
                        size: 24,
                      ), minimumSize: Size(36, 36),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              // Tags list
              if (tags.isEmpty)
                Padding(
                  padding: const EdgeInsets.all(24),
                  child: Text(
                    S.of(context).noTags,
                    style: const TextStyle(color: Color(0xFF8E8E93), fontSize: 15),
                  ),
                )
              else
                Flexible(
                  child: ListView.builder(
                    shrinkWrap: true,
                    itemCount: tags.length,
                    itemBuilder: (context, index) {
                      final tag = tags[index];
                      final isSelected = _selectedTagIds.contains(tag.id);
                      return GestureDetector(
                        onTap: () {
                          setState(() {
                            if (isSelected) {
                              _selectedTagIds.remove(tag.id);
                            } else {
                              _selectedTagIds.add(tag.id);
                            }
                          });
                        },
                        child: Container(
                          margin: const EdgeInsets.only(bottom: 6),
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                          decoration: BoxDecoration(
                            color: cardColor,
                            borderRadius: BorderRadius.circular(10),
                            border: isSelected
                                ? Border.all(color: Color(tag.colorValue), width: 2)
                                : null,
                          ),
                          child: Row(
                            children: [
                              Container(
                                width: 12, height: 12,
                                decoration: BoxDecoration(
                                  color: Color(tag.colorValue),
                                  shape: BoxShape.circle,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  tag.name,
                                  style: TextStyle(
                                    fontSize: 15,
                                    color: isDark ? Colors.white : Colors.black,
                                  ),
                                ),
                              ),
                              if (isSelected)
                                Icon(
                                  CupertinoIcons.checkmark,
                                  size: 18,
                                  color: Color(tag.colorValue),
                                ),
                              const SizedBox(width: 8),
                              GestureDetector(
                                onTap: () => _deleteTag(tag.id),
                                child: const Icon(
                                  CupertinoIcons.xmark_circle,
                                  size: 18,
                                  color: Color(0xFF8E8E93),
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  void _addNewTag() async {
    final name = _newTagController.text.trim();
    if (name.isEmpty) return;

    final colorIndex = ref.read(tagsProvider).length % _tagColors.length;
    await ref.read(tagsProvider.notifier).addTag(
      name: name,
      colorValue: _tagColors[colorIndex],
    );
    _newTagController.clear();
  }

  void _deleteTag(String tagId) async {
    _selectedTagIds.remove(tagId);
    await ref.read(tagsProvider.notifier).deleteTag(tagId);
  }

  void _saveTags() async {
    final updated = widget.link.copyWith(tagIds: _selectedTagIds.toList());
    await ref.read(linksProvider.notifier).updateLink(updated);
    if (mounted) Navigator.pop(context);
  }
}
