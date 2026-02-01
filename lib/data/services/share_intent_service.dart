import 'dart:async';
import 'package:flutter/services.dart';

class ShareIntentService {
  static const _channel = MethodChannel('app.linkdrop/share');
  
  Timer? _pollTimer;
  final _sharedTextController = StreamController<String>.broadcast();
  
  Stream<String> get sharedTextStream => _sharedTextController.stream;

  void init() {
    // 주기적으로 공유 데이터 확인 (앱이 실행 중일 때)
    _pollTimer = Timer.periodic(const Duration(milliseconds: 500), (_) {
      _checkSharedText();
    });
  }

  Future<void> _checkSharedText() async {
    try {
      final text = await _channel.invokeMethod<String>('getSharedText');
      if (text != null && text.isNotEmpty) {
        print('Received shared text from native: $text');
        _sharedTextController.add(text);
      }
    } catch (e) {
      // Ignore errors
    }
  }

  // 앱이 시작될 때 초기 공유 데이터 확인
  Future<String?> getInitialSharedText() async {
    try {
      final text = await _channel.invokeMethod<String>('getSharedText');
      if (text != null && text.isNotEmpty) {
        print('Initial shared text from native: $text');
        return text;
      }
    } catch (e) {
      print('getInitialSharedText error: $e');
    }
    return null;
  }

  // URL 추출 (텍스트에서 URL만 추출)
  String? extractUrl(String text) {
    // URL 패턴 매칭
    final urlPattern = RegExp(
      r'https?://[^\s<>"{}|\\^`\[\]]+',
      caseSensitive: false,
    );
    
    final match = urlPattern.firstMatch(text);
    return match?.group(0);
  }

  void dispose() {
    _pollTimer?.cancel();
    _sharedTextController.close();
  }
}
