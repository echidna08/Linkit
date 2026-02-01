import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'data/models/link_item.dart';
import 'data/models/folder.dart';
import 'presentation/providers/folder_provider.dart';
import 'presentation/providers/link_provider.dart';
import 'presentation/providers/settings_provider.dart';
import 'data/services/share_intent_service.dart';
import 'app.dart';

// 전역 Navigator 키
final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();

// 공유 URL Provider
final sharedUrlProvider = StateProvider<String?>((ref) => null);

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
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

  runApp(const ProviderScope(child: AppInitializer()));
}

class AppInitializer extends ConsumerStatefulWidget {
  const AppInitializer({super.key});

  @override
  ConsumerState<AppInitializer> createState() => _AppInitializerState();
}

class _AppInitializerState extends ConsumerState<AppInitializer> with WidgetsBindingObserver {
  bool _isInitialized = false;
  final ShareIntentService _shareIntentService = ShareIntentService();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _initialize();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // 앱이 다시 포그라운드로 올 때 공유 데이터 확인
    if (state == AppLifecycleState.resumed && _isInitialized) {
      _checkSharedData();
    }
  }

  Future<void> _checkSharedData() async {
    final text = await _shareIntentService.getInitialSharedText();
    if (text != null) {
      final url = _shareIntentService.extractUrl(text);
      if (url != null) {
        ref.read(sharedUrlProvider.notifier).state = url;
      }
    }
  }

  Future<void> _initialize() async {
    try {
      // 데이터 로드
      await ref.read(foldersProvider.notifier).loadFolders();
      await ref.read(linksProvider.notifier).loadLinks();
      await ref.read(themeModeProvider.notifier).init();
      await ref.read(openInExternalBrowserProvider.notifier).init();
      
      // 초기 공유 데이터 확인
      final initialText = await _shareIntentService.getInitialSharedText();
      if (initialText != null) {
        final url = _shareIntentService.extractUrl(initialText);
        if (url != null) {
          ref.read(sharedUrlProvider.notifier).state = url;
          print('Initial shared URL: $url');
        }
      }
      
      // 공유 인텐트 서비스 초기화 (폴링)
      _shareIntentService.init();
      
      // 공유 스트림 리스닝
      _shareIntentService.sharedTextStream.listen((text) {
        final url = _shareIntentService.extractUrl(text);
        if (url != null) {
          print('Stream URL received: $url');
          ref.read(sharedUrlProvider.notifier).state = url;
        }
      });

      if (mounted) {
        setState(() => _isInitialized = true);
      }
    } catch (e) {
      print('Initialization error: $e');
      if (mounted) {
        setState(() => _isInitialized = true);
      }
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _shareIntentService.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!_isInitialized) {
      return MaterialApp(
        debugShowCheckedModeBanner: false,
        home: Scaffold(
          backgroundColor: const Color(0xFF0F172A),
          body: Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  width: 80,
                  height: 80,
                  decoration: BoxDecoration(
                    color: const Color(0xFF2563EB).withOpacity(0.2),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: const Icon(
                    Icons.link,
                    size: 40,
                    color: Color(0xFF2563EB),
                  ),
                ),
                const SizedBox(height: 24),
                const CircularProgressIndicator(
                  color: Color(0xFF2563EB),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return const LinkdropApp();
  }
}
