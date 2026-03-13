import 'package:hive/hive.dart';

part 'folder.g.dart';

@HiveType(typeId: 1)
class Folder extends HiveObject {
  @HiveField(0)
  final String id;

  @HiveField(1)
  String name;

  @HiveField(2)
  String? iconName;

  @HiveField(3)
  int colorValue;

  @HiveField(4)
  int order;

  @HiveField(5)
  final DateTime createdAt;

  @HiveField(6)
  int? secondColorValue;

  Folder({
    required this.id,
    required this.name,
    this.iconName,
    required this.colorValue,
    required this.order,
    required this.createdAt,
    this.secondColorValue,
  });

  Folder copyWith({
    String? id,
    String? name,
    String? iconName,
    int? colorValue,
    int? order,
    DateTime? createdAt,
    int? secondColorValue,
  }) {
    return Folder(
      id: id ?? this.id,
      name: name ?? this.name,
      iconName: iconName ?? this.iconName,
      colorValue: colorValue ?? this.colorValue,
      order: order ?? this.order,
      createdAt: createdAt ?? this.createdAt,
      secondColorValue: secondColorValue ?? this.secondColorValue,
    );
  }
}

// 기본 폴더 ID (미분류)
const String defaultFolderId = 'uncategorized';
