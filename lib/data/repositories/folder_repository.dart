import 'package:hive/hive.dart';
import '../models/folder.dart';
import '../../core/constants/app_constants.dart';

class FolderRepository {
  late Box<Folder> _foldersBox;

  Future<void> init() async {
    _foldersBox = await Hive.openBox<Folder>(AppConstants.foldersBoxName);
    
    // 기본 폴더가 없으면 생성
    if (_foldersBox.isEmpty) {
      await _createDefaultFolder();
    }
  }

  Box<Folder> get box => _foldersBox;

  Future<void> _createDefaultFolder() async {
    final defaultFolder = Folder(
      id: AppConstants.defaultFolderId,
      name: AppConstants.defaultFolderName,
      iconName: 'folder',
      colorValue: 0xFF64748B,
      order: 0,
      createdAt: DateTime.now(),
    );
    await _foldersBox.put(defaultFolder.id, defaultFolder);
  }

  // 모든 폴더 가져오기 (순서대로)
  List<Folder> getAllFolders() {
    final folders = _foldersBox.values.toList();
    folders.sort((a, b) => a.order.compareTo(b.order));
    return folders;
  }

  // 폴더 추가
  Future<void> addFolder(Folder folder) async {
    await _foldersBox.put(folder.id, folder);
  }

  // 폴더 수정
  Future<void> updateFolder(Folder folder) async {
    await _foldersBox.put(folder.id, folder);
  }

  // 폴더 삭제
  Future<void> deleteFolder(String id) async {
    // 기본 폴더는 삭제 불가
    if (id == AppConstants.defaultFolderId) return;
    await _foldersBox.delete(id);
  }

  // 폴더 ID로 가져오기
  Folder? getFolderById(String id) {
    return _foldersBox.get(id);
  }

  // 폴더 순서 업데이트
  Future<void> updateFolderOrders(List<Folder> folders) async {
    for (int i = 0; i < folders.length; i++) {
      final folder = folders[i];
      folder.order = i;
      await _foldersBox.put(folder.id, folder);
    }
  }

  // 다음 순서 번호 가져오기
  int getNextOrder() {
    if (_foldersBox.isEmpty) return 0;
    final maxOrder = _foldersBox.values
        .map((f) => f.order)
        .reduce((a, b) => a > b ? a : b);
    return maxOrder + 1;
  }
}
