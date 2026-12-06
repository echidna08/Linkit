import 'dart:convert';
import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:html/parser.dart' as html_parser;
import 'package:html/dom.dart' as dom;

/// 파싱된 북마크 한 건 — folder는 원본 파일의 폴더명(없으면 null → 미분류)
class ImportedBookmark {
  final String url;
  final String title;
  final String? folder;

  const ImportedBookmark({
    required this.url,
    required this.title,
    this.folder,
  });
}

/// 브라우저 북마크(Netscape HTML) / Pocket CSV 가져오기.
/// JSON 백업 가져오기는 ExportService가 담당한다.
class BookmarkImportService {
  /// html/csv 파일 선택. 취소 시 null.
  Future<File?> pickBookmarkFile() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['html', 'htm', 'csv'],
    );
    final path = result?.files.single.path;
    if (path == null) return null;
    return File(path);
  }

  /// 확장자에 따라 파싱 분기
  Future<List<ImportedBookmark>> parseFile(File file) async {
    final content = await file.readAsString(encoding: utf8);
    final lower = file.path.toLowerCase();
    if (lower.endsWith('.csv')) {
      return parsePocketCsv(content);
    }
    return parseNetscapeHtml(content);
  }

  /// Safari/Chrome/Firefox 공통 Netscape Bookmark 포맷.
  /// <DT><H3>폴더</H3><DL>...<DT><A HREF="...">제목</A>...</DL> 구조를
  /// 재귀로 걸으며 가장 가까운 폴더명을 붙인다. (중첩 폴더는 최하위 이름 사용)
  List<ImportedBookmark> parseNetscapeHtml(String content) {
    final document = html_parser.parse(content);
    final results = <ImportedBookmark>[];

    void walk(dom.Element element, String? folder) {
      String? currentFolder = folder;
      for (final child in element.children) {
        final tag = child.localName;
        if (tag == 'h3') {
          currentFolder = child.text.trim();
        } else if (tag == 'a') {
          final href = child.attributes['href'] ?? '';
          if (href.startsWith('http')) {
            final title = child.text.trim();
            results.add(ImportedBookmark(
              url: href,
              title: title.isEmpty ? href : title,
              folder: currentFolder,
            ));
          }
        } else {
          // dl/dt/p 등 컨테이너는 현재 폴더 맥락을 유지한 채 내려간다
          walk(child, currentFolder);
        }
      }
    }

    walk(document.body ?? document.documentElement!, null);
    return results;
  }

  /// Pocket 내보내기 CSV: title,url,time_added,tags,status
  List<ImportedBookmark> parsePocketCsv(String content) {
    final rows = _parseCsv(content);
    if (rows.isEmpty) return [];

    // 헤더에서 컬럼 위치 찾기 (없으면 0=title, 1=url 가정)
    final header = rows.first.map((c) => c.toLowerCase().trim()).toList();
    var titleIdx = header.indexOf('title');
    var urlIdx = header.indexOf('url');
    final hasHeader = urlIdx != -1;
    if (!hasHeader) {
      titleIdx = 0;
      urlIdx = 1;
    }

    final results = <ImportedBookmark>[];
    for (final row in rows.skip(hasHeader ? 1 : 0)) {
      if (row.length <= urlIdx) continue;
      final url = row[urlIdx].trim();
      if (!url.startsWith('http')) continue;
      final title =
          (titleIdx >= 0 && titleIdx < row.length) ? row[titleIdx].trim() : '';
      results.add(ImportedBookmark(
        url: url,
        title: title.isEmpty ? url : title,
      ));
    }
    return results;
  }

  /// 따옴표 필드를 지원하는 최소 CSV 파서
  List<List<String>> _parseCsv(String content) {
    final rows = <List<String>>[];
    var field = StringBuffer();
    var row = <String>[];
    var inQuotes = false;

    for (var i = 0; i < content.length; i++) {
      final char = content[i];
      if (inQuotes) {
        if (char == '"') {
          if (i + 1 < content.length && content[i + 1] == '"') {
            field.write('"');
            i++;
          } else {
            inQuotes = false;
          }
        } else {
          field.write(char);
        }
      } else {
        if (char == '"') {
          inQuotes = true;
        } else if (char == ',') {
          row.add(field.toString());
          field = StringBuffer();
        } else if (char == '\n' || char == '\r') {
          if (char == '\r' &&
              i + 1 < content.length &&
              content[i + 1] == '\n') {
            i++;
          }
          row.add(field.toString());
          field = StringBuffer();
          if (row.any((c) => c.trim().isNotEmpty)) rows.add(row);
          row = <String>[];
        } else {
          field.write(char);
        }
      }
    }
    row.add(field.toString());
    if (row.any((c) => c.trim().isNotEmpty)) rows.add(row);
    return rows;
  }
}
