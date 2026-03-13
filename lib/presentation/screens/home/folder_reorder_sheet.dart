import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../data/models/folder.dart';
import '../../../l10n/app_localizations.dart';
import '../../providers/folder_provider.dart';
import '../../providers/link_provider.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/utils/folder_utils.dart';

class FolderReorderSheet extends ConsumerStatefulWidget {
  const FolderReorderSheet({super.key});

  @override
  ConsumerState<FolderReorderSheet> createState() => _FolderReorderSheetState();
}

class _FolderReorderSheetState extends ConsumerState<FolderReorderSheet> {
  late List<Folder> _folders;

  @override
  void initState() {
    super.initState();
    _folders = List.from(ref.read(foldersProvider));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final links = ref.watch(linksProvider);
    final screenHeight = MediaQuery.of(context).size.height;

    return Container(
      height: screenHeight * 0.7,
      decoration: BoxDecoration(
        color: theme.scaffoldBackgroundColor,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
      ),
      child: Column(
        children: [
          // 핸들
          Container(
            width: 40,
            height: 4,
            margin: const EdgeInsets.symmetric(vertical: 12),
            decoration: BoxDecoration(
              color: theme.colorScheme.onSurface.withOpacity(0.2),
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          // 헤더
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
            child: Row(
              children: [
                Text(
                  S.of(context).reorderFolders,
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const Spacer(),
                TextButton(
                  onPressed: () {
                    ref.read(foldersProvider.notifier).reorderFolders(_folders);
                    final msg = S.of(context).folderOrderSaved;
                    Navigator.pop(context);
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(msg),
                        behavior: SnackBarBehavior.floating,
                      ),
                    );
                  },
                  child: Text(S.of(context).done),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Row(
              children: [
                Icon(
                  Icons.info_outline,
                  size: 16,
                  color: theme.colorScheme.onSurface.withOpacity(0.5),
                ),
                const SizedBox(width: 8),
                Text(
                  S.of(context).dragToReorder,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurface.withOpacity(0.5),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          const Divider(height: 1),
          // 폴더 리스트
          Expanded(
            child: ReorderableListView.builder(
              padding: const EdgeInsets.symmetric(vertical: 8),
              itemCount: _folders.length,
              onReorder: (oldIndex, newIndex) {
                setState(() {
                  if (newIndex > oldIndex) newIndex--;
                  final folder = _folders.removeAt(oldIndex);
                  _folders.insert(newIndex, folder);
                });
              },
              itemBuilder: (context, index) {
                final folder = _folders[index];
                final linkCount = links.where((l) => l.folderId == folder.id).length;
                return _ReorderableFolderTile(
                  key: ValueKey(folder.id),
                  folder: folder,
                  linkCount: linkCount,
                  index: index,
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _ReorderableFolderTile extends StatelessWidget {
  final Folder folder;
  final int linkCount;
  final int index;

  const _ReorderableFolderTile({
    super.key,
    required this.folder,
    required this.linkCount,
    required this.index,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final folderColor = Color(folder.colorValue);
    final isDark = theme.brightness == Brightness.dark;

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF334155) : const Color(0xFFF1F5F9),
        borderRadius: BorderRadius.circular(12),
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        leading: Container(
          width: 44,
          height: 44,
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
        title: Text(
          folderDisplayName(folder, context),
          style: theme.textTheme.titleSmall?.copyWith(
            fontWeight: FontWeight.w500,
          ),
        ),
        subtitle: Text(
          S.of(context).nLinks(linkCount),
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurface.withOpacity(0.5),
          ),
        ),
        trailing: ReorderableDragStartListener(
          index: index,
          child: Container(
            padding: const EdgeInsets.all(8),
            child: Icon(
              Icons.drag_handle,
              color: theme.colorScheme.onSurface.withOpacity(0.4),
            ),
          ),
        ),
      ),
    );
  }
}
