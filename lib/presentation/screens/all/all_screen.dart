import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../data/models/link_item.dart';
import '../../providers/link_provider.dart';
import '../../widgets/link_card.dart';
import '../../widgets/empty_state.dart';
import '../home/link_context_menu.dart';
import '../save_link/save_link_sheet.dart';
import '../settings/settings_screen.dart';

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
    final allLinks = ref.watch(linksProvider);
    final searchQuery = ref.watch(searchQueryProvider);
    final theme = Theme.of(context);

    // 검색 결과 또는 전체 링크
    List<LinkItem> displayLinks;
    if (_isSearching && searchQuery.isNotEmpty) {
      displayLinks = ref.watch(searchResultsProvider);
    } else {
      displayLinks = allLinks;
    }

    // 이미지가 있는 링크만 필터링 (이미지 탭용)
    final imageLinks = displayLinks.where((l) => 
      l.thumbnailUrl != null && l.thumbnailUrl!.isNotEmpty
    ).toList();

    return Scaffold(
      appBar: AppBar(
        title: _isSearching
            ? TextField(
                controller: _searchController,
                autofocus: true,
                decoration: InputDecoration(
                  hintText: '링크 검색...',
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
            : const Text('전체'),
        actions: [
          IconButton(
            icon: Icon(_isSearching ? Icons.close : Icons.search),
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
      body: Column(
        children: [
          // 탭 선택
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Expanded(
                  child: _TabButton(
                    label: '링크',
                    count: displayLinks.length,
                    isSelected: _currentTab == AllTabMode.links,
                    onTap: () => setState(() => _currentTab = AllTabMode.links),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _TabButton(
                    label: '이미지',
                    count: imageLinks.length,
                    isSelected: _currentTab == AllTabMode.images,
                    onTap: () => setState(() => _currentTab = AllTabMode.images),
                  ),
                ),
              ],
            ),
          ),
          // 컨텐츠
          Expanded(
            child: _currentTab == AllTabMode.links
                ? _buildLinksList(displayLinks)
                : _buildImagesGrid(imageLinks),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        heroTag: 'all_fab',
        onPressed: () => _showAddLinkSheet(context),
        child: const Icon(Icons.add),
      ),
    );
  }

  Widget _buildLinksList(List<LinkItem> links) {
    if (links.isEmpty) {
      return const EmptyState(
        icon: Icons.link_off,
        title: '저장된 링크가 없습니다',
        subtitle: '다른 앱에서 링크를 공유하거나\n버튼을 눌러 링크를 추가하세요',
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
          return LinkCard(
            link: link,
            onTap: () => _openLink(link),
            onLongPress: () => _showContextMenu(context, link),
          );
        },
      ),
    );
  }

  Widget _buildImagesGrid(List<LinkItem> links) {
    final theme = Theme.of(context);

    if (links.isEmpty) {
      return const EmptyState(
        icon: Icons.image_not_supported_outlined,
        title: '이미지가 있는 링크가 없습니다',
        subtitle: '썸네일이 있는 링크가 여기에 표시됩니다',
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
      builder: (context) => const SaveLinkSheet(),
    );
  }
}

// 탭 버튼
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
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(
          color: isSelected
              ? theme.colorScheme.primary.withOpacity(0.1)
              : isDark ? const Color(0xFF334155) : const Color(0xFFF1F5F9),
          borderRadius: BorderRadius.circular(12),
          border: isSelected
              ? Border.all(color: theme.colorScheme.primary, width: 2)
              : null,
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              label == '링크' ? Icons.link : Icons.image_outlined,
              color: isSelected
                  ? theme.colorScheme.primary
                  : theme.colorScheme.onSurface.withOpacity(0.6),
              size: 20,
            ),
            const SizedBox(width: 8),
            Text(
              label,
              style: theme.textTheme.titleSmall?.copyWith(
                color: isSelected
                    ? theme.colorScheme.primary
                    : theme.colorScheme.onSurface.withOpacity(0.8),
                fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
              ),
            ),
            const SizedBox(width: 6),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                color: isSelected
                    ? theme.colorScheme.primary.withOpacity(0.2)
                    : theme.colorScheme.onSurface.withOpacity(0.1),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                '$count',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: isSelected
                      ? theme.colorScheme.primary
                      : theme.colorScheme.onSurface.withOpacity(0.6),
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
          color: isDark ? const Color(0xFF334155) : const Color(0xFFF1F5F9),
        ),
        child: Stack(
          fit: StackFit.expand,
          children: [
            // 썸네일 이미지
            Image.network(
              link.thumbnailUrl!,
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
            ),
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
}
