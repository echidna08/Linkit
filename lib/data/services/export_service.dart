import 'dart:convert';
import 'dart:io';
import 'dart:ui';

import 'package:file_picker/file_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../models/link_item.dart';
import '../models/folder.dart';
import '../models/tag.dart';

class ImportResult {
  final int folders;
  final int links;
  final int tags;

  const ImportResult({
    required this.folders,
    required this.links,
    required this.tags,
  });
}

class ExportService {
  /// 백업 JSON 문자열 생성 — 파일 내보내기와 iCloud 백업이 공유한다.
  String buildBackupJson({
    required List<LinkItem> links,
    required List<Folder> folders,
    List<Tag> tags = const [],
  }) {
    final data = {
      'exportedAt': DateTime.now().toIso8601String(),
      'version': '1.0.0',
      'folders': folders.map((f) => {
        'id': f.id,
        'name': f.name,
        'iconName': f.iconName,
        'colorValue': f.colorValue,
        'secondColorValue': f.secondColorValue,
        'order': f.order,
        'createdAt': f.createdAt.toIso8601String(),
      }).toList(),
      'links': links.map((l) => {
        'id': l.id,
        'url': l.url,
        'title': l.title,
        'description': l.description,
        'thumbnailUrl': l.thumbnailUrl,
        'folderId': l.folderId,
        'createdAt': l.createdAt.toIso8601String(),
        'reminderAt': l.reminderAt?.toIso8601String(),
        'memo': l.memo,
        'domain': l.domain,
        'isImage': l.isImage,
        'isFavorite': l.isFavorite,
        'tagIds': l.tagIds,
      }).toList(),
      'tags': tags.map((t) => {
        'id': t.id,
        'name': t.name,
        'colorValue': t.colorValue,
      }).toList(),
    };
    return const JsonEncoder.withIndent('  ').convert(data);
  }

  /// Returns true if the user actually shared the file.
  Future<bool> exportData({
    required List<LinkItem> links,
    required List<Folder> folders,
    List<Tag> tags = const [],
    String subject = 'Linkdrop Data Export',
    Rect? sharePositionOrigin,
  }) async {
    final jsonString =
        buildBackupJson(links: links, folders: folders, tags: tags);
    final dir = await getTemporaryDirectory();
    final timestamp = DateTime.now().millisecondsSinceEpoch;
    final file = File('${dir.path}/linkdrop_backup_$timestamp.json');
    await file.writeAsString(jsonString);

    final result = await Share.shareXFiles(
      [XFile(file.path)],
      subject: subject,
      sharePositionOrigin: sharePositionOrigin,
    );

    return result.status == ShareResultStatus.success;
  }

  Future<String?> pickJsonFile() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['json'],
    );

    if (result == null || result.files.isEmpty) return null;

    final filePath = result.files.single.path;
    if (filePath == null) return null;

    return File(filePath).readAsString();
  }

  ImportResult parseAndValidate(String jsonString) {
    final data = jsonDecode(jsonString) as Map<String, dynamic>;

    if (!data.containsKey('version') || !data.containsKey('links')) {
      throw const FormatException('Invalid Linkdrop backup file');
    }

    final foldersList = data['folders'] as List? ?? [];
    final linksList = data['links'] as List? ?? [];
    final tagsList = data['tags'] as List? ?? [];

    return ImportResult(
      folders: foldersList.length,
      links: linksList.length,
      tags: tagsList.length,
    );
  }

  /// Returns parsed data objects ready for insertion.
  /// Caller is responsible for storing them via repositories.
  ({List<Folder> folders, List<LinkItem> links, List<Tag> tags}) parseData(
      String jsonString) {
    final data = jsonDecode(jsonString) as Map<String, dynamic>;

    final foldersList = (data['folders'] as List? ?? []).map((f) {
      final map = f as Map<String, dynamic>;
      return Folder(
        id: map['id'] as String,
        name: map['name'] as String,
        iconName: map['iconName'] as String?,
        colorValue: map['colorValue'] as int,
        secondColorValue: map['secondColorValue'] as int?,
        order: map['order'] as int,
        createdAt: DateTime.parse(map['createdAt'] as String),
      );
    }).toList();

    final linksList = (data['links'] as List? ?? []).map((l) {
      final map = l as Map<String, dynamic>;
      return LinkItem(
        id: map['id'] as String,
        url: map['url'] as String,
        title: map['title'] as String,
        description: map['description'] as String?,
        thumbnailUrl: map['thumbnailUrl'] as String?,
        folderId: map['folderId'] as String,
        createdAt: DateTime.parse(map['createdAt'] as String),
        reminderAt: map['reminderAt'] != null
            ? DateTime.parse(map['reminderAt'] as String)
            : null,
        memo: map['memo'] as String?,
        domain: map['domain'] as String?,
        isImage: map['isImage'] as bool? ?? false,
        isFavorite: map['isFavorite'] as bool? ?? false,
        tagIds: (map['tagIds'] as List?)?.cast<String>(),
      );
    }).toList();

    final tagsList = (data['tags'] as List? ?? []).map((t) {
      final map = t as Map<String, dynamic>;
      return Tag(
        id: map['id'] as String,
        name: map['name'] as String,
        colorValue: map['colorValue'] as int? ?? 0xFF8E8E93,
      );
    }).toList();

    return (folders: foldersList, links: linksList, tags: tagsList);
  }
}
