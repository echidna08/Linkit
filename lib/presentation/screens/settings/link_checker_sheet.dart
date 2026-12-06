import 'dart:async';
import 'dart:io';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import '../../../core/utils/snackbar_utils.dart';
import '../../../data/models/link_item.dart';
import '../../../l10n/app_localizations.dart';
import '../../providers/link_provider.dart';

/// 깨진 링크 검사 (Pro) — HEAD 요청 배치로 404 등 확정 오류만 표시.
/// 타임아웃/차단(봇 방어)은 오탐 방지를 위해 정상으로 간주한다.
class LinkCheckerSheet extends ConsumerStatefulWidget {
  const LinkCheckerSheet({super.key});

  @override
  ConsumerState<LinkCheckerSheet> createState() => _LinkCheckerSheetState();
}

class _DeadLink {
  final LinkItem link;
  final int? statusCode; // null = 연결 자체가 불가(호스트 없음 등)
  const _DeadLink(this.link, this.statusCode);
}

class _LinkCheckerSheetState extends ConsumerState<LinkCheckerSheet> {
  bool _running = true;
  int _done = 0;
  int _total = 0;
  final List<_DeadLink> _dead = [];

  static const _concurrency = 5;
  static const _timeout = Duration(seconds: 8);

  @override
  void initState() {
    super.initState();
    _run();
  }

  Future<void> _run() async {
    // 이미지(로컬 파일 포함)는 제외하고 웹 링크만 검사
    final links = ref
        .read(linksProvider)
        .where((l) => !l.isImage && l.url.startsWith('http'))
        .toList();
    _total = links.length;
    if (mounted) setState(() {});

    for (var i = 0; i < links.length; i += _concurrency) {
      if (!mounted) return;
      final batch = links.skip(i).take(_concurrency);
      await Future.wait(batch.map(_check));
      if (mounted) setState(() {});
    }
    if (mounted) setState(() => _running = false);
  }

  Future<void> _check(LinkItem link) async {
    try {
      final uri = Uri.parse(link.url);
      var response = await http.head(uri, headers: _headers).timeout(_timeout);
      // HEAD를 막는 서버는 GET으로 재시도
      if (response.statusCode == 405 || response.statusCode == 501) {
        response = await http.get(uri, headers: _headers).timeout(_timeout);
      }
      // 확정 오류만 dead 처리. 403/429는 봇 차단일 가능성이 높아 제외.
      if (response.statusCode >= 400 &&
          response.statusCode != 403 &&
          response.statusCode != 429) {
        _dead.add(_DeadLink(link, response.statusCode));
      }
    } on SocketException {
      _dead.add(_DeadLink(link, null)); // 호스트 없음/연결 거부
    } on TimeoutException {
      // 느린 서버는 오탐 방지를 위해 통과
    } catch (_) {
      // 기타 오류도 통과 (오탐 방지 우선)
    } finally {
      _done++;
    }
  }

  Future<void> _deleteOne(_DeadLink dead) async {
    await ref.read(linksProvider.notifier).deleteLink(dead.link.id);
    setState(() => _dead.remove(dead));
  }

  Future<void> _deleteAll() async {
    final ids = _dead.map((d) => d.link.id).toSet();
    await ref.read(linksProvider.notifier).deleteLinks(ids);
    setState(() => _dead.clear());
    if (mounted) {
      showIOSSnackBar(context, S.of(context).nLinksDeleted(ids.length));
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final s = S.of(context);
    final screenHeight = MediaQuery.of(context).size.height;

    return Container(
      constraints: BoxConstraints(maxHeight: screenHeight * 0.75),
      decoration: BoxDecoration(
        color: theme.scaffoldBackgroundColor,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 40,
              height: 4,
              margin: const EdgeInsets.symmetric(vertical: 12),
              decoration: BoxDecoration(
                color: theme.colorScheme.onSurface.withOpacity(0.2),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
              child: Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: const Color(0xFFD92D20).withOpacity(0.1),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: const Icon(
                      CupertinoIcons.link_circle,
                      color: Color(0xFFD92D20),
                      size: 22,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      s.checkDeadLinks,
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  if (!_running && _dead.isNotEmpty)
                    CupertinoButton(
                      padding: EdgeInsets.zero,
                      onPressed: _deleteAll,
                      child: Text(
                        s.deleteAll,
                        style: const TextStyle(
                          fontSize: 15,
                          color: Color(0xFFD92D20),
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                ],
              ),
            ),
            if (_running) ...[
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 24, 20, 8),
                child: Column(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(2),
                      child: LinearProgressIndicator(
                        value: _total == 0 ? null : _done / _total,
                        minHeight: 4,
                        backgroundColor: isDark
                            ? const Color(0xFF202024)
                            : const Color(0xFFE6E6E8),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      s.checkingLinks(_done, _total),
                      style: const TextStyle(
                        fontSize: 13,
                        color: Color(0xFF85858B),
                      ),
                    ),
                  ],
                ),
              ),
            ] else if (_dead.isEmpty) ...[
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 40),
                child: Column(
                  children: [
                    const Icon(
                      CupertinoIcons.checkmark_circle,
                      size: 44,
                      color: Color(0xFF1F9D55),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      s.noDeadLinks,
                      style: TextStyle(
                        fontSize: 16,
                        color: isDark ? const Color(0xFFF2F2F3) : const Color(0xFF0A0A0A),
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
            ] else ...[
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 8),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    s.nDeadLinksFound(_dead.length),
                    style: const TextStyle(
                      fontSize: 13,
                      color: Color(0xFF85858B),
                    ),
                  ),
                ),
              ),
            ],
            if (_dead.isNotEmpty)
              Flexible(
                child: ListView.separated(
                  shrinkWrap: true,
                  padding: const EdgeInsets.fromLTRB(20, 4, 20, 8),
                  itemCount: _dead.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 8),
                  itemBuilder: (context, index) {
                    final dead = _dead[index];
                    return Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: isDark ? const Color(0xFF161618) : const Color(0xFFF5F5F6),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 6, vertical: 3),
                            decoration: BoxDecoration(
                              color: const Color(0xFFD92D20).withOpacity(0.1),
                              borderRadius: BorderRadius.circular(5),
                            ),
                            child: Text(
                              dead.statusCode?.toString() ?? '!',
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: Color(0xFFD92D20),
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  dead.link.title,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w500,
                                    color:
                                        isDark ? const Color(0xFFF2F2F3) : const Color(0xFF0A0A0A),
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  dead.link.url,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: Color(0xFF85858B),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          CupertinoButton(
                            padding: EdgeInsets.zero,
                            onPressed: () => _deleteOne(dead),
                            child: const Icon(
                              CupertinoIcons.trash,
                              size: 20,
                              color: Color(0xFFD92D20),
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }

  static const _headers = {
    'User-Agent':
        'Mozilla/5.0 (iPhone; CPU iPhone OS 17_0 like Mac OS X) AppleWebKit/605.1.15',
  };
}
