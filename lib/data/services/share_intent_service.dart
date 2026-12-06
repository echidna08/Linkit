import 'dart:async';
import 'package:flutter/services.dart';

enum SharedMediaType { text, url, image }

class SharedMediaItem {
  final String data;
  final SharedMediaType type;
  final String? thumbnailPath;
  final String? title;
  final String? description;
  final String? folderId;
  final bool alreadySaved;

  SharedMediaItem({
    required this.data,
    required this.type,
    this.thumbnailPath,
    this.title,
    this.description,
    this.folderId,
    this.alreadySaved = false,
  });
}

class ShareIntentService {
  static const _channel = MethodChannel('app.linkdrop/share');
  
  Timer? _pollTimer;
  final _sharedMediaController = StreamController<SharedMediaItem>.broadcast();
  
  Stream<SharedMediaItem> get sharedMediaStream => _sharedMediaController.stream;

  void init() {
    // 주기적으로 공유 데이터 확인 (앱이 실행 중일 때)
    _pollTimer = Timer.periodic(const Duration(seconds: 2), (_) {
      _checkSharedData();
    });
  }

  Future<void> _checkSharedData() async {
    try {
      final data = await getSharedData();
      if (data != null) {
        _sharedMediaController.add(data);
        await clearSharedData();
      }
    } catch (e) {
      // Silently ignore - this is expected when no native handler
    }
  }

  Future<SharedMediaItem?> getSharedData() async {
    try {
      final result = await _channel.invokeMethod<Map<dynamic, dynamic>>('getSharedData');
      if (result != null) {
        final typeStr = result['type'] as String?;
        final data = result['data'] as String?;
        
        if (data != null && data.isNotEmpty) {
          SharedMediaType type;
          switch (typeStr) {
            case 'image':
              type = SharedMediaType.image;
              break;
            case 'url':
              type = SharedMediaType.url;
              break;
            default:
              type = SharedMediaType.text;
          }
          
          return SharedMediaItem(
            data: data,
            type: type,
            thumbnailPath: result['thumbnailPath'] as String?,
            title: result['title'] as String?,
            description: result['description'] as String?,
            folderId: result['folderId'] as String?,
            alreadySaved: result['alreadySaved'] == true,
          );
        }
      }
    } catch (e) {
      // Silently ignore MissingPluginException
    }
    return null;
  }

  Future<void> clearSharedData() async {
    try {
      await _channel.invokeMethod('clearSharedData');
    } catch (e) {
      // Silently ignore
    }
  }

  Future<void> saveFoldersToNative(List<Map<String, dynamic>> folders) async {
    try {
      await _channel.invokeMethod('saveFolders', {'folders': folders});
    } catch (e) {
      // Silently ignore
    }
  }

  /// 홈 화면 위젯용 최근 링크 스냅샷 저장 (위젯 타임라인도 함께 갱신됨)
  Future<void> saveRecentLinksToNative(
      List<Map<String, dynamic>> links) async {
    try {
      await _channel.invokeMethod('saveRecentLinks', {'links': links});
    } catch (e) {
      // Silently ignore (위젯 미설치/미지원 환경)
    }
  }

  Future<List<Map<String, dynamic>>> getPendingNewFolders() async {
    try {
      final result = await _channel.invokeMethod<List<dynamic>>('getPendingNewFolders');
      if (result != null) {
        return result.map((e) => Map<String, dynamic>.from(e as Map)).toList();
      }
    } catch (e) {
      // Silently ignore
    }
    return [];
  }

  Future<void> clearPendingNewFolders() async {
    try {
      await _channel.invokeMethod('clearPendingNewFolders');
    } catch (e) {
      // Silently ignore
    }
  }

  // URL 추출 (텍스트에서 URL만 추출)
  String? extractUrl(String text) {
    final urlPattern = RegExp(
      r'https?://[^\s<>"{}|\\^`\[\]]+',
      caseSensitive: false,
    );
    
    final match = urlPattern.firstMatch(text);
    return match?.group(0);
  }

  void dispose() {
    _pollTimer?.cancel();
    _sharedMediaController.close();
  }
}
