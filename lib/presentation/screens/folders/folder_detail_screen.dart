import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../data/models/folder.dart';
import '../../../data/models/link_item.dart';
import '../../providers/link_provider.dart';
import '../../widgets/link_card.dart';
import '../../widgets/empty_state.dart';
import '../home/link_context_menu.dart';
import '../save_link/save_link_sheet.dart';
import '../../../core/constants/app_constants.dart';

class FolderDetailScreen extends ConsumerWidget {
  final Folder folder;

  const FolderDetailScreen({super.key, required this.folder});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final links = ref.watch(linksByFolderProvider(folder.id));
    final folderColor = Color(folder.colorValue);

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
                folder.name,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
      body: links.isEmpty
          ? EmptyState(
              icon: Icons.link_off,
              title: '링크가 없습니다',
              subtitle: '이 폴더에 링크를 추가해보세요',
              action: ElevatedButton.icon(
                onPressed: () => _showAddLinkSheet(context, folder.id),
                icon: const Icon(Icons.add),
                label: const Text('링크 추가'),
              ),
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
      floatingActionButton: FloatingActionButton(
        heroTag: 'folder_detail_fab',
        onPressed: () => _showAddLinkSheet(context, folder.id),
        child: const Icon(Icons.add),
      ),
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

  void _showAddLinkSheet(BuildContext context, String folderId) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => SaveLinkSheet(initialFolderId: folderId),
    );
  }
}
