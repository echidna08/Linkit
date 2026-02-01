import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'core/theme/app_theme.dart';
import 'core/constants/app_constants.dart';
import 'presentation/providers/settings_provider.dart';
import 'presentation/screens/main_screen.dart';
import 'presentation/screens/save_link/save_link_sheet.dart';
import 'main.dart';

class LinkdropApp extends ConsumerStatefulWidget {
  const LinkdropApp({super.key});

  @override
  ConsumerState<LinkdropApp> createState() => _LinkdropAppState();
}

class _LinkdropAppState extends ConsumerState<LinkdropApp> {
  @override
  Widget build(BuildContext context) {
    final themeMode = ref.watch(themeModeProvider);

    // 공유 URL 감시
    ref.listen<String?>(sharedUrlProvider, (previous, next) {
      if (next != null) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          _showSaveLinkSheet(next);
          // URL 처리 후 클리어
          ref.read(sharedUrlProvider.notifier).state = null;
        });
      }
    });

    return MaterialApp(
      navigatorKey: navigatorKey,
      title: AppConstants.appName,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: themeMode,
      home: const _MainScreenWithSharedUrl(),
    );
  }

  void _showSaveLinkSheet(String url) {
    final context = navigatorKey.currentContext;
    if (context != null) {
      showModalBottomSheet(
        context: context,
        isScrollControlled: true,
        backgroundColor: Colors.transparent,
        builder: (context) => SaveLinkSheet(initialUrl: url),
      );
    }
  }
}

class _MainScreenWithSharedUrl extends ConsumerStatefulWidget {
  const _MainScreenWithSharedUrl();

  @override
  ConsumerState<_MainScreenWithSharedUrl> createState() => _MainScreenWithSharedUrlState();
}

class _MainScreenWithSharedUrlState extends ConsumerState<_MainScreenWithSharedUrl> {
  bool _checkedInitialUrl = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _checkInitialUrl();
    });
  }

  void _checkInitialUrl() {
    if (_checkedInitialUrl) return;
    _checkedInitialUrl = true;

    final url = ref.read(sharedUrlProvider);
    if (url != null) {
      showModalBottomSheet(
        context: context,
        isScrollControlled: true,
        backgroundColor: Colors.transparent,
        builder: (context) => SaveLinkSheet(initialUrl: url),
      );
      ref.read(sharedUrlProvider.notifier).state = null;
    }
  }

  @override
  Widget build(BuildContext context) {
    return const MainScreen();
  }
}
