import 'dart:async';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:icloud_storage/icloud_storage.dart';
import 'package:path_provider/path_provider.dart';

/// iCloud 자동 백업 (Pro).
/// 백업 파일 하나(backup.json)를 iCloud 컨테이너에 유지한다 — 복잡한 버전 관리 없음.
///
/// 사전 조건: Apple Developer 포털에서 iCloud 컨테이너
/// `iCloud.com.linkdrop.app` 생성 + Xcode Signing & Capabilities에서
/// iCloud(CloudDocuments) 활성화. 미설정 시 모든 호출이 조용히 실패(false)한다.
class BackupService {
  static const containerId = 'iCloud.com.linkdrop.app';
  static const _backupFileName = 'backup.json';
  static const _timeout = Duration(seconds: 30);

  /// JSON 문자열을 iCloud에 업로드. 성공 여부 반환.
  Future<bool> backup(String jsonString) async {
    try {
      final dir = await getTemporaryDirectory();
      final file = File('${dir.path}/$_backupFileName');
      await file.writeAsString(jsonString);

      final completer = Completer<void>();
      await ICloudStorage.upload(
        containerId: containerId,
        filePath: file.path,
        destinationRelativePath: _backupFileName,
        onProgress: (stream) {
          stream.listen(
            null,
            onDone: completer.complete,
            onError: completer.completeError,
            cancelOnError: true,
          );
        },
      );
      await completer.future.timeout(_timeout);
      return true;
    } catch (e) {
      debugPrint('iCloud backup failed: $e');
      return false;
    }
  }

  /// 마지막 백업 시각. 백업이 없거나 iCloud 미설정이면 null.
  Future<DateTime?> lastBackupAt() async {
    try {
      final files = await ICloudStorage.gather(containerId: containerId);
      for (final f in files) {
        if (f.relativePath == _backupFileName) return f.contentChangeDate;
      }
      return null;
    } catch (e) {
      debugPrint('iCloud gather failed: $e');
      return null;
    }
  }

  /// iCloud 백업 JSON 다운로드. 없거나 실패 시 null.
  Future<String?> restore() async {
    try {
      final files = await ICloudStorage.gather(containerId: containerId);
      final exists = files.any((f) => f.relativePath == _backupFileName);
      if (!exists) return null;

      final dir = await getTemporaryDirectory();
      final destPath = '${dir.path}/restored_$_backupFileName';
      final dest = File(destPath);
      if (await dest.exists()) await dest.delete();

      final completer = Completer<void>();
      await ICloudStorage.download(
        containerId: containerId,
        relativePath: _backupFileName,
        destinationFilePath: destPath,
        onProgress: (stream) {
          stream.listen(
            null,
            onDone: completer.complete,
            onError: completer.completeError,
            cancelOnError: true,
          );
        },
      );
      await completer.future.timeout(_timeout);

      if (!await dest.exists()) return null;
      return dest.readAsString();
    } catch (e) {
      debugPrint('iCloud restore failed: $e');
      return null;
    }
  }
}
