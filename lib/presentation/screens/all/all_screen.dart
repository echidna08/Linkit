import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../data/models/link_item.dart';
import '../../../core/utils/path_utils.dart';
import '../../../l10n/app_localizations.dart';
import '../../providers/link_provider.dart';
import '../../providers/folder_provider.dart';
import '../../providers/premium_provider.dart';
import '../../widgets/link_card.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/ink_widgets.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/constants/app_constants.dart';
import '../home/link_context_menu.dart';
import '../settings/settings_screen.dart';
import '../image_viewer_screen.dart';
import '../premium/paywall_sheet.dart';
import '../../../core/utils/folder_utils.dart';

// 탭 모드
enum AllTabMode { links, images }

class AllScreen extends ConsumerStatefulWidget {
  const AllScreen({super.key});

  @override
  ConsumerState<AllScreen> createState() => _AllScreenState();
}

class _AllScreenState extends ConsumerState<AllScreen> {
  final _searchController = TextEditingController();
  bool _isSearching = false;
  AllTabMode _currentTab = AllTabMode.links;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final searchQuery = ref.watch(searchQueryProvider);
    final c = AppInk.of(context);
    final s = S.of(context);

    final sortMode = ref.watch(linkSortModeProvider);
    final isMultiSelect = ref.watch(multiSelectModeProvider);
    final selectedIds = ref.watch(selectedLinkIdsProvider);

    // 검색 결과 또는 정렬된 전체 링크
    List<LinkItem> displayLinks;
    if (_isSearching && searchQuery.isNotEmpty) {
      displayLinks = ref.watch(searchResultsProvider);
    } else {
      displayLinks = ref.watch(sortedLinksProvider);
    }

    // 링크만 필터링 (링크 탭용 - 이미지 제외)
    final linkOnlyLinks = displayLinks.where((l) => !l.isImage).toList();

    // 이미지만 필터링 (이미지 탭용)
    final imageLinks = displayLinks.where((l) => l.isImage).toList();

    final Widget header;
    if (isMultiSelect) {
      final allSelected = selectedIds.length == linkOnlyLinks.length;
      header = _buildSelectHeader(context, selectedIds, linkOnlyLinks, allSelected);
    } else if (_isSearching) {
      header = _buildSearchHeader(context);
    } else {
      header = ScreenHeader(
        title: s.allTab,
        subtitle: s.allSummary(linkOnlyLinks.length, imageLinks.length),
        actions: [
          HeaderIconButton(
            icon: CupertinoIcons.search,
            semanticLabel: s.searchLinks,
            onTap: () => setState(() => _isSearching = true),
          ),
          HeaderIconButton(
            icon: CupertinoIcons.checkmark_circle,
            semanticLabel: s.selectAll,
            onTap: () => _enterMultiSelectMode(context),
          ),
          HeaderIconButton(
            icon: CupertinoIcons.slider_horizontal_3,
            semanticLabel: s.settings,
            onTap: () => _showSettingsSheet(context),
          ),
        ],
      );
    }

    return Scaffold(
      bottomNavigationBar: isMultiSelect && selectedIds.isNotEmpty
          ? _buildMultiSelectBar(context, selectedIds)
          : null,
      body: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            header,
            // 탭 + 정렬
            Padding(
              padding: const EdgeInsets.fromLTRB(kGutter, 0, kGutter - 8, 0),
              child: Row(
                children: [
                  _TabButton(
                    label: s.links,
                    count: linkOnlyLinks.length,
                    isSelected: _currentTab == AllTabMode.links,
                    onTap: () => setState(() => _currentTab = AllTabMode.links),
                  ),
                  const SizedBox(width: 20),
                  _TabButton(
                    label: s.images,
                    count: imageLinks.length,
                    isSelected: _currentTab == AllTabMode.images,
                    onTap: () => setState(() => _currentTab = AllTabMode.images),
                  ),
                  const Spacer(),
                  if (_currentTab == AllTabMode.links)
                    GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () => _showSortSheet(context, sortMode),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              switch (sortMode) {
                                LinkSortMode.newest => s.sortNewest,
                                LinkSortMode.oldest => s.sortOldest,
                                LinkSortMode.byName => s.sortByName,
                              },
                              style: InkType.meta(c.ink2).copyWith(fontWeight: FontWeight.w500),
                            ),
                            const SizedBox(width: 4),
                            Icon(CupertinoIcons.chevron_down, size: 11, color: c.ink2),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ),
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: kGutter),
              child: Hairline(),
            ),
            // 컨텐츠
            Expanded(
              child: _currentTab == AllTabMode.links
                  ? _buildLinksList(linkOnlyLinks)
                  : _buildImagesGrid(imageLinks),
            ),
          ],
        ),
      ),
    );
  }

  void _showSortSheet(BuildContext context, LinkSortMode current) {
    final s = S.of(context);
    final options = {
      LinkSortMode.newest: s.sortNewest,
      LinkSortMode.oldest: s.sortOldest,
      LinkSortMode.byName: s.sortByName,
    };
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) {
        final c = AppInk.of(sheetContext);
        return Container(
          decoration: BoxDecoration(
            color: c.paper,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
          ),
          child: SafeArea(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const SheetGrabber(),
                for (final entry in options.entries)
                  InkWell(
                    onTap: () {
                      ref.read(linkSortModeProvider.notifier).state = entry.key;
                      Navigator.pop(sheetContext);
                    },
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: kGutter),
                      child: Container(
                        height: 56,
                        decoration: BoxDecoration(
                          border: Border(bottom: BorderSide(color: c.line)),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                entry.value,
                                style: InkType.headline(
                                  entry.key == current ? c.ink : c.ink2,
                                ).copyWith(
                                  fontSize: 17,
                                  fontWeight: entry.key == current
                                      ? FontWeight.w700
                                      : FontWeight.w400,
                                ),
                              ),
                            ),
                            if (entry.key == current)
                              Icon(CupertinoIcons.checkmark, size: 18, color: c.accent),
                          ],
                        ),
                      ),
                    ),
                  ),
                const SizedBox(height: 8),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildSearchHeader(BuildContext context) {
    final c = AppInk.of(context);
    final s = S.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(kGutter, 20, 12, 20),
      child: Row(
        children: [
          Icon(CupertinoIcons.search, size: 20, color: c.ink3),
          const SizedBox(width: 10),
          Expanded(
            child: TextField(
              controller: _searchController,
              autofocus: true,
              cursorColor: c.accent,
              decoration: InputDecoration(
                hintText: s.searchLinks,
                filled: false,
                isCollapsed: true,
                contentPadding: const EdgeInsets.symmetric(vertical: 12),
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                hintStyle: InkType.headline(c.ink3).copyWith(fontWeight: FontWeight.w400),
              ),
              style: InkType.headline(c.ink).copyWith(fontWeight: FontWeight.w500),
              onChanged: (value) {
                ref.read(searchQueryProvider.notifier).state = value;
              },
            ),
          ),
          HeaderIconButton(
            icon: CupertinoIcons.xmark,
            semanticLabel: s.cancel,
            onTap: () {
              setState(() {
                _isSearching = false;
                _searchController.clear();
                ref.read(searchQueryProvider.notifier).state = '';
              });
            },
          ),
        ],
      ),
    );
  }

  Widget _buildSelectHeader(
    BuildContext context,
    Set<String> selectedIds,
    List<LinkItem> linkOnlyLinks,
    bool allSelected,
  ) {
    final c = AppInk.of(context);
    final s = S.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(kGutter - 10, 20, 12, 20),
      child: Row(
        children: [
          HeaderIconButton(
            icon: CupertinoIcons.xmark,
            semanticLabel: s.cancel,
            onTap: _exitMultiSelect,
          ),
          const SizedBox(width: 4),
          Expanded(
            child: Text(
              s.nSelected(selectedIds.length),
              style: InkType.headline(c.ink).copyWith(fontSize: 22),
            ),
          ),
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () {
              ref.read(selectedLinkIdsProvider.notifier).state =
                  allSelected ? {} : linkOnlyLinks.map((l) => l.id).toSet();
            },
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Text(
                allSelected ? s.deselectAll : s.selectAll,
                style: InkType.body(c.ink).copyWith(fontWeight: FontWeight.w600),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLinksList(List<LinkItem> links) {
    if (links.isEmpty) {
      return EmptyState(
        icon: CupertinoIcons.link,
        title: S.of(context).noSavedLinks,
        subtitle: S.of(context).noSavedLinksSubtitle,
      );
    }

    return RefreshIndicator(
      onRefresh: () async {
        await ref.read(linksProvider.notifier).loadLinks();
      },
      child: ListView.builder(
        padding: const EdgeInsets.only(bottom: 120),
        itemCount: links.length,
        itemBuilder: (context, index) {
          final link = links[index];
          final isMultiSelect = ref.watch(multiSelectModeProvider);
          if (isMultiSelect) {
            final selectedIds = ref.watch(selectedLinkIdsProvider);
            final isSelected = selectedIds.contains(link.id);
            return GestureDetector(
              onTap: () => _toggleSelection(link.id),
              behavior: HitTestBehavior.opaque,
              child: Row(
                children: [
                  Padding(
                    padding: const EdgeInsets.only(left: kGutter),
                    child: Icon(
                      isSelected
                          ? CupertinoIcons.checkmark_circle_fill
                          : CupertinoIcons.circle,
                      color: isSelected
                          ? AppInk.of(context).accent
                          : AppInk.of(context).ink3,
                      size: 22,
                    ),
                  ),
                  Expanded(
                    child: LinkCard(
                      link: link,
                      onTap: () => _toggleSelection(link.id),
                      onLongPress: () {},
                    ),
                  ),
                ],
              ),
            );
          }
          return _buildDismissibleLink(link);
        },
      ),
    );
  }

  Widget _buildDismissibleLink(LinkItem link) {
    return Dismissible(
      key: ValueKey(link.id),
      direction: DismissDirection.endToStart,
      background: const SwipeDeleteBackground(),
      confirmDismiss: (_) async => true,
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

  Widget _buildImagesGrid(List<LinkItem> links) {
    if (links.isEmpty) {
      return EmptyState(
        icon: CupertinoIcons.photo,
        title: S.of(context).noImageLinks,
        subtitle: S.of(context).noImageLinksSubtitle,
      );
    }

    return GridView.builder(
      padding: const EdgeInsets.fromLTRB(kGutter, 16, kGutter, 120),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        mainAxisSpacing: 20,
        crossAxisSpacing: 12,
        childAspectRatio: 0.78,
      ),
      itemCount: links.length,
      itemBuilder: (context, index) {
        final link = links[index];
        return _ImageCard(
          link: link,
          onTap: () => _openLink(link),
          onLongPress: () => _showContextMenu(context, link),
        );
      },
    );
  }

  Future<void> _openLink(LinkItem link) async {
    if (isLocalFilePath(link.url) || isLocalFilePath(link.thumbnailUrl)) {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => ImageViewer(
            imageUrl: link.thumbnailUrl ?? link.url,
          ),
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

  void _enterMultiSelectMode(BuildContext context) {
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
    ref.read(multiSelectModeProvider.notifier).state = true;
    ref.read(selectedLinkIdsProvider.notifier).state = {};
  }

  void _exitMultiSelect() {
    ref.read(multiSelectModeProvider.notifier).state = false;
    ref.read(selectedLinkIdsProvider.notifier).state = {};
  }

  void _toggleSelection(String linkId) {
    final current = Set<String>.from(ref.read(selectedLinkIdsProvider));
    if (current.contains(linkId)) {
      current.remove(linkId);
    } else {
      current.add(linkId);
    }
    ref.read(selectedLinkIdsProvider.notifier).state = current;
  }

  Widget _buildMultiSelectBar(BuildContext context, Set<String> selectedIds) {
    final c = AppInk.of(context);
    return Container(
      padding: EdgeInsets.fromLTRB(kGutter, 12, kGutter, MediaQuery.of(context).padding.bottom + 12),
      decoration: BoxDecoration(
        color: c.paper,
        border: Border(top: BorderSide(color: c.line)),
      ),
      child: Row(
        children: [
          Expanded(
            child: _BarButton(
              icon: CupertinoIcons.folder,
              label: S.of(context).moveSelected,
              foreground: c.ink,
              border: c.ink,
              onTap: () => _showMultiSelectFolderPicker(context, selectedIds),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: _BarButton(
              icon: CupertinoIcons.trash,
              label: S.of(context).deleteSelected,
              foreground: Colors.white,
              background: c.danger,
              onTap: () {
                ref.read(linksProvider.notifier).deleteLinks(selectedIds);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(S.of(context).nLinksDeleted(selectedIds.length)),
                    behavior: SnackBarBehavior.floating,
                  ),
                );
                _exitMultiSelect();
              },
            ),
          ),
        ],
      ),
    );
  }

  void _showMultiSelectFolderPicker(BuildContext context, Set<String> selectedIds) {
    final folders = ref.read(foldersProvider);
    final c = AppInk.of(context);
    final sheetBg = c.paper;
    final cardColor = c.surface;

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        decoration: BoxDecoration(
          color: sheetBg,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(18)),
        ),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 6, 16, 8),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 36, height: 5,
                  margin: const EdgeInsets.only(bottom: 16),
                  decoration: BoxDecoration(
                    color: c.line,
                    borderRadius: BorderRadius.circular(2.5),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Text(
                    S.of(context).selectFolder,
                    style: TextStyle(
                      fontSize: 15, fontWeight: FontWeight.w600,
                      color: c.ink,
                    ),
                  ),
                ),
                Container(
                  decoration: BoxDecoration(
                    color: cardColor,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: c.line),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: ListView.separated(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    padding: EdgeInsets.zero,
                    itemCount: folders.length,
                    separatorBuilder: (_, __) => Padding(
                      padding: const EdgeInsets.only(left: 48),
                      child: Container(
                        height: 0.5,
                        color: c.line,
                      ),
                    ),
                    itemBuilder: (context, index) {
                      final folder = folders[index];
                      return CupertinoButton(
                        padding: EdgeInsets.zero,
                        onPressed: () {
                          ref.read(linksProvider.notifier).moveLinksToFolder(selectedIds, folder.id);
                          Navigator.pop(context);
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(S.of(context).nLinksMoved(selectedIds.length, folderDisplayName(folder, context))),
                              behavior: SnackBarBehavior.floating,
                            ),
                          );
                          _exitMultiSelect();
                        },
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                          child: Row(
                            children: [
                              Icon(FolderIcons.getIcon(folder.iconName), color: Color(folder.colorValue), size: 20),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  folderDisplayName(folder, context),
                                  style: TextStyle(fontSize: 16, color: c.ink),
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
      ),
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

}

// 글자 탭: 이름 + 개수, 선택되면 아래에 먹색 줄
class _TabButton extends StatelessWidget {
  final String label;
  final int count;
  final bool isSelected;
  final VoidCallback onTap;

  const _TabButton({
    required this.label,
    required this.count,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final c = AppInk.of(context);

    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        height: 44,
        decoration: BoxDecoration(
          border: Border(
            bottom: BorderSide(
              color: isSelected ? c.ink : Colors.transparent,
              width: 2,
            ),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              label,
              style: TextStyle(
                fontFamily: 'Pretendard',
                fontSize: 16,
                letterSpacing: -0.2,
                fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                color: isSelected ? c.ink : c.ink3,
              ),
            ),
            const SizedBox(width: 6),
            Text(
              '$count',
              style: InkType.meta(isSelected ? c.accent : c.ink3).copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _BarButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color foreground;
  final Color? background;
  final Color? border;
  final VoidCallback onTap;

  const _BarButton({
    required this.icon,
    required this.label,
    required this.foreground,
    this.background,
    this.border,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        height: 50,
        decoration: BoxDecoration(
          color: background,
          borderRadius: BorderRadius.circular(10),
          border: border != null ? Border.all(color: border!) : null,
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 18, color: foreground),
            const SizedBox(width: 8),
            Text(
              label,
              style: TextStyle(
                fontFamily: 'Pretendard',
                fontSize: 15,
                fontWeight: FontWeight.w600,
                color: foreground,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// 이미지 칸: 사진 아래에 제목과 도메인
class _ImageCard extends StatelessWidget {
  final LinkItem link;
  final VoidCallback onTap;
  final VoidCallback onLongPress;

  const _ImageCard({
    required this.link,
    required this.onTap,
    required this.onLongPress,
  });

  @override
  Widget build(BuildContext context) {
    final c = AppInk.of(context);

    return GestureDetector(
      onTap: onTap,
      onLongPress: onLongPress,
      behavior: HitTestBehavior.opaque,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: Container(
                width: double.infinity,
                color: c.fill,
                child: _buildImageWidget(c),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            link.title,
            style: InkType.meta(c.ink).copyWith(fontWeight: FontWeight.w600),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 2),
          Text(
            link.domain ?? '',
            style: InkType.meta(c.ink3).copyWith(fontSize: 12),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }

  Widget _buildImageWidget(AppInk c) {
    final imageUrl = link.thumbnailUrl ?? link.url;
    Widget broken() =>
        Center(child: Icon(CupertinoIcons.photo, color: c.ink3, size: 28));

    // 로컬 파일인 경우
    if (isLocalFilePath(imageUrl)) {
      try {
        final file = getFileFromPath(imageUrl);
        return Image.file(
          file,
          fit: BoxFit.cover,
          errorBuilder: (context, error, stackTrace) => broken(),
        );
      } catch (e) {
        return broken();
      }
    }

    // 네트워크 이미지
    return Image.network(
      imageUrl,
      fit: BoxFit.cover,
      errorBuilder: (context, error, stackTrace) => broken(),
    );
  }
}
