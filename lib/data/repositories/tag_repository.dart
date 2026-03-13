import 'package:hive/hive.dart';
import '../models/tag.dart';

class TagRepository {
  late Box<Tag> _tagsBox;

  Future<void> init() async {
    _tagsBox = await Hive.openBox<Tag>('tags');
  }

  List<Tag> getAllTags() {
    return _tagsBox.values.toList()
      ..sort((a, b) => a.name.compareTo(b.name));
  }

  Tag? getTagById(String id) {
    return _tagsBox.get(id);
  }

  Future<void> addTag(Tag tag) async {
    await _tagsBox.put(tag.id, tag);
  }

  Future<void> updateTag(Tag tag) async {
    await _tagsBox.put(tag.id, tag);
  }

  Future<void> deleteTag(String id) async {
    await _tagsBox.delete(id);
  }
}
