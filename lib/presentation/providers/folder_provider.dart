import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';
import '../../data/models/folder.dart';
import '../../data/repositories/folder_repository.dart';
import '../../core/constants/app_constants.dart';

// Repository Provider
final folderRepositoryProvider = Provider<FolderRepository>((ref) {
  return FolderRepository();
});

// 폴더 목록 Provider
final foldersProvider = StateNotifierProvider<FoldersNotifier, List<Folder>>((ref) {
  return FoldersNotifier(ref.watch(folderRepositoryProvider));
});

// 선택된 폴더 Provider
final selectedFolderProvider = StateProvider<Folder?>((ref) => null);

class FoldersNotifier extends StateNotifier<List<Folder>> {
  final FolderRepository _repository;
  final _uuid = const Uuid();

  FoldersNotifier(this._repository) : super([]);

  Future<void> loadFolders() async {
    await _repository.init();
    state = _repository.getAllFolders();
  }

  Future<void> addFolder({
    required String name,
    String? iconName,
    required int colorValue,
  }) async {
    final folder = Folder(
      id: _uuid.v4(),
      name: name,
      iconName: iconName ?? 'folder',
      colorValue: colorValue,
      order: _repository.getNextOrder(),
      createdAt: DateTime.now(),
    );
    
    await _repository.addFolder(folder);
    state = _repository.getAllFolders();
  }

  Future<void> addFolderWithId({
    required String id,
    required String name,
    String? iconName,
    int? colorValue,
  }) async {
    if (_repository.getFolderById(id) != null) return;
    
    final folder = Folder(
      id: id,
      name: name,
      iconName: iconName ?? 'folder',
      colorValue: colorValue ?? 0xFF8E8E93,
      order: _repository.getNextOrder(),
      createdAt: DateTime.now(),
    );
    
    await _repository.addFolder(folder);
    state = _repository.getAllFolders();
  }

  Future<void> importFolders(List<Folder> folders) async {
    for (final folder in folders) {
      await _repository.addFolder(folder);
    }
    state = _repository.getAllFolders();
  }

  Future<void> updateFolder(Folder folder) async {
    await _repository.updateFolder(folder);
    state = _repository.getAllFolders();
  }

  Future<void> deleteFolder(String id) async {
    if (id == AppConstants.defaultFolderId) return;
    await _repository.deleteFolder(id);
    state = _repository.getAllFolders();
  }

  Future<void> reorderFolders(List<Folder> folders) async {
    await _repository.updateFolderOrders(folders);
    state = _repository.getAllFolders();
  }

  Folder? getFolderById(String id) {
    return _repository.getFolderById(id);
  }
}
