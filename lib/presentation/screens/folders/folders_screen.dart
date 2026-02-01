import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../data/models/folder.dart';
import '../../providers/folder_provider.dart';
import '../../providers/link_provider.dart';
import '../../widgets/folder_card.dart';
import '../../widgets/empty_state.dart';
import 'folder_detail_screen.dart';
import 'add_folder_sheet.dart';
import '../../../core/constants/app_constants.dart';

class FoldersScreen extends ConsumerWidget {
  const FoldersScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final folders = ref.watch(foldersProvider);
    final links = ref.watch(linksProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('폴더'),
        actions: [
          IconButton(
            icon: const Icon(Icons.create_new_folder_outlined),
            onPressed: () => _showAddFolderSheet(context),
          ),
        ],
      ),
      body: folders.isEmpty
          ? EmptyState(
              icon: Icons.folder_off,
              title: '폴더가 없습니다',
              subtitle: '폴더를 추가하여 링크를 정리하세요',
              action: ElevatedButton.icon(
                onPressed: () => _showAddFolderSheet(context),
                icon: const Icon(Icons.add),
                label: const Text('폴더 추가'),
              ),
            )
          : ReorderableListView.builder(
              padding: const EdgeInsets.symmetric(vertical: 8),
              itemCount: folders.length,
              onReorder: (oldIndex, newIndex) {
                if (newIndex > oldIndex) newIndex--;
                final reorderedFolders = List<Folder>.from(folders);
                final folder = reorderedFolders.removeAt(oldIndex);
                reorderedFolders.insert(newIndex, folder);
                ref.read(foldersProvider.notifier).reorderFolders(reorderedFolders);
              },
              itemBuilder: (context, index) {
                final folder = folders[index];
                final linkCount = links.where((l) => l.folderId == folder.id).length;
                return FolderCard(
                  key: ValueKey(folder.id),
                  folder: folder,
                  linkCount: linkCount,
                  onTap: () => _openFolderDetail(context, folder),
                  onLongPress: folder.id != AppConstants.defaultFolderId
                      ? () => _showFolderOptions(context, ref, folder)
                      : null,
                );
              },
            ),
      floatingActionButton: FloatingActionButton(
        heroTag: 'folders_fab',
        onPressed: () => _showAddFolderSheet(context),
        child: const Icon(Icons.create_new_folder),
      ),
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

  void _openFolderDetail(BuildContext context, Folder folder) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => FolderDetailScreen(folder: folder),
      ),
    );
  }

  void _showFolderOptions(BuildContext context, WidgetRef ref, Folder folder) {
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
                  _confirmDeleteFolder(context, ref, folder);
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

  void _confirmDeleteFolder(BuildContext context, WidgetRef ref, Folder folder) {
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
