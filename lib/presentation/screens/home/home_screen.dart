import 'package:flutter/cupertino.dart';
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
import '../../widgets/ink_widgets.dart';
import '../../../core/theme/app_colors.dart';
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
      body: SafeArea(
        bottom: false,
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 220),
          switchInCurve: Curves.easeOutCubic,
          switchOutCurve: Curves.easeInCubic,
          child: _selectedFolderId == null
              ? KeyedSubtree(
                  key: const ValueKey('folders'),
                  child: _buildFolderList(context, sortedFolders, sortMode),
                )
              : KeyedSubtree(
                  key: ValueKey(_selectedFolderId),
                  child: _buildFolderDetail(context, displayLinks),
                ),
        ),
      ),
    );
  }

  Widget _buildFolderList(BuildContext context, List<Folder> folders, FolderSortMode sortMode) {
    final c = AppInk.of(context);
    final s = S.of(context);
    final links = ref.watch(linksProvider);
    final recent = List<LinkItem>.from(links)
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    final recentLinks = recent.take(3).toList();

    return ListView(
      padding: const EdgeInsets.only(bottom: 120),
      children: [
        ScreenHeader(
          title: 'Linkdrop',
          subtitle: s.homeSummary(links.length, folders.length),
          actions: [
            HeaderIconButton(
              icon: CupertinoIcons.slider_horizontal_3,
              semanticLabel: s.settings,
              onTap: () => _showSettingsSheet(context),
            ),
          ],
        ),
        SectionBar(
          label: s.foldersLabel,
          trailing: [
            TextToggle(
              label: s.alphabetical,
              selected: sortMode == FolderSortMode.alphabetical,
              onTap: () {
                ref.read(folderSortModeProvider.notifier).state = FolderSortMode.alphabetical;
              },
            ),
            TextToggle(
              label: s.customOrder,
              selected: sortMode == FolderSortMode.custom,
              trailingIcon: CupertinoIcons.pencil,
              onTap: () {
                if (sortMode == FolderSortMode.custom) {
                  _showFolderReorderSheet(context);
                } else {
                  ref.read(folderSortModeProvider.notifier).state = FolderSortMode.custom;
                }
              },
            ),
          ],
        ),
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: kGutter),
          child: Hairline(),
        ),
        for (final folder in folders)
          _FolderListItem(
            folder: folder,
            linkCount: links.where((l) => l.folderId == folder.id).length,
            onTap: () => setState(() => _selectedFolderId = folder.id),
            onLongPress: folder.id != AppConstants.defaultFolderId
                ? () => _showFolderOptions(context, folder)
                : null,
          ),
        _AddFolderButton(onTap: () => _showAddFolderSheet(context)),
        if (recentLinks.isNotEmpty) ...[
          const SizedBox(height: 36),
          SectionBar(label: s.recentlySaved),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: kGutter),
            child: Hairline(),
          ),
          for (final link in recentLinks)
            LinkCard(
              link: link,
              onTap: () => _openLink(link),
              onLongPress: () => _showContextMenu(context, link),
            ),
        ] else
          Padding(
            padding: const EdgeInsets.fromLTRB(kGutter, 40, kGutter, 0),
            child: Text(
              s.noSavedLinksSubtitle,
              style: InkType.body(c.ink3),
            ),
          ),
      ],
    );
  }

  Widget _buildFolderDetail(BuildContext context, List<LinkItem> links) {
    final c = AppInk.of(context);
    final s = S.of(context);
    final folder = ref.read(foldersProvider.notifier).getFolderById(_selectedFolderId!);

    if (folder == null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) setState(() => _selectedFolderId = null);
      });
      return const SizedBox();
    }

    final folderColor = Color(folder.colorValue);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // 뒤로
        GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => setState(() => _selectedFolderId = null),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(kGutter - 6, 12, kGutter, 0),
            child: SizedBox(
              height: 44,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(CupertinoIcons.chevron_left, size: 18, color: c.ink2),
                  const SizedBox(width: 4),
                  Text(
                    s.folders,
                    style: InkType.body(c.ink2).copyWith(fontWeight: FontWeight.w500),
                  ),
                ],
              ),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(kGutter, 4, kGutter, 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(FolderIcons.getIcon(folder.iconName), color: folderColor, size: 24),
              const SizedBox(height: 12),
              Text(
                folderDisplayName(folder, context),
                style: InkType.display(c.ink),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 6),
              Text(
                s.nLinks(links.length),
                style: InkType.meta(c.ink2).copyWith(fontSize: 14),
              ),
            ],
          ),
        ),
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: kGutter),
          child: Hairline(),
        ),
        // 링크 목록
        Expanded(
          child: links.isEmpty
              ? EmptyState(
                  icon: CupertinoIcons.link,
                  title: s.noLinks,
                  subtitle: s.noLinksSubtitle,
                )
              : ListView.builder(
                  padding: const EdgeInsets.only(bottom: 120),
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
      background: const SwipeDeleteBackground(),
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
      isScrollControlled: true,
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

// 폴더 한 줄: 색 아이콘, 이름, 오른쪽에 개수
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
    final c = AppInk.of(context);
    final folderColor = Color(folder.colorValue);

    return InkWell(
      onTap: onTap,
      onLongPress: onLongPress,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: kGutter),
        child: Container(
          height: 64,
          decoration: BoxDecoration(
            border: Border(bottom: BorderSide(color: c.line)),
          ),
          child: Row(
            children: [
              Icon(
                FolderIcons.getIcon(folder.iconName),
                color: folderColor,
                size: 20,
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Text(
                  folderDisplayName(folder, context),
                  style: InkType.headline(c.ink),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 12),
              Text(
                '$linkCount',
                style: InkType.numeral(linkCount == 0 ? c.ink3 : c.ink2),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// 폴더 추가 줄
class _AddFolderButton extends StatelessWidget {
  final VoidCallback onTap;

  const _AddFolderButton({required this.onTap});

  @override
  Widget build(BuildContext context) {
    final c = AppInk.of(context);

    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: kGutter),
        child: SizedBox(
          height: 56,
          child: Row(
            children: [
              Icon(CupertinoIcons.plus, color: c.ink2, size: 18),
              const SizedBox(width: 16),
              Text(
                S.of(context).addFolder,
                style: InkType.body(c.ink2).copyWith(
                  fontSize: 16,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
