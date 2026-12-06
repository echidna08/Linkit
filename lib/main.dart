import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:sentry_flutter/sentry_flutter.dart';
import 'data/models/link_item.dart';
import 'data/models/folder.dart';
import 'data/models/tag.dart';
import 'data/services/backup_service.dart';
import 'data/services/export_service.dart';
import 'data/services/notification_service.dart';
import 'data/services/premium_service.dart';
import 'presentation/providers/folder_provider.dart';
import 'presentation/providers/link_provider.dart';
import 'presentation/providers/premium_provider.dart';
import 'presentation/providers/settings_provider.dart';
import 'presentation/providers/tag_provider.dart';
import 'data/services/share_intent_service.dart';
import 'app.dart';
import 'presentation/screens/onboarding/onboarding_screen.dart';

// 전역 Navigator 키
final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();

// 공유 미디어 Provider (SharedMediaItem은 share_intent_service.dart에서 import됨)
final sharedMediaProvider = StateProvider<SharedMediaItem?>((ref) => null);

// 공유 URL Provider (하위 호환성)
final sharedUrlProvider = StateProvider<String?>((ref) => null);

// ShareIntentService Provider
final shareIntentServiceProvider = Provider<ShareIntentService>((ref) {
  return ShareIntentService();
});

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SemanticsBinding.instance.ensureSemantics();
  
  // 상태바 스타일 설정
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
    ),
  );

  // Hive 초기화
  await Hive.initFlutter();
  
  // 어댑터 등록
  Hive.registerAdapter(LinkItemAdapter());
  Hive.registerAdapter(FolderAdapter());
  Hive.registerAdapter(TagAdapter());

  const sentryDsn = String.fromEnvironment('SENTRY_DSN', defaultValue: '');

  if (sentryDsn.isNotEmpty) {
    await SentryFlutter.init(
      (options) {
        options.dsn = sentryDsn;
        options.tracesSampleRate = 0.2;
        options.environment = kReleaseMode ? 'production' : 'development';
      },
      appRunner: () => runApp(const ProviderScope(child: AppInitializer())),
    );
  } else {
    FlutterError.onError = (details) {
      FlutterError.presentError(details);
      debugPrint('FlutterError: ${details.exceptionAsString()}');
    };

    PlatformDispatcher.instance.onError = (error, stack) {
      debugPrint('Unhandled error: $error\n$stack');
      return true;
    };

    runApp(const ProviderScope(child: AppInitializer()));
  }
}

class AppInitializer extends ConsumerStatefulWidget {
  const AppInitializer({super.key});

  @override
  ConsumerState<AppInitializer> createState() => _AppInitializerState();
}

class _AppInitializerState extends ConsumerState<AppInitializer> with WidgetsBindingObserver {
  bool _isInitialized = false;
  bool _showOnboarding = false;
  late ShareIntentService _shareIntentService;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _shareIntentService = ref.read(shareIntentServiceProvider);
    _initialize();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // 앱이 다시 포그라운드로 올 때 공유 데이터 + pending 폴더 확인
    if (state == AppLifecycleState.resumed && _isInitialized) {
      _syncPendingFolders();
      _checkSharedData();
    }
    // 백그라운드 진입 시 iCloud 자동 백업 (Pro + 설정 켜짐)
    if (state == AppLifecycleState.paused && _isInitialized) {
      _autoBackup();
    }
  }

  Future<void> _autoBackup() async {
    if (!ref.read(isPremiumProvider)) return;
    if (!ref.read(icloudBackupProvider)) return;
    final json = ExportService().buildBackupJson(
      links: ref.read(linksProvider),
      folders: ref.read(foldersProvider),
      tags: ref.read(tagsProvider),
    );
    await BackupService().backup(json);
  }

  Future<void> _checkSharedData() async {
    final item = await _shareIntentService.getSharedData();
    if (item != null) {
      ref.read(sharedMediaProvider.notifier).state = item;
      await _shareIntentService.clearSharedData();
    }
  }

  Future<void> _syncPendingFolders() async {
    final pending = await _shareIntentService.getPendingNewFolders();
    if (pending.isEmpty) return;
    
    for (final folder in pending) {
      final id = folder['id'] as String?;
      final name = folder['name'] as String?;
      if (id != null && name != null) {
        await ref.read(foldersProvider.notifier).addFolderWithId(
          id: id,
          name: name,
        );
      }
    }
    await _shareIntentService.clearPendingNewFolders();
    _saveFoldersToNative();
  }

  Future<void> _initialize() async {
    try {
      // 데이터 로드
      await ref.read(foldersProvider.notifier).loadFolders();
      await ref.read(linksProvider.notifier).loadLinks();
      await ref.read(tagsProvider.notifier).loadTags();
      await ref.read(themeModeProvider.notifier).init();
      await ref.read(localeProvider.notifier).init();
      await ref.read(openInExternalBrowserProvider.notifier).init();
      await ref.read(notificationsEnabledProvider.notifier).init();
      await ref.read(linkReminderProvider.notifier).init();
      await ref.read(appUpdatesProvider.notifier).init();
      await ref.read(icloudBackupProvider.notifier).init();
      
      // 알림 서비스 초기화
      await NotificationService.instance.init();
      
      // 프리미엄 서비스 초기화 + 상태 복원/확인/리스너 등록
      await PremiumService.instance.init();
      await ref.read(isPremiumProvider.notifier).init();
      
      // 기존 리마인더가 있는 링크들의 알림 재등록
      await _reregisterReminders();
      
      // Share Extension에서 만든 폴더 동기화
      await _syncPendingFolders();
      
      // 폴더 목록을 네이티브에 저장 (Share Extension용)
      _saveFoldersToNative();
      
      // 초기 공유 데이터 확인
      final initialMedia = await _shareIntentService.getSharedData();
      if (initialMedia != null) {
        ref.read(sharedMediaProvider.notifier).state = initialMedia;
        await _shareIntentService.clearSharedData();
      }
      
      // 공유 인텐트 서비스 초기화
      _shareIntentService.init();
      
      // 공유 스트림 리스닝
      _shareIntentService.sharedMediaStream.listen((item) {
        ref.read(sharedMediaProvider.notifier).state = item;
      });

      // 온보딩 체크
      final settingsBox = await Hive.openBox('settings');
      final hasSeenOnboarding = settingsBox.get('hasSeenOnboarding', defaultValue: false) as bool;

      if (mounted) {
        setState(() {
          _isInitialized = true;
          _showOnboarding = !hasSeenOnboarding;
        });
      }
    } catch (e) {
      debugPrint('Initialization error: $e');
      if (mounted) {
        setState(() => _isInitialized = true);
      }
    }
  }

  Future<void> _reregisterReminders() async {
    final links = ref.read(linksProvider);
    final now = DateTime.now();
    for (final link in links) {
      if (link.reminderAt != null && link.reminderAt!.isAfter(now)) {
        await NotificationService.instance.scheduleReminder(
          link: link,
          scheduledTime: link.reminderAt!,
        );
      }
    }
  }

  void _saveFoldersToNative() {
    final folders = ref.read(foldersProvider);
    final folderList = folders.map((f) => {
      'id': f.id,
      'name': f.name,
    }).toList();
    _shareIntentService.saveFoldersToNative(folderList);
  }

  void _saveRecentLinksToNative(List<LinkItem> links) {
    // 최신순 상위 5개만 위젯에 노출
    final recent = links.take(5).map((l) => {
      'title': l.title,
      'url': l.url,
      'domain': l.domain ?? '',
      'createdAt': l.createdAt.toIso8601String(),
    }).toList();
    _shareIntentService.saveRecentLinksToNative(recent);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _shareIntentService.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // 폴더 변경 감지하여 네이티브에 저장
    ref.listen(foldersProvider, (previous, next) {
      if (previous != next) {
        _saveFoldersToNative();
      }
    });

    // 링크 변경 감지하여 위젯용 최근 링크 스냅샷 저장
    ref.listen(linksProvider, (previous, next) {
      if (previous != next) {
        _saveRecentLinksToNative(next);
      }
    });

    if (!_isInitialized) {
      return MaterialApp(
        debugShowCheckedModeBanner: false,
        home: Scaffold(
          backgroundColor: const Color(0xFF000000), // iOS 다크 배경
          body: Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  width: 80,
                  height: 80,
                  decoration: BoxDecoration(
                    color: const Color(0xFF0091FF).withOpacity(0.2), // iOS 파란색
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: const Icon(
                    Icons.link,
                    size: 40,
                    color: Color(0xFF0091FF), // iOS 파란색 (다크 모드)
                  ),
                ),
                const SizedBox(height: 24),
                const CircularProgressIndicator(
                  color: Color(0xFF0091FF), // iOS 파란색 (다크 모드)
                ),
              ],
            ),
          ),
        ),
      );
    }

    if (_showOnboarding) {
      return LinkdropApp(
        home: OnboardingScreen(
          onComplete: () async {
            final box = Hive.box('settings');
            await box.put('hasSeenOnboarding', true);
            if (mounted) {
              setState(() => _showOnboarding = false);
            }
          },
        ),
      );
    }

    return const LinkdropApp();
  }
}
