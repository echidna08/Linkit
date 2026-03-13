import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/models/link_item.dart';
import '../../core/utils/path_utils.dart';
import '../../l10n/app_localizations.dart';
import '../../presentation/providers/tag_provider.dart';

class LinkCard extends ConsumerWidget {
  final LinkItem link;
  final VoidCallback onTap;
  final VoidCallback onLongPress;

  const LinkCard({
    super.key,
    required this.link,
    required this.onTap,
    required this.onLongPress,
  });

  bool get _hasReminder =>
      link.reminderAt != null && link.reminderAt!.isAfter(DateTime.now());

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final allTags = ref.watch(tagsProvider);
    final linkTags = link.tagIds
        .map((id) {
          try {
            return allTags.firstWhere((t) => t.id == id);
          } catch (_) {
            return null;
          }
        })
        .whereType<dynamic>()
        .toList();

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        onLongPress: onLongPress,
        child: Padding(
          padding: const EdgeInsets.all(16), // 충분한 터치 영역 확보
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 썸네일
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: SizedBox(
                  width: 72,
                  height: 72,
                  child: _buildThumbnail(isDark),
                ),
              ),
              const SizedBox(width: 12),
              // 텍스트 정보
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Text(
                            link.title,
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: 4),
                        GestureDetector(
                          onTap: onLongPress,
                          behavior: HitTestBehavior.opaque,
                          child: Padding(
                            padding: const EdgeInsets.only(left: 4, bottom: 8),
                            child: Icon(
                              CupertinoIcons.ellipsis,
                              size: 18,
                              color: theme.colorScheme.onSurface.withOpacity(0.4),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    if (link.description != null && link.description!.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 4),
                        child: Text(
                          link.description!,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurface.withOpacity(0.6),
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    Row(
                      children: [
                        Icon(
                          Icons.link,
                          size: 14,
                          color: theme.colorScheme.primary.withOpacity(0.7),
                        ),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            link.domain ?? link.url,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.primary.withOpacity(0.8),
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        if (link.isFavorite)
                          Padding(
                            padding: const EdgeInsets.only(right: 6),
                            child: Icon(
                              CupertinoIcons.star_fill,
                              size: 12,
                              color: const Color(0xFFFFCC00),
                            ),
                          ),
                        if (_hasReminder)
                          Padding(
                            padding: const EdgeInsets.only(right: 6),
                            child: Icon(
                              CupertinoIcons.bell_fill,
                              size: 12,
                              color: theme.colorScheme.primary.withOpacity(0.7),
                            ),
                          ),
                        Text(
                          _formatDate(context, link.createdAt),
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurface.withOpacity(0.4),
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                    if (linkTags.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 6),
                        child: Wrap(
                          spacing: 4,
                          runSpacing: 4,
                          children: linkTags.map((tag) => Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                            decoration: BoxDecoration(
                              color: Color(tag.colorValue).withOpacity(0.15),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              tag.name,
                              style: TextStyle(
                                fontSize: 11,
                                color: Color(tag.colorValue),
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          )).toList(),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// 실제 이미지를 반환할 가능성이 높은 URL인지 확인
  bool _looksLikeImageUrl(String url) {
    final lower = url.toLowerCase();
    
    // 이미지가 아닌 것으로 알려진 도메인 차단
    const blockedDomains = ['share.google', 'bit.ly', 't.co', 'youtu.be'];
    if (blockedDomains.any((d) => lower.contains(d))) return false;
    
    // 이미지 확장자가 있으면 OK
    const exts = ['.jpg', '.jpeg', '.png', '.gif', '.webp', '.heic', '.heif', '.bmp', '.svg'];
    if (exts.any((ext) => lower.contains(ext))) return true;
    
    // 이미지 관련 키워드가 경로에 있으면 OK
    const keywords = ['image', 'img', 'thumb', 'photo', 'picture', 'media', 'cdn', 'static', 'upload', 'avatar', 'icon'];
    if (keywords.any((k) => lower.contains(k))) return true;
    
    // 그 외는 이미지가 아닐 가능성이 높으므로 차단
    return false;
  }

  Widget _buildThumbnail(bool isDark) {
    // 이미지인 경우: thumbnailUrl 또는 url 사용
    // 일반 링크인 경우: thumbnailUrl만 사용 (url은 웹페이지이므로 이미지가 아님)
    final thumbnailUrl = link.isImage 
        ? (link.thumbnailUrl ?? link.url) 
        : link.thumbnailUrl;
    
    if (thumbnailUrl == null || thumbnailUrl.isEmpty) {
      return _buildPlaceholder(isDark);
    }
    
    // 로컬 파일인 경우
    if (isLocalFilePath(thumbnailUrl)) {
      try {
        final file = getFileFromPath(thumbnailUrl);
        if (!file.existsSync()) return _buildPlaceholder(isDark);
        return Image.file(
          file,
          fit: BoxFit.cover,
          errorBuilder: (context, error, stackTrace) => _buildPlaceholder(isDark),
        );
      } catch (e) {
        return _buildPlaceholder(isDark);
      }
    }
    
    // 이미지가 아닌 URL은 플레이스홀더 표시
    // (share.google 등 HTML을 반환하는 URL 방지)
    if (!_looksLikeImageUrl(thumbnailUrl)) {
      return _buildPlaceholder(isDark);
    }
    
    // 네트워크 이미지
    return CachedNetworkImage(
      imageUrl: thumbnailUrl,
      fit: BoxFit.cover,
      placeholder: (context, url) => _buildPlaceholder(isDark),
      errorWidget: (context, url, error) => _buildPlaceholder(isDark),
    );
  }

  Widget _buildPlaceholder(bool isDark) {
    // iOS 시스템 회색 사용
    return Container(
      color: isDark 
        ? const Color(0xFF2C2C2E)  // systemGray5Dark
        : const Color(0xFFE5E5EA),  // systemGray5Light
      child: Center(
        child: Icon(
          link.isImage ? Icons.image : Icons.link,
          color: const Color(0xFF8E8E93), // systemGray
          size: 28,
        ),
      ),
    );
  }

  String _formatDate(BuildContext context, DateTime date) {
    final s = S.of(context);
    final now = DateTime.now();
    final diff = now.difference(date);

    if (diff.inDays == 0) {
      if (diff.inHours == 0) {
        return s.minutesAgo(diff.inMinutes);
      }
      return s.hoursAgo(diff.inHours);
    } else if (diff.inDays == 1) {
      return s.yesterday;
    } else if (diff.inDays < 7) {
      return s.daysAgo(diff.inDays);
    } else {
      return '${date.month}/${date.day}';
    }
  }
}
