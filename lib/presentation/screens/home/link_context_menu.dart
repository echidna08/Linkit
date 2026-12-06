import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:share_plus/share_plus.dart';
import '../../../data/models/link_item.dart';
import '../../../data/services/notification_service.dart';
import '../../../l10n/app_localizations.dart';
import '../../../core/theme/app_colors.dart';
import '../../widgets/ink_widgets.dart';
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
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final folders = ref.watch(foldersProvider);
    final hasReminder =
        link.reminderAt != null && link.reminderAt!.isAfter(DateTime.now());

    final c = AppInk.of(context);
    final sheetBg = c.paper;
    final dividerColor = c.line;

    Widget row(_ActionRow r) => Column(
          mainAxisSize: MainAxisSize.min,
          children: [r, Container(height: 1, color: dividerColor)],
        );

    return Container(
      decoration: BoxDecoration(
        color: sheetBg,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
      ),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(kGutter, 0, kGutter, 8),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SheetGrabber(),

              // 링크 미리보기: 제목과 밑줄 그은 파란 주소
              Padding(
                padding: const EdgeInsets.fromLTRB(0, 10, 0, 18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(
                      width: double.infinity,
                      child: Text(
                        link.title,
                        style: InkType.headline(c.ink),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      link.domain ?? link.url,
                      style: InkType.meta(c.accent).copyWith(
                        fontSize: 14,
                        decoration: TextDecoration.underline,
                        decorationColor: c.accent,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              Container(height: 1, color: c.ink),

              row(_ActionRow(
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
              )),
              row(_ActionRow(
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
              )),
              row(_ActionRow(
                icon: CupertinoIcons.share,
                label: S.of(context).share,
                isDark: isDark,
                onTap: () {
                  Navigator.pop(context);
                  Share.share(link.url, subject: link.title);
                },
              )),
              row(_ActionRow(
                icon: CupertinoIcons.folder,
                label: S.of(context).moveToFolder,
                isDark: isDark,
                onTap: () {
                  Navigator.pop(context);
                  _showFolderPicker(context, ref, link, folders);
                },
              )),
              row(_ActionRow(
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
              )),
              row(_ActionRow(
                icon: hasReminder
                    ? CupertinoIcons.bell_fill
                    : CupertinoIcons.bell,
                label: hasReminder
                    ? S.of(context).changeReminder
                    : S.of(context).setReminder,
                trailing: hasReminder
                    ? Text(
                        _formatReminderTime(context, link.reminderAt!),
                        style: InkType.meta(c.accent),
                      )
                    : null,
                isDark: isDark,
                onTap: () {
                  Navigator.pop(context);
                  _showReminderPicker(context, ref, link);
                },
              )),
              if (hasReminder)
                row(_ActionRow(
                  icon: CupertinoIcons.bell_slash,
                  label: S.of(context).cancelReminder,
                  isDark: isDark,
                  onTap: () {
                    Navigator.pop(context);
                    _cancelReminder(context, ref, link);
                  },
                )),
              _ActionRow(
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
            ],
          ),
        ),
      ),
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
            isDark ? const Color(0xFF0B0B0D) : const Color(0xFFFFFFFF);
        final cardColor = Colors.transparent;
        final dividerColor = isDark ? AppInk.dark.line : AppInk.light.line;

        return Container(
          decoration: BoxDecoration(
            color: sheetBg,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
          ),
          child: SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(kGutter, 0, kGutter, 8),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const SheetGrabber(),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.only(top: 10, bottom: 16),
                    decoration: BoxDecoration(
                      border: Border(bottom: BorderSide(color: AppInk.of(context).ink)),
                    ),
                    child: Text(
                      S.of(context).selectFolder,
                      style: InkType.headline(AppInk.of(context).ink)
                          .copyWith(fontSize: 22),
                    ),
                  ),
                  Container(
                    decoration: BoxDecoration(
                      color: cardColor,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: ListView.separated(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      padding: EdgeInsets.zero,
                      itemCount: folders.length,
                      separatorBuilder: (_, __) => Padding(
                        padding: EdgeInsets.zero,
                        child: Container(height: 1, color: dividerColor),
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
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            child: Row(
                              children: [
                                Icon(
                                  CupertinoIcons.folder_fill,
                                  color: Color(folder.colorValue),
                                  size: 20,
                                ),
                                const SizedBox(width: 14),
                                Expanded(
                                  child: Text(
                                    folderDisplayName(folder, context),
                                    style: InkType.title(AppInk.of(context).ink).copyWith(
                                      fontWeight: isSelected ? FontWeight.w700 : FontWeight.w400,
                                    ),
                                  ),
                                ),
                                if (isSelected)
                                  Icon(
                                    CupertinoIcons.checkmark_alt,
                                    size: 18,
                                    color: AppInk.of(context).accent,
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
    final c = isDark ? AppInk.dark : AppInk.light;
    final textColor = isDestructive ? c.danger : c.ink;
    final iconColor = isDestructive ? c.danger : c.ink;

    return CupertinoButton(
      padding: EdgeInsets.zero,
      onPressed: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 15),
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
        isDark ? const Color(0xFF0B0B0D) : const Color(0xFFFFFFFF);
    final cardColor = Colors.transparent;
    final dividerColor = isDark ? AppInk.dark.line : AppInk.light.line;

    return Container(
      decoration: BoxDecoration(
        color: sheetBg,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
      ),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(kGutter, 0, kGutter, 8),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // 핸들
              const SheetGrabber(),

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
                          color: isDark ? const Color(0xFFF2F2F3) : const Color(0xFF0A0A0A),
                        ), minimumSize: Size(0, 0),
                      ),
                    if (_showCustomPicker) const SizedBox(width: 8),
                    Text(
                      S.of(context).reminder,
                      style: InkType.headline(AppInk.of(context).ink)
                          .copyWith(fontSize: 22),
                    ),
                    const Spacer(),
                    if (_showCustomPicker)
                      CupertinoButton(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 7),
                        color: isDark ? const Color(0xFFF2F2F3) : const Color(0xFF0A0A0A),
                        borderRadius: BorderRadius.circular(6),
                        onPressed: () => _setReminder(_selectedDateTime),
                        child: Text(
                          S.of(context).save,
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: isDark ? const Color(0xFF0B0B0D) : const Color(0xFFFFFFFF),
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
                    borderRadius: BorderRadius.circular(8),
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
                        padding: EdgeInsets.zero,
                        child:
                            Container(height: 1, color: dividerColor),
                      ),
                      _QuickOptionRow(
                        icon: CupertinoIcons.moon,
                        label: S.of(context).tonight8pm,
                        sublabel: _formatQuickTime(context, _todayAt(20, 0)),
                        isDark: isDark,
                        enabled: _todayAt(20, 0).isAfter(DateTime.now()),
                        onTap: () => _setReminder(_todayAt(20, 0)),
                      ),
                      Padding(
                        padding: EdgeInsets.zero,
                        child:
                            Container(height: 1, color: dividerColor),
                      ),
                      _QuickOptionRow(
                        icon: CupertinoIcons.sun_max,
                        label: S.of(context).tomorrowMorning,
                        sublabel: _formatQuickTime(context, _tomorrowAt(9, 0)),
                        isDark: isDark,
                        onTap: () => _setReminder(_tomorrowAt(9, 0)),
                      ),
                    ],
                  ),
                ),

                Container(height: 1, color: dividerColor),

                // 직접 설정 카드
                Container(
                  decoration: BoxDecoration(
                    color: cardColor,
                    borderRadius: BorderRadius.circular(8),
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
                    borderRadius: BorderRadius.circular(8),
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
        ? (isDark ? const Color(0xFFF2F2F3) : const Color(0xFF0A0A0A))
        : (isDark ? Colors.white24 : Colors.black26);
    final iconColor = enabled
        ? (isDark ? const Color(0xFF85858B) : const Color(0xFF85858B))
        : (isDark ? Colors.white12 : Colors.black12);

    return CupertinoButton(
      padding: EdgeInsets.zero,
      onPressed: enabled ? onTap : null,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 15),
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
                      ? const Color(0xFF6B6B70)
                      : const Color(0xFF85858B),
                ),
              ),
            if (showChevron)
              Icon(
                CupertinoIcons.chevron_right,
                size: 14,
                color: isDark
                    ? const Color(0xFF6B6B70)
                    : const Color(0xFFC4C4C8),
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
    final sheetBg = isDark ? const Color(0xFF0B0B0D) : const Color(0xFFFFFFFF);

    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.7,
      ),
      decoration: BoxDecoration(
        color: sheetBg,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
      ),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(kGutter, 0, kGutter, 8),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SheetGrabber(),
              Row(
                children: [
                  Text(
                    S.of(context).editTags,
                    style: InkType.headline(AppInk.of(context).ink)
                        .copyWith(fontSize: 22),
                  ),
                  const Spacer(),
                  CupertinoButton(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                    color: isDark ? const Color(0xFFF2F2F3) : const Color(0xFF0A0A0A),
                    borderRadius: BorderRadius.circular(6),
                    onPressed: _saveTags,
                    child: Text(
                      S.of(context).save,
                      style: TextStyle(
                        fontSize: 14, fontWeight: FontWeight.w600,
                        color: isDark ? const Color(0xFF0B0B0D) : const Color(0xFFFFFFFF),
                      ),
                    ), minimumSize: Size(0, 0),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              // New tag input
              Container(
                decoration: BoxDecoration(
                  border: Border(bottom: BorderSide(color: AppInk.of(context).ink)),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _newTagController,
                        decoration: InputDecoration(
                          hintText: S.of(context).enterTagName,
                          border: InputBorder.none,
                          enabledBorder: InputBorder.none,
                          focusedBorder: InputBorder.none,
                          hintStyle: InkType.body(AppInk.of(context).ink3).copyWith(fontSize: 17),
                        ),
                        style: TextStyle(
                          color: isDark ? const Color(0xFFF2F2F3) : const Color(0xFF0A0A0A),
                        ),
                      ),
                    ),
                    CupertinoButton(
                      padding: EdgeInsets.zero,
                      onPressed: _addNewTag,
                      child: Icon(
                        CupertinoIcons.plus,
                        color: isDark ? const Color(0xFFF2F2F3) : const Color(0xFF0A0A0A),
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
                  padding: const EdgeInsets.symmetric(vertical: 24),
                  child: Text(
                    S.of(context).noTags,
                    style: const TextStyle(color: Color(0xFF85858B), fontSize: 15),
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
                          padding: const EdgeInsets.symmetric(vertical: 15),
                          decoration: BoxDecoration(
                            border: Border(
                              bottom: BorderSide(color: AppInk.of(context).line),
                            ),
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
                                  style: InkType.title(AppInk.of(context).ink).copyWith(
                                    fontWeight: isSelected ? FontWeight.w700 : FontWeight.w400,
                                  ),
                                ),
                              ),
                              if (isSelected)
                                Icon(
                                  CupertinoIcons.checkmark,
                                  size: 18,
                                  color: AppInk.of(context).accent,
                                ),
                              const SizedBox(width: 8),
                              GestureDetector(
                                onTap: () => _deleteTag(tag.id),
                                child: const Icon(
                                  CupertinoIcons.xmark_circle,
                                  size: 18,
                                  color: Color(0xFF85858B),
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
