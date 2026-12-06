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
import '../../widgets/glass_surface.dart';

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
    final theme = Theme.of(context);
    final folders = ref.watch(foldersProvider);
    final bottomPadding = MediaQuery.of(context).viewInsets.bottom;

    final isDark = theme.brightness == Brightness.dark;

    return GlassSurface(
      borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
      blur: 36,
      tint: isDark
          ? const Color(0xFF1C1C1E).withOpacity(0.68)
          : const Color(0xFFF7F7FA).withOpacity(0.68),
      child: Padding(
        padding: EdgeInsets.only(bottom: bottomPadding),
        child: SafeArea(
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // 핸들
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  margin: const EdgeInsets.symmetric(vertical: 12),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.onSurface.withOpacity(0.2),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              // 타이틀 — 타이포 중심
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 6, 20, 0),
                child: Text(
                  S.of(context).saveLink,
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.5,
                    color: isDark ? Colors.white : Colors.black,
                  ),
                ),
              ),
              const SizedBox(height: 18),
              // URL 입력
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: TextField(
                  controller: _urlController,
                  decoration: InputDecoration(
                    labelText: S.of(context).urlLabel,
                    hintText: S.of(context).urlHint,
                    errorText: _errorMessage,
                    suffixIcon: IconButton(
                      icon: const Icon(Icons.content_paste),
                      onPressed: _pasteFromClipboard,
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
              const SizedBox(height: 16),
              // 메모 입력
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: TextField(
                  controller: _memoController,
                  decoration: InputDecoration(
                    labelText: S.of(context).memoOptional,
                    hintText: S.of(context).enterMemo,
                  ),
                  maxLines: 2,
                  textInputAction: TextInputAction.done,
                ),
              ),
              const SizedBox(height: 20),
              // 폴더 선택
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Text(
                  S.of(context).folder,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                    color: Color(0xFF8E8E93),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              SizedBox(
                height: 40,
                child: ListView.builder(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  itemCount: folders.length + 1,
                  itemBuilder: (context, index) {
                    if (index == folders.length) {
                      return _buildAddFolderChip();
                    }
                    return _buildFolderChip(folders[index]);
                  },
                ),
              ),
              const SizedBox(height: 24),
              // 무료 제한 임박 안내 (탭 → 페이월)
              if (ref.watch(linkLimitProvider).isNearLimit)
                Padding(
                  padding: const EdgeInsets.only(left: 20, right: 20, bottom: 8),
                  child: GestureDetector(
                    onTap: () {
                      final limit = ref.read(linkLimitProvider);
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
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(
                          CupertinoIcons.exclamationmark_circle,
                          size: 14,
                          color: Color(0xFFFF9500),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          S.of(context).linkUsage(
                                ref.watch(linkLimitProvider).count,
                                ref.watch(linkLimitProvider).limit,
                              ),
                          style: const TextStyle(
                            fontSize: 13,
                            color: Color(0xFFFF9500),
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              // 저장 버튼
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: ElevatedButton(
                    onPressed: _isLoading ? null : _saveLink,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: isDark
                          ? const Color(0xFF0091FF)
                          : const Color(0xFF0088FF),
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: _isLoading
                        ? const CupertinoActivityIndicator(color: Colors.white)
                        : Text(
                            S.of(context).save,
                            style: const TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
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
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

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
        padding: const EdgeInsets.symmetric(horizontal: 14),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isDark
                ? Colors.white.withOpacity(0.25)
                : Colors.black.withOpacity(0.18),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              CupertinoIcons.plus,
              color: isDark ? Colors.white70 : Colors.black54,
              size: 15,
            ),
            const SizedBox(width: 5),
            Text(
              S.of(context).addFolder,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w500,
                color: isDark ? Colors.white70 : Colors.black54,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFolderChip(Folder folder) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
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
        padding: const EdgeInsets.symmetric(horizontal: 14),
        decoration: BoxDecoration(
          color: isSelected
              ? folderColor.withOpacity(isDark ? 0.28 : 0.14)
              : (isDark
                  ? Colors.white.withOpacity(0.08)
                  : Colors.white.withOpacity(0.75)),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelected ? folderColor : Colors.transparent,
            width: 1.5,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              FolderIcons.getIcon(folder.iconName),
              color: isSelected
                  ? folderColor
                  : theme.colorScheme.onSurface.withOpacity(0.55),
              size: 15,
            ),
            const SizedBox(width: 5),
            Text(
              folderDisplayName(folder, context),
              style: TextStyle(
                fontSize: 14,
                fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
                color: isSelected
                    ? folderColor
                    : theme.colorScheme.onSurface.withOpacity(0.75),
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
