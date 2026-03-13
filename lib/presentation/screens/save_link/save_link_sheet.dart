import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../data/models/folder.dart';
import '../../../l10n/app_localizations.dart';
import '../../providers/link_provider.dart';
import '../../providers/folder_provider.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/utils/folder_utils.dart';
import '../folders/add_folder_sheet.dart';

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

    return Container(
      decoration: BoxDecoration(
        color: theme.scaffoldBackgroundColor,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
      ),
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
              // 타이틀
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                child: Row(
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: theme.colorScheme.primary.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Icon(
                        Icons.add_link,
                        color: theme.colorScheme.primary,
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Text(
                      S.of(context).saveLink,
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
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
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const SizedBox(height: 8),
              SizedBox(
                height: 80,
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
              // 저장 버튼
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: ElevatedButton(
                  onPressed: _isLoading ? null : _saveLink,
                  child: _isLoading
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : Text(S.of(context).save),
                ),
              ),
              const SizedBox(height: 16),
            ],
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
        width: 80,
        margin: const EdgeInsets.symmetric(horizontal: 4),
        decoration: BoxDecoration(
          color: theme.colorScheme.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: theme.colorScheme.outline.withOpacity(0.2),
            style: BorderStyle.solid,
          ),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              CupertinoIcons.plus,
              color: isDark ? Colors.white70 : Colors.black54,
              size: 24,
            ),
            const SizedBox(height: 4),
            Text(
              S.of(context).addFolder,
              style: theme.textTheme.bodySmall?.copyWith(
                color: isDark ? Colors.white70 : Colors.black54,
                fontSize: 11,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFolderChip(Folder folder) {
    final theme = Theme.of(context);
    final isSelected = folder.id == _selectedFolderId;
    final folderColor = Color(folder.colorValue);

    return GestureDetector(
      onTap: () => setState(() => _selectedFolderId = folder.id),
      child: Container(
        width: 80,
        margin: const EdgeInsets.symmetric(horizontal: 4),
        decoration: BoxDecoration(
          color: isSelected
              ? folderColor.withOpacity(0.15)
              : theme.colorScheme.surface,
          borderRadius: BorderRadius.circular(12),
          border: isSelected
              ? Border.all(color: folderColor, width: 2)
              : Border.all(color: theme.colorScheme.outline.withOpacity(0.2)),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              FolderIcons.getIcon(folder.iconName),
              color: isSelected ? folderColor : theme.colorScheme.onSurface.withOpacity(0.6),
              size: 24,
            ),
            const SizedBox(height: 4),
            Text(
              folderDisplayName(folder, context),
              style: theme.textTheme.bodySmall?.copyWith(
                color: isSelected ? folderColor : theme.colorScheme.onSurface.withOpacity(0.8),
                fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _saveLink() async {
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

    setState(() => _isLoading = true);

    try {
      await ref.read(linksProvider.notifier).addLink(
        url: normalizedUrl,
        folderId: _selectedFolderId,
        memo: _memoController.text.trim().isEmpty ? null : _memoController.text.trim(),
      );

      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(S.of(context).linkSaved),
            behavior: SnackBarBehavior.floating,
          ),
        );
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
