import 'package:hive/hive.dart';

part 'link_item.g.dart';

@HiveType(typeId: 0)
class LinkItem extends HiveObject {
  @HiveField(0)
  final String id;

  @HiveField(1)
  final String url;

  @HiveField(2)
  String title;

  @HiveField(3)
  String? description;

  @HiveField(4)
  String? thumbnailUrl;

  @HiveField(5)
  String folderId;

  @HiveField(6)
  final DateTime createdAt;

  @HiveField(7)
  DateTime? reminderAt;

  @HiveField(8)
  String? memo;

  @HiveField(9)
  String? domain;

  LinkItem({
    required this.id,
    required this.url,
    required this.title,
    this.description,
    this.thumbnailUrl,
    required this.folderId,
    required this.createdAt,
    this.reminderAt,
    this.memo,
    this.domain,
  });

  LinkItem copyWith({
    String? id,
    String? url,
    String? title,
    String? description,
    String? thumbnailUrl,
    String? folderId,
    DateTime? createdAt,
    DateTime? reminderAt,
    String? memo,
    String? domain,
  }) {
    return LinkItem(
      id: id ?? this.id,
      url: url ?? this.url,
      title: title ?? this.title,
      description: description ?? this.description,
      thumbnailUrl: thumbnailUrl ?? this.thumbnailUrl,
      folderId: folderId ?? this.folderId,
      createdAt: createdAt ?? this.createdAt,
      reminderAt: reminderAt ?? this.reminderAt,
      memo: memo ?? this.memo,
      domain: domain ?? this.domain,
    );
  }
}
