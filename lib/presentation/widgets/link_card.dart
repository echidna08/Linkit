import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/models/link_item.dart';
import '../../core/theme/app_colors.dart';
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
    final isDark = Theme.of(context).brightness == Brightness.dark;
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

    final c = AppInk.of(context);
    final hasDescription =
        link.description != null && link.description!.isNotEmpty;

    return InkWell(
      onTap: onTap,
      onLongPress: onLongPress,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: kGutter),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 16),
          decoration: BoxDecoration(
            border: Border(bottom: BorderSide(color: c.line)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 윗줄: 제목·설명과 썸네일
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          link.title,
                          style: InkType.title(c.ink),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        if (hasDescription) ...[
                          const SizedBox(height: 4),
                          Text(
                            link.description!,
                            style: InkType.meta(c.ink2).copyWith(fontSize: 14),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(width: 16),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: SizedBox(
                      width: 64,
                      height: 64,
                      child: _buildThumbnail(isDark),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              // 아랫줄: 주소·날짜, 오른쪽 끝에 더 보기
              Row(
                children: [
                  Expanded(
                    child: Row(
                      children: [
                      if (link.isFavorite)
                        Padding(
                          padding: const EdgeInsets.only(right: 6),
                          child: Icon(
                            CupertinoIcons.star_fill,
                            size: 11,
                            color: c.accent,
                          ),
                        ),
                      Flexible(
                        child: Text(
                          link.domain ?? link.url,
                          style: InkType.meta(c.accent).copyWith(
                            decoration: TextDecoration.underline,
                            decorationColor: c.accent.withOpacity(0.45),
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      Text(
                        '  ·  ${_formatDate(context, link.createdAt)}',
                        style: InkType.meta(c.ink3),
                      ),
                      if (_hasReminder)
                        Padding(
                          padding: const EdgeInsets.only(left: 8),
                          child: Icon(CupertinoIcons.bell, size: 12, color: c.ink2),
                        ),
                      ],
                    ),
                  ),
                  GestureDetector(
                    onTap: onLongPress,
                    behavior: HitTestBehavior.opaque,
                    child: Padding(
                      padding: const EdgeInsets.only(left: 24, top: 4, bottom: 4),
                      child: Icon(
                        CupertinoIcons.ellipsis,
                        size: 18,
                        color: c.ink3,
                      ),
                    ),
                  ),
                ],
              ),
              if (linkTags.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Wrap(
                    spacing: 10,
                    runSpacing: 4,
                    children: linkTags
                        .map((tag) => Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Container(
                                  width: 6,
                                  height: 6,
                                  decoration: BoxDecoration(
                                    color: Color(tag.colorValue),
                                    shape: BoxShape.circle,
                                  ),
                                ),
                                const SizedBox(width: 5),
                                Text(
                                  tag.name,
                                  style: InkType.meta(c.ink2)
                                      .copyWith(fontSize: 12),
                                ),
                              ],
                            ))
                        .toList(),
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
    final c = isDark ? AppInk.dark : AppInk.light;
    final host = link.domain ?? '';
    final initial = host.isNotEmpty
        ? host.replaceFirst('www.', '').characters.first.toUpperCase()
        : '';
    return Container(
      color: c.fill,
      alignment: Alignment.center,
      child: initial.isEmpty || link.isImage
          ? Icon(
              link.isImage ? CupertinoIcons.photo : CupertinoIcons.link,
              color: c.ink3,
              size: 22,
            )
          : Text(
              initial,
              style: TextStyle(
                fontFamily: 'Pretendard',
                fontSize: 24,
                fontWeight: FontWeight.w600,
                color: c.ink3,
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
