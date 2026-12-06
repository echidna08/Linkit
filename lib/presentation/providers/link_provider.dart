import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';
import '../../data/models/link_item.dart';
import '../../data/repositories/link_repository.dart';
import '../../data/services/metadata_service.dart';
import '../../core/constants/app_constants.dart';

// Repository Provider
final linkRepositoryProvider = Provider<LinkRepository>((ref) {
  return LinkRepository();
});

// MetadataService Provider
final metadataServiceProvider = Provider<MetadataService>((ref) {
  return MetadataService();
});

// 링크 목록 Provider
final linksProvider = StateNotifierProvider<LinksNotifier, List<LinkItem>>((ref) {
  return LinksNotifier(
    ref.watch(linkRepositoryProvider),
    ref.watch(metadataServiceProvider),
  );
});

// 폴더별 링크 Provider
final linksByFolderProvider = Provider.family<List<LinkItem>, String>((ref, folderId) {
  final links = ref.watch(linksProvider);
  return links.where((link) => link.folderId == folderId).toList();
});

// 링크 정렬 모드
enum LinkSortMode { newest, oldest, byName }

// 링크 정렬 모드 Provider
final linkSortModeProvider = StateProvider<LinkSortMode>((ref) => LinkSortMode.newest);

// 검색 쿼리 Provider
final searchQueryProvider = StateProvider<String>((ref) => '');

// 정렬된 링크 Provider
final sortedLinksProvider = Provider<List<LinkItem>>((ref) {
  final links = List<LinkItem>.from(ref.watch(linksProvider));
  final sortMode = ref.watch(linkSortModeProvider);
  
  switch (sortMode) {
    case LinkSortMode.newest:
      links.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    case LinkSortMode.oldest:
      links.sort((a, b) => a.createdAt.compareTo(b.createdAt));
    case LinkSortMode.byName:
      links.sort((a, b) => a.title.toLowerCase().compareTo(b.title.toLowerCase()));
  }
  
  // 즐겨찾기 상단 고정
  links.sort((a, b) {
    if (a.isFavorite != b.isFavorite) return a.isFavorite ? -1 : 1;
    return 0;
  });
  
  return links;
});

// 검색 결과 Provider
final searchResultsProvider = Provider<List<LinkItem>>((ref) {
  final query = ref.watch(searchQueryProvider);
  final links = ref.watch(sortedLinksProvider);
  
  if (query.isEmpty) return links;
  
  final lowerQuery = query.toLowerCase();
  return links.where((link) {
    return link.title.toLowerCase().contains(lowerQuery) ||
        link.url.toLowerCase().contains(lowerQuery) ||
        (link.description?.toLowerCase().contains(lowerQuery) ?? false) ||
        (link.memo?.toLowerCase().contains(lowerQuery) ?? false);
  }).toList();
});

// 다중 선택 모드
final multiSelectModeProvider = StateProvider<bool>((ref) => false);
final selectedLinkIdsProvider = StateProvider<Set<String>>((ref) => {});

class LinksNotifier extends StateNotifier<List<LinkItem>> {
  final LinkRepository _repository;
  final MetadataService _metadataService;
  final _uuid = const Uuid();

  LinkItem? _lastDeleted;

  LinksNotifier(this._repository, this._metadataService) : super([]);

  Future<void> loadLinks() async {
    await _repository.init();
    
    // 기존 링크의 isImage 필드 마이그레이션
    final links = _repository.getAllLinks();
    for (final link in links) {
      if (!link.isImage && _metadataService.isImageUrl(link.url)) {
        final updated = link.copyWith(isImage: true);
        await _repository.updateLink(updated);
      }
    }
    
    state = _repository.getAllLinks();
  }

  /// 이미 저장된 URL이면 해당 링크 반환 (정규화 후 비교)
  LinkItem? findByUrl(String url) {
    final normalized = _metadataService.normalizeUrl(url);
    for (final link in state) {
      if (link.url == normalized) return link;
    }
    return null;
  }

  Future<LinkItem> addLink({
    required String url,
    String? folderId,
    String? memo,
    bool? isImage,
  }) async {
    final normalizedUrl = _metadataService.normalizeUrl(url);
    final domain = _metadataService.extractDomain(normalizedUrl);
    
    // 이미지 URL인지 확인
    final isImageLink = isImage ?? _metadataService.isImageUrl(normalizedUrl);
    
    // 이미지인 경우 thumbnailUrl을 url로 설정
    final thumbnailUrl = isImageLink ? normalizedUrl : null;
    
    // 기본 링크 생성 (메타데이터는 나중에 업데이트)
    final link = LinkItem(
      id: _uuid.v4(),
      url: normalizedUrl,
      title: domain,
      folderId: folderId ?? AppConstants.defaultFolderId,
      createdAt: DateTime.now(),
      memo: memo,
      domain: domain,
      thumbnailUrl: thumbnailUrl,
      isImage: isImageLink,
    );
    
    await _repository.addLink(link);
    state = _repository.getAllLinks();
    
    // 백그라운드에서 메타데이터 가져오기 (이미지가 아닌 경우만)
    if (!isImageLink) {
      _fetchAndUpdateMetadata(link);
    }
    
    return link;
  }

  Future<void> _fetchAndUpdateMetadata(LinkItem link) async {
    try {
      final metadata = await _metadataService.fetchMetadata(link.url);
      
      final updatedLink = link.copyWith(
        title: metadata.title ?? link.domain ?? link.url,
        description: metadata.description,
        thumbnailUrl: metadata.thumbnailUrl,
        domain: metadata.domain,
      );
      
      await _repository.updateLink(updatedLink);
      state = _repository.getAllLinks();
    } catch (_) {
      // 메타데이터 가져오기 실패 시 무시
    }
  }

  Future<void> importLinks(List<LinkItem> links) async {
    for (final link in links) {
      await _repository.addLink(link);
    }
    state = _repository.getAllLinks();
  }

  Future<void> updateLink(LinkItem link) async {
    await _repository.updateLink(link);
    state = _repository.getAllLinks();
  }

  Future<void> deleteLink(String id) async {
    _lastDeleted = _repository.getLinkById(id);
    await _repository.deleteLink(id);
    state = _repository.getAllLinks();
  }

  Future<bool> undoDelete() async {
    if (_lastDeleted == null) return false;
    await _repository.addLink(_lastDeleted!);
    _lastDeleted = null;
    state = _repository.getAllLinks();
    return true;
  }

  Future<void> moveToFolder(String linkId, String folderId) async {
    final link = _repository.getLinkById(linkId);
    if (link != null) {
      final updatedLink = link.copyWith(folderId: folderId);
      await _repository.updateLink(updatedLink);
      state = _repository.getAllLinks();
    }
  }

  Future<void> deleteLinksByFolder(String folderId) async {
    await _repository.deleteLinksByFolder(folderId);
    state = _repository.getAllLinks();
  }

  Future<void> toggleFavorite(String id) async {
    final link = _repository.getLinkById(id);
    if (link != null) {
      final updated = link.copyWith(isFavorite: !link.isFavorite);
      await _repository.updateLink(updated);
      state = _repository.getAllLinks();
    }
  }

  int getLinkCountByFolder(String folderId) {
    return state.where((link) => link.folderId == folderId).length;
  }

  Future<void> deleteLinks(Set<String> ids) async {
    for (final id in ids) {
      await _repository.deleteLink(id);
    }
    state = _repository.getAllLinks();
  }

  Future<void> moveLinksToFolder(Set<String> ids, String folderId) async {
    for (final id in ids) {
      final link = _repository.getLinkById(id);
      if (link != null) {
        await _repository.updateLink(link.copyWith(folderId: folderId));
      }
    }
    state = _repository.getAllLinks();
  }

  List<LinkItem> getRecentLinks({int limit = 5}) {
    return state.take(limit).toList();
  }
}
