import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../data/models/folder.dart';
import '../../../data/models/link_item.dart';
import '../../../l10n/app_localizations.dart';
import '../../providers/link_provider.dart';
import '../../widgets/link_card.dart';
import '../../widgets/empty_state.dart';
import '../home/link_context_menu.dart';
import '../save_link/save_link_sheet.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/utils/folder_utils.dart';

class FolderDetailScreen extends ConsumerWidget {
  final Folder folder;

  const FolderDetailScreen({super.key, required this.folder});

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

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final rawLinks = ref.watch(linksByFolderProvider(folder.id));
    final sortMode = ref.watch(linkSortModeProvider);
    final links = _sortLinks(rawLinks, sortMode);
    final folderColor = Color(folder.colorValue);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                color: folderColor.withOpacity(0.15),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(
                FolderIcons.getIcon(folder.iconName),
                color: folderColor,
                size: 18,
              ),
            ),
            const SizedBox(width: 10),
            Flexible(
              child: Text(
                folderDisplayName(folder, context),
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
      body: links.isEmpty
          ? EmptyState(
              icon: Icons.link_off,
              title: S.of(context).noLinks,
              subtitle: S.of(context).noLinksSubtitle,
              action: ElevatedButton.icon(
                onPressed: () => _showAddLinkSheet(context, folder.id),
                icon: const Icon(Icons.add),
                label: Text(S.of(context).addLink),
              ),
            )
          : Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
                  child: Row(
                    children: [
                      Text(
                        S.of(context).nLinks(links.length),
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurface.withOpacity(0.5),
                        ),
                      ),
                      const Spacer(),
                      _SortChip(
                        label: S.of(context).sortNewest,
                        isSelected: sortMode == LinkSortMode.newest,
                        onTap: () => ref.read(linkSortModeProvider.notifier).state = LinkSortMode.newest,
                      ),
                      const SizedBox(width: 4),
                      _SortChip(
                        label: S.of(context).sortOldest,
                        isSelected: sortMode == LinkSortMode.oldest,
                        onTap: () => ref.read(linkSortModeProvider.notifier).state = LinkSortMode.oldest,
                      ),
                      const SizedBox(width: 4),
                      _SortChip(
                        label: S.of(context).sortByName,
                        isSelected: sortMode == LinkSortMode.byName,
                        onTap: () => ref.read(linkSortModeProvider.notifier).state = LinkSortMode.byName,
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: ListView.builder(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    itemCount: links.length,
                    itemBuilder: (context, index) {
                      final link = links[index];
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
                          notifier.deleteLink(link.id);
                          ScaffoldMessenger.of(context)
                            ..clearSnackBars()
                            ..showSnackBar(
                              SnackBar(
                                content: Text(S.of(context).linkDeleted),
                                behavior: SnackBarBehavior.floating,
                                duration: const Duration(seconds: 4),
                                action: SnackBarAction(
                                  label: S.of(context).undo,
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
                    },
                  ),
                ),
              ],
            ),
      floatingActionButton: FloatingActionButton(
        heroTag: 'folder_detail_fab',
        onPressed: () => _showAddLinkSheet(context, folder.id),
        child: const Icon(Icons.add),
      ),
    );
  }

  Future<void> _openLink(LinkItem link) async {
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

  void _showAddLinkSheet(BuildContext context, String folderId) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => SaveLinkSheet(initialFolderId: folderId),
    );
  }
}

class _SortChip extends StatelessWidget {
  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  const _SortChip({
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: isSelected
              ? theme.colorScheme.primary.withOpacity(0.1)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Text(
          label,
          style: theme.textTheme.bodySmall?.copyWith(
            color: isSelected
                ? theme.colorScheme.primary
                : theme.colorScheme.onSurface.withOpacity(0.6),
            fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
          ),
        ),
      ),
    );
  }
}
