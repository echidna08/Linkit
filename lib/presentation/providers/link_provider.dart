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

// 검색 쿼리 Provider
final searchQueryProvider = StateProvider<String>((ref) => '');

// 검색 결과 Provider
final searchResultsProvider = Provider<List<LinkItem>>((ref) {
  final query = ref.watch(searchQueryProvider);
  final links = ref.watch(linksProvider);
  
  if (query.isEmpty) return links;
  
  final lowerQuery = query.toLowerCase();
  return links.where((link) {
    return link.title.toLowerCase().contains(lowerQuery) ||
        link.url.toLowerCase().contains(lowerQuery) ||
        (link.description?.toLowerCase().contains(lowerQuery) ?? false) ||
        (link.memo?.toLowerCase().contains(lowerQuery) ?? false);
  }).toList();
});

class LinksNotifier extends StateNotifier<List<LinkItem>> {
  final LinkRepository _repository;
  final MetadataService _metadataService;
  final _uuid = const Uuid();

  LinksNotifier(this._repository, this._metadataService) : super([]);

  Future<void> loadLinks() async {
    await _repository.init();
    state = _repository.getAllLinks();
  }

  Future<LinkItem> addLink({
    required String url,
    String? folderId,
    String? memo,
  }) async {
    final normalizedUrl = _metadataService.normalizeUrl(url);
    final domain = _metadataService.extractDomain(normalizedUrl);
    
    // 기본 링크 생성 (메타데이터는 나중에 업데이트)
    final link = LinkItem(
      id: _uuid.v4(),
      url: normalizedUrl,
      title: domain,
      folderId: folderId ?? AppConstants.defaultFolderId,
      createdAt: DateTime.now(),
      memo: memo,
      domain: domain,
    );
    
    await _repository.addLink(link);
    state = _repository.getAllLinks();
    
    // 백그라운드에서 메타데이터 가져오기
    _fetchAndUpdateMetadata(link);
    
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

  Future<void> updateLink(LinkItem link) async {
    await _repository.updateLink(link);
    state = _repository.getAllLinks();
  }

  Future<void> deleteLink(String id) async {
    await _repository.deleteLink(id);
    state = _repository.getAllLinks();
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

  int getLinkCountByFolder(String folderId) {
    return state.where((link) => link.folderId == folderId).length;
  }

  List<LinkItem> getRecentLinks({int limit = 5}) {
    return state.take(limit).toList();
  }
}
