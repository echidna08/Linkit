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
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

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

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: isMultiSelect
            ? IconButton(
                icon: const Icon(Icons.close),
                onPressed: _exitMultiSelect,
              )
            : null,
        title: isMultiSelect
            ? Text(
                S.of(context).nSelected(selectedIds.length),
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              )
            : _isSearching
                ? TextField(
                    controller: _searchController,
                    autofocus: true,
                    decoration: InputDecoration(
                      hintText: S.of(context).searchLinks,
                      border: InputBorder.none,
                      hintStyle: TextStyle(
                        color: theme.colorScheme.onSurface.withOpacity(0.5),
                      ),
                    ),
                    style: theme.textTheme.bodyLarge,
                    onChanged: (value) {
                      ref.read(searchQueryProvider.notifier).state = value;
                    },
                  )
                : null,
        titleSpacing: 20,
        actions: isMultiSelect
            ? [
                CupertinoButton(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  onPressed: () {
                    final allIds = linkOnlyLinks.map((l) => l.id).toSet();
                    if (selectedIds.length == linkOnlyLinks.length) {
                      ref.read(selectedLinkIdsProvider.notifier).state = {};
                    } else {
                      ref.read(selectedLinkIdsProvider.notifier).state = allIds;
                    }
                  },
                  child: Text(
                    selectedIds.length == linkOnlyLinks.length
                        ? S.of(context).deselectAll
                        : S.of(context).selectAll,
                    style: TextStyle(fontSize: 15, color: theme.colorScheme.primary),
                  ),
                ),
              ]
            : [
                IconButton(
                  icon: Icon(_isSearching ? Icons.close : Icons.search),
                  iconSize: 24,
                  constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
                  onPressed: () {
                    setState(() {
                      _isSearching = !_isSearching;
                      if (!_isSearching) {
                        _searchController.clear();
                        ref.read(searchQueryProvider.notifier).state = '';
                      }
                    });
                  },
                ),
                GestureDetector(
                  onTap: () => _enterMultiSelectMode(context),
                  behavior: HitTestBehavior.opaque,
                  child: Container(
                    width: 44,
                    height: 44,
                    alignment: Alignment.center,
                    child: Icon(
                      CupertinoIcons.checkmark_square,
                      size: 22,
                      color: isDark ? Colors.white : Colors.black,
                    ),
                  ),
                ),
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
      bottomNavigationBar: isMultiSelect && selectedIds.isNotEmpty
          ? _buildMultiSelectBar(context, selectedIds)
          : null,
      body: Column(
        children: [
          // 탭 선택
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Expanded(
                  child: _TabButton(
                    label: S.of(context).links,
                    iconData: Icons.link,
                    count: displayLinks.length,
                    isSelected: _currentTab == AllTabMode.links,
                    onTap: () => setState(() => _currentTab = AllTabMode.links),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _TabButton(
                    label: S.of(context).images,
                    iconData: Icons.image_outlined,
                    count: imageLinks.length,
                    isSelected: _currentTab == AllTabMode.images,
                    onTap: () => setState(() => _currentTab = AllTabMode.images),
                  ),
                ),
              ],
            ),
          ),
          // 정렬 옵션
          if (_currentTab == AllTabMode.links)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: [
                  Text(
                    '${linkOnlyLinks.length} ${S.of(context).links}',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurface.withOpacity(0.5),
                    ),
                  ),
                  const Spacer(),
                  _LinkSortButton(
                    label: S.of(context).sortNewest,
                    isSelected: sortMode == LinkSortMode.newest,
                    onTap: () => ref.read(linkSortModeProvider.notifier).state = LinkSortMode.newest,
                  ),
                  const SizedBox(width: 4),
                  _LinkSortButton(
                    label: S.of(context).sortOldest,
                    isSelected: sortMode == LinkSortMode.oldest,
                    onTap: () => ref.read(linkSortModeProvider.notifier).state = LinkSortMode.oldest,
                  ),
                  const SizedBox(width: 4),
                  _LinkSortButton(
                    label: S.of(context).sortByName,
                    isSelected: sortMode == LinkSortMode.byName,
                    onTap: () => ref.read(linkSortModeProvider.notifier).state = LinkSortMode.byName,
                  ),
                ],
              ),
            ),
          if (_currentTab == AllTabMode.links) const SizedBox(height: 8),
          // 컨텐츠
          Expanded(
            child: _currentTab == AllTabMode.links
                ? _buildLinksList(linkOnlyLinks)
                : _buildImagesGrid(imageLinks),
          ),
        ],
      ),
    );
  }

  Widget _buildLinksList(List<LinkItem> links) {
    if (links.isEmpty) {
      return EmptyState(
        icon: Icons.link_off,
        title: S.of(context).noSavedLinks,
        subtitle: S.of(context).noSavedLinksSubtitle,
      );
    }

    return RefreshIndicator(
      onRefresh: () async {
        await ref.read(linksProvider.notifier).loadLinks();
      },
      child: ListView.builder(
        padding: const EdgeInsets.only(bottom: 80),
        itemCount: links.length,
        itemBuilder: (context, index) {
          final link = links[index];
          final isMultiSelect = ref.watch(multiSelectModeProvider);
          if (isMultiSelect) {
            final selectedIds = ref.watch(selectedLinkIdsProvider);
            final isSelected = selectedIds.contains(link.id);
            return GestureDetector(
              onTap: () => _toggleSelection(link.id),
              child: Row(
                children: [
                  Padding(
                    padding: const EdgeInsets.only(left: 12),
                    child: Icon(
                      isSelected
                          ? CupertinoIcons.checkmark_circle_fill
                          : CupertinoIcons.circle,
                      color: isSelected
                          ? Theme.of(context).colorScheme.primary
                          : const Color(0xFF8E8E93),
                      size: 24,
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
        icon: Icons.image_not_supported_outlined,
        title: S.of(context).noImageLinks,
        subtitle: S.of(context).noImageLinksSubtitle,
      );
    }

    return GridView.builder(
      padding: const EdgeInsets.all(12),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        mainAxisSpacing: 12,
        crossAxisSpacing: 12,
        childAspectRatio: 1,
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
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    return Container(
      padding: EdgeInsets.fromLTRB(16, 12, 16, MediaQuery.of(context).padding.bottom + 12),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1C1C1E) : Colors.white,
        border: Border(
          top: BorderSide(
            color: isDark ? const Color(0xFF38383A) : const Color(0xFFE5E5EA),
          ),
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: CupertinoButton(
              padding: const EdgeInsets.symmetric(vertical: 12),
              color: isDark ? const Color(0xFF2C2C2E) : const Color(0xFFF2F2F7),
              borderRadius: BorderRadius.circular(12),
              onPressed: () => _showMultiSelectFolderPicker(context, selectedIds),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(CupertinoIcons.folder, size: 18, color: isDark ? Colors.white : Colors.black),
                  const SizedBox(width: 8),
                  Text(
                    S.of(context).moveSelected,
                    style: TextStyle(fontSize: 15, color: isDark ? Colors.white : Colors.black),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: CupertinoButton(
              padding: const EdgeInsets.symmetric(vertical: 12),
              color: const Color(0xFFFF3B30),
              borderRadius: BorderRadius.circular(12),
              onPressed: () {
                ref.read(linksProvider.notifier).deleteLinks(selectedIds);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(S.of(context).nLinksDeleted(selectedIds.length)),
                    behavior: SnackBarBehavior.floating,
                  ),
                );
                _exitMultiSelect();
              },
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(CupertinoIcons.trash, size: 18, color: Colors.white),
                  const SizedBox(width: 8),
                  Text(
                    S.of(context).deleteSelected,
                    style: const TextStyle(fontSize: 15, color: Colors.white),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _showMultiSelectFolderPicker(BuildContext context, Set<String> selectedIds) {
    final folders = ref.read(foldersProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final sheetBg = isDark ? const Color(0xFF1C1C1E) : const Color(0xFFF2F2F7);
    final cardColor = isDark ? const Color(0xFF2C2C2E) : Colors.white;

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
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
                  margin: const EdgeInsets.only(bottom: 16),
                  decoration: BoxDecoration(
                    color: isDark ? Colors.white.withOpacity(0.2) : Colors.black.withOpacity(0.15),
                    borderRadius: BorderRadius.circular(2.5),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Text(
                    S.of(context).selectFolder,
                    style: TextStyle(
                      fontSize: 15, fontWeight: FontWeight.w600,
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
                      child: Container(
                        height: 0.5,
                        color: isDark ? Colors.white.withOpacity(0.08) : Colors.black.withOpacity(0.06),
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
                              Container(
                                width: 32, height: 32,
                                decoration: BoxDecoration(
                                  color: Color(folder.colorValue).withOpacity(0.15),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Icon(CupertinoIcons.folder_fill, color: Color(folder.colorValue), size: 16),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  folderDisplayName(folder, context),
                                  style: TextStyle(fontSize: 15, color: isDark ? Colors.white : Colors.black),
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

// 탭 버튼
class _TabButton extends StatelessWidget {
  final String label;
  final IconData iconData;
  final int count;
  final bool isSelected;
  final VoidCallback onTap;

  const _TabButton({
    required this.label,
    required this.iconData,
    required this.count,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(
          color: isSelected
              ? (isDark ? Colors.white : Colors.black)
              : (isDark ? const Color(0xFF1C1C1E) : Colors.white),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              iconData,
              color: isSelected
                  ? (isDark ? Colors.black : Colors.white)
                  : const Color(0xFF8E8E93),
              size: 20,
            ),
            const SizedBox(width: 8),
            Text(
              label,
              style: theme.textTheme.titleSmall?.copyWith(
                color: isSelected
                    ? (isDark ? Colors.black : Colors.white)
                    : (isDark ? Colors.white : Colors.black),
                fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
              ),
            ),
            const SizedBox(width: 6),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                color: isSelected
                    ? (isDark ? Colors.black.withOpacity(0.15) : Colors.white.withOpacity(0.2))
                    : (isDark ? const Color(0xFF3A3A3C) : const Color(0xFFE5E5EA)),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                '$count',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: isSelected
                      ? (isDark ? Colors.black : Colors.white)
                      : const Color(0xFF8E8E93),
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// 이미지 카드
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
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return GestureDetector(
      onTap: onTap,
      onLongPress: onLongPress,
      child: Container(
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          color: isDark ? const Color(0xFF1C1C1E) : Colors.white,
        ),
        child: Stack(
          fit: StackFit.expand,
          children: [
            // 썸네일 이미지
            _buildImageWidget(theme),
            // 그라데이션 오버레이
            Positioned(
              bottom: 0,
              left: 0,
              right: 0,
              child: Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.transparent,
                      Colors.black.withOpacity(0.7),
                    ],
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      link.title,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      link.domain ?? '',
                      style: TextStyle(
                        color: Colors.white.withOpacity(0.7),
                        fontSize: 10,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildImageWidget(ThemeData theme) {
    final imageUrl = link.thumbnailUrl ?? link.url;
    
    // 로컬 파일인 경우
    if (isLocalFilePath(imageUrl)) {
      try {
        final file = getFileFromPath(imageUrl);
        return Image.file(
          file,
          fit: BoxFit.cover,
          errorBuilder: (context, error, stackTrace) {
            return Center(
              child: Icon(
                Icons.image_not_supported_outlined,
                color: theme.colorScheme.onSurface.withOpacity(0.3),
                size: 40,
              ),
            );
          },
        );
      } catch (e) {
        return Center(
          child: Icon(
            Icons.image_not_supported_outlined,
            color: theme.colorScheme.onSurface.withOpacity(0.3),
            size: 40,
          ),
        );
      }
    }
    
    // 네트워크 이미지
    return Image.network(
      imageUrl,
      fit: BoxFit.cover,
      errorBuilder: (context, error, stackTrace) {
        return Center(
          child: Icon(
            Icons.image_not_supported_outlined,
            color: theme.colorScheme.onSurface.withOpacity(0.3),
            size: 40,
          ),
        );
      },
    );
  }
}

class _LinkSortButton extends StatelessWidget {
  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  const _LinkSortButton({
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
          _buildToggle(isOn: true),
          const SizedBox(height: 3),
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
