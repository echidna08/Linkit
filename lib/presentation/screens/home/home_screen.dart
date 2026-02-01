import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../data/models/link_item.dart';
import '../../../data/models/folder.dart';
import '../../providers/link_provider.dart';
import '../../providers/folder_provider.dart';
import '../../widgets/link_card.dart';
import '../../widgets/empty_state.dart';
import '../save_link/save_link_sheet.dart';
import '../folders/add_folder_sheet.dart';
import '../settings/settings_screen.dart';
import 'link_context_menu.dart';
import 'folder_reorder_sheet.dart';
import '../../../core/constants/app_constants.dart';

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

    // 정렬된 폴더 목록
    List<Folder> sortedFolders = List.from(folders);
    if (sortMode == FolderSortMode.alphabetical) {
      sortedFolders.sort((a, b) => a.name.compareTo(b.name));
    }

    // 선택된 폴더의 링크
    List<LinkItem> displayLinks = _selectedFolderId != null
        ? allLinks.where((l) => l.folderId == _selectedFolderId).toList()
        : [];

    return Scaffold(
      appBar: AppBar(
        title: const Text('링크드롭'),
        actions: [
          IconButton(
            icon: const Icon(Icons.settings_outlined),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const SettingsScreen()),
              );
            },
          ),
        ],
      ),
      body: _selectedFolderId == null
          ? _buildFolderList(context, sortedFolders, sortMode)
          : _buildFolderDetail(context, displayLinks),
      floatingActionButton: _selectedFolderId != null
          ? FloatingActionButton(
              onPressed: () => _showAddLinkSheet(context),
              child: const Icon(Icons.add),
            )
          : null,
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
                '${folders.length}개의 폴더',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurface.withOpacity(0.6),
                ),
              ),
              const Spacer(),
              _SortButton(
                label: '가나다순',
                isSelected: sortMode == FolderSortMode.alphabetical,
                onTap: () {
                  ref.read(folderSortModeProvider.notifier).state = FolderSortMode.alphabetical;
                },
              ),
              const SizedBox(width: 4),
              _SortButton(
                label: '사용자 지정',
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
                      folder.name,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Text(
                      '${links.length}개의 링크',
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
                  title: '링크가 없습니다',
                  subtitle: '이 폴더에 링크를 추가해보세요',
                )
              : ListView.builder(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  itemCount: links.length,
                  itemBuilder: (context, index) {
                    final link = links[index];
                    return LinkCard(
                      link: link,
                      onTap: () => _openLink(link),
                      onLongPress: () => _showContextMenu(context, link),
                    );
                  },
                ),
        ),
      ],
    );
  }

  void _showFolderReorderSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => const FolderReorderSheet(),
    );
  }

  Future<void> _openLink(LinkItem link) async {
    final uri = Uri.parse(link.url);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  void _showContextMenu(BuildContext context, LinkItem link) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) => LinkContextMenu(link: link),
    );
  }

  void _showAddLinkSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => SaveLinkSheet(initialFolderId: _selectedFolderId),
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
                title: const Text('수정'),
                onTap: () {
                  Navigator.pop(context);
                  _showEditFolderSheet(context, folder);
                },
              ),
              ListTile(
                leading: const Icon(Icons.delete_outline, color: Colors.red),
                title: const Text('삭제', style: TextStyle(color: Colors.red)),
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
    final linkCount = ref.read(linksProvider).where((l) => l.folderId == folder.id).length;
    
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('폴더 삭제'),
        content: Text(
          linkCount > 0
              ? '이 폴더를 삭제하면 $linkCount개의 링크도 함께 삭제됩니다.\n정말 삭제하시겠습니까?'
              : '이 폴더를 삭제하시겠습니까?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('취소'),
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
                const SnackBar(
                  content: Text('폴더가 삭제되었습니다'),
                  behavior: SnackBarBehavior.floating,
                ),
              );
            },
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('삭제'),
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
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF334155) : const Color(0xFFF1F5F9),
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
                    folder.name,
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '$linkCount개의 링크',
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

    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: theme.colorScheme.primary.withOpacity(0.3),
            width: 1.5,
            style: BorderStyle.solid,
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.add,
              color: theme.colorScheme.primary,
              size: 22,
            ),
            const SizedBox(width: 8),
            Text(
              '폴더 추가',
              style: theme.textTheme.titleSmall?.copyWith(
                color: theme.colorScheme.primary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
