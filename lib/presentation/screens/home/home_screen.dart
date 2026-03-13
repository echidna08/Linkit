import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../data/models/link_item.dart';
import '../../../data/models/folder.dart';
import '../../../l10n/app_localizations.dart';
import '../../providers/link_provider.dart';
import '../../providers/folder_provider.dart';
import '../../widgets/link_card.dart';
import '../../widgets/empty_state.dart';
import '../folders/add_folder_sheet.dart';
import '../image_viewer_screen.dart';
import '../settings/settings_screen.dart';
import 'link_context_menu.dart';
import 'folder_reorder_sheet.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/utils/folder_utils.dart';

// 정렬 모드
enum FolderSortMode { custom, alphabetical }

// 정렬 모드 Provider
final folderSortModeProvider = StateProvider<FolderSortMode>((ref) => FolderSortMode.custom);

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  String? _selectedFolderId;

  @override
  Widget build(BuildContext context) {
    final allLinks = ref.watch(linksProvider);
    final folders = ref.watch(foldersProvider);
    final sortMode = ref.watch(folderSortModeProvider);
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    // 정렬된 폴더 목록
    List<Folder> sortedFolders = List.from(folders);
    if (sortMode == FolderSortMode.alphabetical) {
      sortedFolders.sort((a, b) => a.name.compareTo(b.name));
    }

    final linkSortMode = ref.watch(linkSortModeProvider);
    
    // 선택된 폴더의 링크 (정렬 + 즐겨찾기 상단 고정)
    List<LinkItem> displayLinks = _selectedFolderId != null
        ? _sortLinks(allLinks.where((l) => l.folderId == _selectedFolderId).toList(), linkSortMode)
        : [];

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor, // 테마의 배경색 사용 (iOS 시스템 회색)
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        titleSpacing: 20,
        actions: [
          GestureDetector(
            onTap: () => _showSettingsSheet(context),
            behavior: HitTestBehavior.opaque,
            child: Container(
              width: 44,
              height: 44,
              alignment: Alignment.center,
              child: _ToggleIcon(color: isDark ? Colors.white : Colors.black),
            ),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: _selectedFolderId == null
          ? _buildFolderList(context, sortedFolders, sortMode)
          : _buildFolderDetail(context, displayLinks),
    );
  }

  Widget _buildFolderList(BuildContext context, List<Folder> folders, FolderSortMode sortMode) {
    final theme = Theme.of(context);
    final links = ref.watch(linksProvider);

    return Column(
      children: [
        // 정렬 헤더
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
          child: Row(
            children: [
              Text(
                S.of(context).nFolders(folders.length),
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurface.withOpacity(0.6),
                ),
              ),
              const Spacer(),
              _SortButton(
                label: S.of(context).alphabetical,
                isSelected: sortMode == FolderSortMode.alphabetical,
                onTap: () {
                  ref.read(folderSortModeProvider.notifier).state = FolderSortMode.alphabetical;
                },
              ),
              const SizedBox(width: 4),
              _SortButton(
                label: S.of(context).custom,
                isSelected: sortMode == FolderSortMode.custom,
                trailing: const Text(' ✏️', style: TextStyle(fontSize: 12)),
                onTap: () {
                  ref.read(folderSortModeProvider.notifier).state = FolderSortMode.custom;
                },
                onEditTap: () => _showFolderReorderSheet(context),
              ),
            ],
          ),
        ),
        // 폴더 리스트
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            itemCount: folders.length + 1, // +1 for add button
            itemBuilder: (context, index) {
              if (index == folders.length) {
                // 폴더 추가 버튼
                return _AddFolderButton(
                  onTap: () => _showAddFolderSheet(context),
                );
              }
              final folder = folders[index];
              final linkCount = links.where((l) => l.folderId == folder.id).length;
              return _FolderListItem(
                folder: folder,
                linkCount: linkCount,
                onTap: () {
                  setState(() => _selectedFolderId = folder.id);
                },
                onLongPress: folder.id != AppConstants.defaultFolderId
                    ? () => _showFolderOptions(context, folder)
                    : null,
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildFolderDetail(BuildContext context, List<LinkItem> links) {
    final theme = Theme.of(context);
    final folder = ref.read(foldersProvider.notifier).getFolderById(_selectedFolderId!);
    
    if (folder == null) {
      setState(() => _selectedFolderId = null);
      return const SizedBox();
    }

    final folderColor = Color(folder.colorValue);

    return Column(
      children: [
        // 폴더 헤더
        Container(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              GestureDetector(
                onTap: () => setState(() => _selectedFolderId = null),
                child: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.surface,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(
                    Icons.arrow_back,
                    color: theme.colorScheme.onSurface,
                    size: 20,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: folderColor.withOpacity(0.15),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  FolderIcons.getIcon(folder.iconName),
                  color: folderColor,
                  size: 22,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      folderDisplayName(folder, context),
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Text(
                      S.of(context).nLinks(links.length),
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurface.withOpacity(0.6),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        Divider(height: 1, color: theme.dividerColor.withOpacity(0.1)),
        // 링크 목록
        Expanded(
          child: links.isEmpty
              ? EmptyState(
                  icon: Icons.link_off,
                  title: S.of(context).noLinks,
                  subtitle: S.of(context).noLinksSubtitle,
                )
              : ListView.builder(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  itemCount: links.length,
                  itemBuilder: (context, index) {
                    final link = links[index];
                    return _buildDismissibleLink(link);
                  },
                ),
        ),
      ],
    );
  }

  Widget _buildDismissibleLink(LinkItem link) {
    return Dismissible(
      key: ValueKey(link.id),
      direction: DismissDirection.endToStart,
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 24),
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
        decoration: BoxDecoration(
          color: const Color(0xFFFF3B30),
          borderRadius: BorderRadius.circular(12),
        ),
        child: const Icon(Icons.delete_outline, color: Colors.white, size: 24),
      ),
      onDismissed: (_) {
        final notifier = ref.read(linksProvider.notifier);
        final deletedText = S.of(context).linkDeleted;
        final undoText = S.of(context).undo;
        notifier.deleteLink(link.id);
        ScaffoldMessenger.of(context)
          ..clearSnackBars()
          ..showSnackBar(
            SnackBar(
              content: Text(deletedText),
              behavior: SnackBarBehavior.floating,
              duration: const Duration(seconds: 4),
              action: SnackBarAction(
                label: undoText,
                onPressed: () => notifier.undoDelete(),
              ),
            ),
          );
      },
      child: LinkCard(
        link: link,
        onTap: () => _openLink(link),
        onLongPress: () => _showContextMenu(context, link),
      ),
    );
  }

  List<LinkItem> _sortLinks(List<LinkItem> links, LinkSortMode mode) {
    final sorted = List<LinkItem>.from(links);
    switch (mode) {
      case LinkSortMode.newest:
        sorted.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      case LinkSortMode.oldest:
        sorted.sort((a, b) => a.createdAt.compareTo(b.createdAt));
      case LinkSortMode.byName:
        sorted.sort((a, b) => a.title.toLowerCase().compareTo(b.title.toLowerCase()));
    }
    sorted.sort((a, b) {
      if (a.isFavorite != b.isFavorite) return a.isFavorite ? -1 : 1;
      return 0;
    });
    return sorted;
  }

  void _showFolderReorderSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => const FolderReorderSheet(),
    );
  }

  void _showSettingsSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => const SettingsSheet(),
    );
  }

  Future<void> _openLink(LinkItem link) async {
    if (link.isImage) {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => ImageViewer(imageUrl: link.url),
        ),
      );
      return;
    }
    
    try {
      final uri = Uri.parse(link.url);
      if ((uri.scheme == 'http' || uri.scheme == 'https') &&
          await canLaunchUrl(uri)) {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(S.of(context).cannotOpenUrl),
              behavior: SnackBarBehavior.floating,
            ),
          );
        }
      }
    } catch (e) {
      debugPrint('Error opening link: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(S.of(context).cannotOpenUrl),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  void _showContextMenu(BuildContext context, LinkItem link) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) => LinkContextMenu(link: link),
    );
  }

  void _showAddFolderSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => const AddFolderSheet(),
    );
  }

  void _showFolderOptions(BuildContext context, Folder folder) {
    final theme = Theme.of(context);
    
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        decoration: BoxDecoration(
          color: theme.scaffoldBackgroundColor,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
        ),
        child: SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 40,
                height: 4,
                margin: const EdgeInsets.symmetric(vertical: 12),
                decoration: BoxDecoration(
                  color: theme.colorScheme.onSurface.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              ListTile(
                leading: const Icon(Icons.edit_outlined),
                title: Text(S.of(context).edit),
                onTap: () {
                  Navigator.pop(context);
                  _showEditFolderSheet(context, folder);
                },
              ),
              ListTile(
                leading: Icon(
                  Icons.delete_outline, 
                  color: theme.colorScheme.error, // iOS 삭제 색상 사용
                ),
                title: Text(
                  S.of(context).delete, 
                  style: TextStyle(
                    color: theme.colorScheme.error, // iOS 삭제 색상 사용
                    fontSize: 17, // iOS 기본 텍스트 크기
                  ),
                ),
                minVerticalPadding: 16, // 충분한 히트 영역
                onTap: () {
                  Navigator.pop(context);
                  _confirmDeleteFolder(context, folder);
                },
              ),
              const SizedBox(height: 8),
            ],
          ),
        ),
      ),
    );
  }

  void _showEditFolderSheet(BuildContext context, Folder folder) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => AddFolderSheet(folder: folder),
    );
  }

  void _confirmDeleteFolder(BuildContext context, Folder folder) {
    final theme = Theme.of(context);
    final linkCount = ref.read(linksProvider).where((l) => l.folderId == folder.id).length;
    
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(S.of(context).deleteFolder),
        content: Text(
          linkCount > 0
              ? S.of(context).deleteFolderConfirm(linkCount)
              : S.of(context).deleteFolderConfirmEmpty,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(
              S.of(context).cancel,
              style: TextStyle(fontSize: 17), // iOS 기본 텍스트 크기
            ),
          ),
          TextButton(
            onPressed: () {
              if (_selectedFolderId == folder.id) {
                setState(() => _selectedFolderId = null);
              }
              ref.read(linksProvider.notifier).deleteLinksByFolder(folder.id);
              ref.read(foldersProvider.notifier).deleteFolder(folder.id);
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(S.of(context).folderDeleted),
                  behavior: SnackBarBehavior.floating,
                ),
              );
            },
            style: TextButton.styleFrom(
              foregroundColor: theme.colorScheme.error, // iOS 삭제 색상
            ),
            child: Text(
              S.of(context).delete,
              style: const TextStyle(
                fontSize: 17, // iOS 기본 텍스트 크기
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// 정렬 버튼 위젯
class _SortButton extends StatelessWidget {
  final String label;
  final bool isSelected;
  final Widget? trailing;
  final VoidCallback onTap;
  final VoidCallback? onEditTap;

  const _SortButton({
    required this.label,
    required this.isSelected,
    this.trailing,
    required this.onTap,
    this.onEditTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    
    return GestureDetector(
      onTap: () {
        onTap();
        if (isSelected && onEditTap != null) {
          onEditTap!();
        }
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: isSelected 
              ? theme.colorScheme.primary.withOpacity(0.1)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              label,
              style: theme.textTheme.bodySmall?.copyWith(
                color: isSelected 
                    ? theme.colorScheme.primary
                    : theme.colorScheme.onSurface.withOpacity(0.6),
                fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
              ),
            ),
            if (trailing != null && isSelected) trailing!,
          ],
        ),
      ),
    );
  }
}

// 폴더 리스트 아이템
class _FolderListItem extends StatelessWidget {
  final Folder folder;
  final int linkCount;
  final VoidCallback onTap;
  final VoidCallback? onLongPress;

  const _FolderListItem({
    required this.folder,
    required this.linkCount,
    required this.onTap,
    this.onLongPress,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final folderColor = Color(folder.colorValue);

    final isDark = theme.brightness == Brightness.dark;

    return GestureDetector(
      onTap: onTap,
      onLongPress: onLongPress,
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16), // 최소 44pt 히트 영역
        decoration: BoxDecoration(
          color: isDark ? theme.cardTheme.color : Colors.white,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: folderColor.withOpacity(0.15),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(
                FolderIcons.getIcon(folder.iconName),
                color: folderColor,
                size: 24,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    folderDisplayName(folder, context),
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    S.of(context).nLinks(linkCount),
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurface.withOpacity(0.5),
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              Icons.chevron_right,
              color: theme.colorScheme.onSurface.withOpacity(0.3),
            ),
          ],
        ),
      ),
    );
  }
}

// 폴더 추가 버튼
class _AddFolderButton extends StatelessWidget {
  final VoidCallback onTap;

  const _AddFolderButton({required this.onTap});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final buttonColor = isDark ? Colors.white : Colors.black;

    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        decoration: BoxDecoration(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: buttonColor.withOpacity(isDark ? 0.3 : 0.6),
            width: 1.5,
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.add,
              color: buttonColor,
              size: 22,
            ),
            const SizedBox(width: 8),
            Text(
              S.of(context).addFolder,
              style: theme.textTheme.titleSmall?.copyWith(
                color: buttonColor,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// 토글 스위치 두 개 모양의 설정 아이콘
class _ToggleIcon extends StatelessWidget {
  final Color color;
  const _ToggleIcon({required this.color});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 22,
      height: 20,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          // 상단 토글 (오른쪽 ON)
          _buildToggle(isOn: true),
          const SizedBox(height: 3),
          // 하단 토글 (왼쪽 OFF)
          _buildToggle(isOn: false),
        ],
      ),
    );
  }

  Widget _buildToggle({required bool isOn}) {
    const double height = 8.0;
    const double width = 16.0;
    const double knobSize = 6.0;

    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(height / 2),
        color: color.withOpacity(0.25),
      ),
      child: Align(
        alignment: isOn ? Alignment.centerRight : Alignment.centerLeft,
        child: Container(
          width: knobSize,
          height: knobSize,
          margin: const EdgeInsets.symmetric(horizontal: 1),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: color,
          ),
        ),
      ),
    );
  }
}
