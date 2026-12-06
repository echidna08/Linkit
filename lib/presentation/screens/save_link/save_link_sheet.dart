import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../data/models/folder.dart';
import '../../../l10n/app_localizations.dart';
import '../../providers/link_provider.dart';
import '../../providers/folder_provider.dart';
import '../../providers/link_limit_provider.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/utils/folder_utils.dart';
import '../../../core/utils/snackbar_utils.dart';
import '../../../main.dart' show navigatorKey;
import '../folders/add_folder_sheet.dart';
import '../premium/paywall_sheet.dart';
import '../../widgets/ink_widgets.dart';
import '../../../core/theme/app_colors.dart';

class SaveLinkSheet extends ConsumerStatefulWidget {
  final String? initialUrl;
  final String? initialFolderId;

  const SaveLinkSheet({
    super.key,
    this.initialUrl,
    this.initialFolderId,
  });

  @override
  ConsumerState<SaveLinkSheet> createState() => _SaveLinkSheetState();
}

class _SaveLinkSheetState extends ConsumerState<SaveLinkSheet> {
  late final TextEditingController _urlController;
  late final TextEditingController _memoController;
  late String _selectedFolderId;
  bool _isLoading = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _urlController = TextEditingController(text: widget.initialUrl ?? '');
    _memoController = TextEditingController();
    _selectedFolderId = widget.initialFolderId ?? AppConstants.defaultFolderId;
    
    // 클립보드에서 URL 가져오기 시도
    if (widget.initialUrl == null) {
      _pasteFromClipboard();
    }
  }

  Future<void> _pasteFromClipboard() async {
    try {
      final data = await Clipboard.getData(Clipboard.kTextPlain);
      if (data?.text != null) {
        final text = data!.text!;
        // URL인지 확인
        if (text.startsWith('http://') || text.startsWith('https://') ||
            text.contains('.') && !text.contains(' ')) {
          setState(() {
            _urlController.text = text;
          });
        }
      }
    } catch (_) {}
  }

  @override
  void dispose() {
    _urlController.dispose();
    _memoController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = AppInk.of(context);
    final s = S.of(context);
    final folders = ref.watch(foldersProvider);
    final bottomPadding = MediaQuery.of(context).viewInsets.bottom;
    final limit = ref.watch(linkLimitProvider);

    return Container(
      decoration: BoxDecoration(
        color: c.paper,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
      ),
      child: Padding(
        padding: EdgeInsets.only(bottom: bottomPadding),
        child: SafeArea(
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Center(child: SheetGrabber()),
                Padding(
                  padding: const EdgeInsets.fromLTRB(kGutter, 8, kGutter, 0),
                  child: Text(
                    s.saveLink,
                    style: InkType.display(c.ink).copyWith(fontSize: 28),
                  ),
                ),
                const SizedBox(height: 20),
                // URL: 링크답게 파란 글씨
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: kGutter),
                  child: TextField(
                    controller: _urlController,
                    style: InkType.body(c.accent).copyWith(fontSize: 17),
                    cursorColor: c.accent,
                    autocorrect: false,
                    decoration: InputDecoration(
                      hintText: s.urlHint,
                      errorText: _errorMessage,
                      suffixIconConstraints:
                          const BoxConstraints(minWidth: 44, minHeight: 44),
                      suffixIcon: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: _pasteFromClipboard,
                        child: Icon(
                          CupertinoIcons.doc_on_clipboard,
                          size: 20,
                          color: c.ink2,
                        ),
                      ),
                    ),
                    keyboardType: TextInputType.url,
                    textInputAction: TextInputAction.next,
                    onChanged: (_) {
                      if (_errorMessage != null) {
                        setState(() => _errorMessage = null);
                      }
                    },
                  ),
                ),
                const SizedBox(height: 8),
                // 메모
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: kGutter),
                  child: TextField(
                    controller: _memoController,
                    style: InkType.body(c.ink).copyWith(fontSize: 17),
                    cursorColor: c.accent,
                    decoration: InputDecoration(hintText: s.memoOptional),
                    minLines: 1,
                    maxLines: 3,
                    textInputAction: TextInputAction.done,
                  ),
                ),
                const SizedBox(height: 28),
                // 폴더 선택
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: kGutter),
                  child: Text(s.folder, style: InkType.label(c.ink3)),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  height: 40,
                  child: ListView.builder(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: kGutter - 4),
                    itemCount: folders.length + 1,
                    itemBuilder: (context, index) {
                      if (index == folders.length) {
                        return _buildAddFolderChip();
                      }
                      return _buildFolderChip(folders[index]);
                    },
                  ),
                ),
                const SizedBox(height: 28),
                // 무료 제한 임박 안내 (탭 → 페이월)
                if (limit.isNearLimit)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(kGutter, 0, kGutter, 12),
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () {
                        showModalBottomSheet(
                          context: context,
                          isScrollControlled: true,
                          backgroundColor: Colors.transparent,
                          builder: (context) => PaywallSheet(
                            contextMessage: S
                                .of(context)
                                .linkLimitReachedMessage(limit.limit),
                          ),
                        );
                      },
                      child: Text(
                        s.linkUsage(limit.count, limit.limit),
                        style: InkType.meta(c.accent).copyWith(
                          decoration: TextDecoration.underline,
                          decorationColor: c.accent,
                        ),
                      ),
                    ),
                  ),
                // 저장 버튼
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: kGutter),
                  child: SizedBox(
                    height: 54,
                    child: ElevatedButton(
                      onPressed: _isLoading ? null : _saveLink,
                      child: _isLoading
                          ? CupertinoActivityIndicator(color: c.paper)
                          : Text(s.save),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildAddFolderChip() {
    final c = AppInk.of(context);

    return GestureDetector(
      onTap: () async {
        await showModalBottomSheet(
          context: context,
          isScrollControlled: true,
          backgroundColor: Colors.transparent,
          builder: (context) => const AddFolderSheet(),
        );
        if (mounted) {
          final folders = ref.read(foldersProvider);
          if (folders.isNotEmpty) {
            setState(() => _selectedFolderId = folders.last.id);
          }
        }
      },
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 4),
        padding: const EdgeInsets.symmetric(horizontal: 12),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(CupertinoIcons.plus, color: c.ink2, size: 14),
            const SizedBox(width: 6),
            Text(
              S.of(context).addFolder,
              style: InkType.body(c.ink2).copyWith(fontSize: 14, fontWeight: FontWeight.w500),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFolderChip(Folder folder) {
    final c = AppInk.of(context);
    final isSelected = folder.id == _selectedFolderId;
    final folderColor = Color(folder.colorValue);

    return GestureDetector(
      onTap: () {
        HapticFeedback.selectionClick();
        setState(() => _selectedFolderId = folder.id);
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        curve: Curves.easeOut,
        margin: const EdgeInsets.symmetric(horizontal: 4),
        padding: const EdgeInsets.symmetric(horizontal: 12),
        decoration: BoxDecoration(
          color: isSelected ? c.ink : Colors.transparent,
          borderRadius: BorderRadius.circular(6),
          border: Border.all(color: isSelected ? c.ink : c.line),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              FolderIcons.getIcon(folder.iconName),
              color: isSelected ? c.paper : folderColor,
              size: 15,
            ),
            const SizedBox(width: 6),
            Text(
              folderDisplayName(folder, context),
              style: TextStyle(
                fontFamily: 'Pretendard',
                fontSize: 14,
                fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
                color: isSelected ? c.paper : c.ink,
              ),
            ),
          ],
        ),
      ),

    );
  }

  Future<void> _saveLink() async {
    // 무료 티어 링크 제한 — 도달 시 저장 대신 페이월
    final limit = ref.read(linkLimitProvider);
    if (limit.isAtLimit) {
      final message = S.of(context).linkLimitReachedMessage(limit.limit);
      Navigator.pop(context);
      final rootContext = navigatorKey.currentContext;
      if (rootContext != null && rootContext.mounted) {
        showModalBottomSheet(
          context: rootContext,
          isScrollControlled: true,
          backgroundColor: Colors.transparent,
          builder: (context) => PaywallSheet(contextMessage: message),
        );
      }
      return;
    }

    final url = _urlController.text.trim();

    if (url.isEmpty) {
      setState(() => _errorMessage = S.of(context).enterUrl);
      return;
    }

    // URL 정규화
    String normalizedUrl = url;
    if (!url.startsWith('http://') && !url.startsWith('https://')) {
      normalizedUrl = 'https://$url';
    }

    // URL 유효성 검사
    try {
      final uri = Uri.parse(normalizedUrl);
      if (!uri.hasScheme || uri.host.isEmpty) {
        throw const FormatException('Invalid URL');
      }
    } catch (_) {
      setState(() => _errorMessage = S.of(context).invalidUrl);
      return;
    }

    // 중복 감지
    if (ref.read(linksProvider.notifier).findByUrl(normalizedUrl) != null) {
      setState(() => _errorMessage = S.of(context).duplicateLink);
      return;
    }

    setState(() => _isLoading = true);

    try {
      await ref.read(linksProvider.notifier).addLink(
        url: normalizedUrl,
        folderId: _selectedFolderId,
        memo: _memoController.text.trim().isEmpty ? null : _memoController.text.trim(),
      );

      if (mounted) {
        HapticFeedback.lightImpact();
        Navigator.pop(context);
        final rootContext = navigatorKey.currentContext;
        if (rootContext != null && rootContext.mounted) {
          showIOSSnackBar(
            rootContext,
            S.of(rootContext).linkSaved,
            icon: CupertinoIcons.checkmark_circle,
          );
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _errorMessage = S.of(context).linkSaveFailed;
          _isLoading = false;
        });
      }
    }
  }
}
