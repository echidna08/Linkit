import 'dart:async';
import 'dart:io';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'core/theme/app_theme.dart';
import 'core/constants/app_constants.dart';
import 'core/utils/snackbar_utils.dart';
import 'l10n/app_localizations.dart';
import 'presentation/providers/settings_provider.dart';
import 'presentation/providers/link_provider.dart';
import 'presentation/providers/link_limit_provider.dart';
import 'presentation/screens/main_screen.dart';
import 'presentation/screens/premium/paywall_sheet.dart';
import 'presentation/screens/save_link/save_link_sheet.dart';
import 'data/services/share_intent_service.dart';
import 'main.dart';

final connectivityProvider = StreamProvider<List<ConnectivityResult>>((ref) {
  return Connectivity().onConnectivityChanged;
});

class LinkdropApp extends ConsumerStatefulWidget {
  final Widget? home;
  const LinkdropApp({super.key, this.home});

  @override
  ConsumerState<LinkdropApp> createState() => _LinkdropAppState();
}

class _LinkdropAppState extends ConsumerState<LinkdropApp> {
  @override
  Widget build(BuildContext context) {
    final themeMode = ref.watch(themeModeProvider);
    final locale = ref.watch(localeProvider);

    // 공유 미디어 감시 (Share Extension에서 폴더 선택 후 자동 저장)
    ref.listen<SharedMediaItem?>(sharedMediaProvider, (previous, next) {
      if (next != null && next != previous) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          _handleSharedMedia(next);
          ref.read(sharedMediaProvider.notifier).state = null;
        });
      }
    });

    // 공유 URL 감시 (하위 호환)
    ref.listen<String?>(sharedUrlProvider, (previous, next) {
      if (next != null) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          _showSaveLinkSheet(next);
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
      locale: locale,
      localizationsDelegates: const [
        S.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: S.supportedLocales,
      builder: (context, child) {
        return _ConnectivityWrapper(child: child ?? const SizedBox.shrink());
      },
      home: widget.home ?? const _MainScreenWithSharedUrl(),
    );
  }

  Future<void> _handleSharedMedia(SharedMediaItem item) async {
    final String url = item.data;
    final String? folderId = item.folderId;

    if (url.isEmpty) return;

    try {
      // Share Extension에서 폴더를 선택했으면 바로 저장
      if (folderId != null && folderId.isNotEmpty) {
        // 중복이면 저장하지 않고 안내만
        if (ref.read(linksProvider.notifier).findByUrl(url) != null) {
          final context = navigatorKey.currentContext;
          if (context != null && context.mounted) {
            showIOSSnackBar(context, S.of(context).duplicateLink);
          }
          return;
        }
        // 제한 초과여도 항상 저장 — 확장에서 이미 "저장됨"이라 안내했으므로
        // 데이터를 버리지 않는다 (grace 정책). 저장 후 제한 도달 시 페이월 표시.
        await ref.read(linksProvider.notifier).addLink(
          url: url,
          folderId: folderId,
          isImage: item.type == SharedMediaType.image ? true : null,
        );
        _maybeShowLimitPaywall();
      } else {
        // 폴더를 선택하지 않았으면 저장 시트 표시 (시트가 제한을 하드 블록)
        _showSaveLinkSheet(url);
      }
    } catch (e) {
      _showSaveLinkSheet(url);
    }
  }

  void _maybeShowLimitPaywall() {
    final limit = ref.read(linkLimitProvider);
    if (!limit.isAtLimit) return;
    final context = navigatorKey.currentContext;
    if (context == null || !context.mounted) return;
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => PaywallSheet(
        contextMessage: S.of(context).linkLimitReachedMessage(limit.limit),
      ),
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
      _checkInitialMedia();
    });
  }

  void _checkInitialMedia() {
    if (_checkedInitialUrl) return;
    _checkedInitialUrl = true;

    // sharedMediaProvider 확인
    final media = ref.read(sharedMediaProvider);
    if (media != null) {
      // app.dart의 listener가 처리하도록 둠
      return;
    }

    // 하위 호환 - sharedUrlProvider 확인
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

class _ConnectivityWrapper extends ConsumerStatefulWidget {
  final Widget child;
  const _ConnectivityWrapper({required this.child});

  @override
  ConsumerState<_ConnectivityWrapper> createState() => _ConnectivityWrapperState();
}

class _ConnectivityWrapperState extends ConsumerState<_ConnectivityWrapper>
    with WidgetsBindingObserver {
  bool _isOffline = false;
  late StreamSubscription<List<ConnectivityResult>> _subscription;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _subscription = Connectivity().onConnectivityChanged.listen((results) async {
      var offline = results.every((r) => r == ConnectivityResult.none);
      if (offline) {
        offline = !(await _hasActualConnection());
      }
      if (offline != _isOffline && mounted) {
        setState(() => _isOffline = offline);
      }
    });
    _checkInitial();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // 스트림 이벤트가 안 오는 환경(시뮬레이터 등)에서 배너가 고착되지 않도록
    // 포그라운드 복귀 시마다 재확인한다.
    if (state == AppLifecycleState.resumed) {
      _checkInitial();
    }
  }

  Future<void> _checkInitial() async {
    final results = await Connectivity().checkConnectivity();
    var offline = results.every((r) => r == ConnectivityResult.none);

    // connectivity_plus가 none을 반환해도 실제로 인터넷이 되는 경우가 있으므로 추가 검증
    if (offline) {
      offline = !(await _hasActualConnection());
    }

    if (offline != _isOffline && mounted) {
      setState(() => _isOffline = offline);
    }
  }

  Future<bool> _hasActualConnection() async {
    try {
      final result = await InternetAddress.lookup('google.com')
          .timeout(const Duration(seconds: 3));
      return result.isNotEmpty && result[0].rawAddress.isNotEmpty;
    } on TimeoutException {
      // 느린 DNS/네트워크는 오프라인 단정 불가 — fail open (배너 미표시)
      return true;
    } on SocketException {
      return false;
    } catch (_) {
      return true;
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _subscription.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        if (_isOffline)
          MaterialBanner(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            leading: Icon(
              Icons.wifi_off_rounded,
              color: Theme.of(context).colorScheme.onErrorContainer,
            ),
            content: Text(
              S.of(context).noInternet,
              style: TextStyle(
                color: Theme.of(context).colorScheme.onErrorContainer,
                fontSize: 13,
              ),
            ),
            backgroundColor: Theme.of(context).colorScheme.errorContainer,
            actions: const [SizedBox.shrink()],
          ),
        Expanded(child: widget.child),
      ],
    );
  }
}
