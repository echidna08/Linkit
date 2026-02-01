import 'package:hive/hive.dart';
import '../models/link_item.dart';
import '../../core/constants/app_constants.dart';

class LinkRepository {
  late Box<LinkItem> _linksBox;

  Future<void> init() async {
    _linksBox = await Hive.openBox<LinkItem>(AppConstants.linksBoxName);
  }

  Box<LinkItem> get box => _linksBox;

  // 모든 링크 가져오기 (최신순)
  List<LinkItem> getAllLinks() {
    final links = _linksBox.values.toList();
    links.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return links;
  }

  // 폴더별 링크 가져오기
  List<LinkItem> getLinksByFolder(String folderId) {
    final links = _linksBox.values
        .where((link) => link.folderId == folderId)
        .toList();
    links.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return links;
  }

  // 링크 추가
  Future<void> addLink(LinkItem link) async {
    await _linksBox.put(link.id, link);
  }

  // 링크 수정
  Future<void> updateLink(LinkItem link) async {
    await _linksBox.put(link.id, link);
  }

  // 링크 삭제
  Future<void> deleteLink(String id) async {
    await _linksBox.delete(id);
  }

  // 링크 ID로 가져오기
  LinkItem? getLinkById(String id) {
    return _linksBox.get(id);
  }

  // 폴더의 모든 링크 삭제
  Future<void> deleteLinksByFolder(String folderId) async {
    final linksToDelete = _linksBox.values
        .where((link) => link.folderId == folderId)
        .map((link) => link.id)
        .toList();
    
    for (final id in linksToDelete) {
      await _linksBox.delete(id);
    }
  }

  // 폴더의 링크 개수
  int getLinkCountByFolder(String folderId) {
    return _linksBox.values
        .where((link) => link.folderId == folderId)
        .length;
  }

  // 최근 링크 가져오기
  List<LinkItem> getRecentLinks({int limit = 10}) {
    final links = getAllLinks();
    return links.take(limit).toList();
  }

  // 검색
  List<LinkItem> searchLinks(String query) {
    final lowerQuery = query.toLowerCase();
    final links = _linksBox.values.where((link) {
      return link.title.toLowerCase().contains(lowerQuery) ||
          link.url.toLowerCase().contains(lowerQuery) ||
          (link.description?.toLowerCase().contains(lowerQuery) ?? false) ||
          (link.memo?.toLowerCase().contains(lowerQuery) ?? false);
    }).toList();
    links.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return links;
  }
}
