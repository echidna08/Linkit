import 'dart:io';

/// 로컬 파일 경로인지 확인
bool isLocalFilePath(String? path) {
  if (path == null || path.isEmpty) return false;
  
  return path.startsWith('file://') || 
         path.startsWith('/') ||
         path.contains('/var/') ||
         path.contains('/Users/') ||
         path.contains('/Library/') ||
         path.contains('https://file///') ||
         path.startsWith('https:///');
}

/// 로컬 파일 경로를 정규화 → 실제 파일 시스템 절대 경로로 반환
String normalizeLocalPath(String path) {
  // https://file///path → /path
  if (path.startsWith('https://file///')) {
    return path.replaceFirst('https://file///', '/');
  }
  
  // https:///path → /path (잘못된 scheme 제거)
  if (path.startsWith('https:///')) {
    return path.replaceFirst('https://', '');
  }
  
  // file:///path → /path
  if (path.startsWith('file:///')) {
    return path.substring(7);
  }
  
  // file://path → /path
  if (path.startsWith('file://')) {
    return path.substring(7);
  }
  
  // 이미 절대 경로
  if (path.startsWith('/')) {
    return path;
  }
  
  return path;
}

/// File 객체로 변환
File getFileFromPath(String path) {
  final absolutePath = normalizeLocalPath(path);
  return File(absolutePath);
}
