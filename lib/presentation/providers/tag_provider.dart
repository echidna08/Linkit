import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';
import '../../data/models/tag.dart';
import '../../data/repositories/tag_repository.dart';

final tagRepositoryProvider = Provider<TagRepository>((ref) {
  return TagRepository();
});

final tagsProvider = StateNotifierProvider<TagsNotifier, List<Tag>>((ref) {
  return TagsNotifier(ref.watch(tagRepositoryProvider));
});

class TagsNotifier extends StateNotifier<List<Tag>> {
  final TagRepository _repository;
  final _uuid = const Uuid();

  TagsNotifier(this._repository) : super([]);

  Future<void> loadTags() async {
    await _repository.init();
    state = _repository.getAllTags();
  }

  Future<Tag> addTag({required String name, int? colorValue}) async {
    final tag = Tag(
      id: _uuid.v4(),
      name: name,
      colorValue: colorValue ?? 0xFF8E8E93,
    );
    await _repository.addTag(tag);
    state = _repository.getAllTags();
    return tag;
  }

  Future<void> importTags(List<Tag> tags) async {
    for (final tag in tags) {
      await _repository.addTag(tag);
    }
    state = _repository.getAllTags();
  }

  Future<void> updateTag(Tag tag) async {
    await _repository.updateTag(tag);
    state = _repository.getAllTags();
  }

  Future<void> deleteTag(String id) async {
    await _repository.deleteTag(id);
    state = _repository.getAllTags();
  }

  Tag? getTagById(String id) {
    try {
      return state.firstWhere((t) => t.id == id);
    } catch (_) {
      return null;
    }
  }
}
