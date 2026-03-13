import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../data/models/folder.dart';
import '../../../l10n/app_localizations.dart';
import '../../providers/folder_provider.dart';
import '../../../core/constants/app_constants.dart';

class AddFolderSheet extends ConsumerStatefulWidget {
  final Folder? folder;

  const AddFolderSheet({super.key, this.folder});

  @override
  ConsumerState<AddFolderSheet> createState() => _AddFolderSheetState();
}

class _AddFolderSheetState extends ConsumerState<AddFolderSheet> {
  late final TextEditingController _nameController;
  late int _selectedColorIndex;
  late String _selectedIcon;
  bool _isLoading = false;

  bool get _isEditing => widget.folder != null;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.folder?.name ?? '');
    _selectedColorIndex = widget.folder != null
        ? FolderColors.colors.indexWhere((c) => c.value == widget.folder!.colorValue)
        : 0;
    if (_selectedColorIndex < 0) _selectedColorIndex = 0;
    _selectedIcon = widget.folder?.iconName ?? 'folder';
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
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
                child: Text(
                  _isEditing ? S.of(context).editFolder : S.of(context).newFolder,
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const SizedBox(height: 16),
              // 미리보기
              Center(
                child: Container(
                  width: 80,
                  height: 80,
                  decoration: BoxDecoration(
                    color: FolderColors.colors[_selectedColorIndex].withOpacity(0.15),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Icon(
                    FolderIcons.getIcon(_selectedIcon),
                    color: FolderColors.colors[_selectedColorIndex],
                    size: 40,
                  ),
                ),
              ),
              const SizedBox(height: 24),
              // 이름 입력
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: TextField(
                  controller: _nameController,
                  decoration: InputDecoration(
                    labelText: S.of(context).folderName,
                    hintText: S.of(context).enterFolderName,
                  ),
                  textCapitalization: TextCapitalization.sentences,
                  onChanged: (_) => setState(() {}),
                ),
              ),
              const SizedBox(height: 24),
              // 색상 선택
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Text(
                  S.of(context).color,
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              SizedBox(
                height: 48,
                child: ListView.builder(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  itemCount: FolderColors.colors.length,
                  itemBuilder: (context, index) {
                    final color = FolderColors.colors[index];
                    final isSelected = index == _selectedColorIndex;
                    return GestureDetector(
                      onTap: () => setState(() => _selectedColorIndex = index),
                      child: Container(
                        width: 48,
                        height: 48,
                        margin: const EdgeInsets.symmetric(horizontal: 4),
                        decoration: BoxDecoration(
                          color: color,
                          borderRadius: BorderRadius.circular(12),
                          border: isSelected
                              ? Border.all(color: Colors.white, width: 3)
                              : null,
                          boxShadow: isSelected
                              ? [BoxShadow(color: color.withOpacity(0.5), blurRadius: 8)]
                              : null,
                        ),
                        child: isSelected
                            ? const Icon(Icons.check, color: Colors.white, size: 24)
                            : null,
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: 24),
              // 아이콘 선택
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Text(
                  S.of(context).icon,
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: FolderIcons.icons.entries.map((entry) {
                    final isSelected = entry.key == _selectedIcon;
                    return GestureDetector(
                      onTap: () => setState(() => _selectedIcon = entry.key),
                      child: Container(
                        width: 48,
                        height: 48,
                        decoration: BoxDecoration(
                          color: isSelected
                              ? FolderColors.colors[_selectedColorIndex].withOpacity(0.15)
                              : theme.colorScheme.surface,
                          borderRadius: BorderRadius.circular(12),
                          border: isSelected
                              ? Border.all(
                                  color: FolderColors.colors[_selectedColorIndex],
                                  width: 2,
                                )
                              : null,
                        ),
                        child: Icon(
                          entry.value,
                          color: isSelected
                              ? FolderColors.colors[_selectedColorIndex]
                              : theme.colorScheme.onSurface.withOpacity(0.6),
                          size: 24,
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ),
              const SizedBox(height: 32),
              // 저장 버튼
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: ElevatedButton(
                  onPressed: _nameController.text.trim().isEmpty || _isLoading
                      ? null
                      : _saveFolder,
                  child: _isLoading
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : Text(_isEditing ? S.of(context).edit : S.of(context).add),
                ),
              ),
              const SizedBox(height: 16),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _saveFolder() async {
    setState(() => _isLoading = true);

    try {
      if (_isEditing) {
        final updatedFolder = widget.folder!.copyWith(
          name: _nameController.text.trim(),
          iconName: _selectedIcon,
          colorValue: FolderColors.colors[_selectedColorIndex].value,
        );
        await ref.read(foldersProvider.notifier).updateFolder(updatedFolder);
      } else {
        await ref.read(foldersProvider.notifier).addFolder(
          name: _nameController.text.trim(),
          iconName: _selectedIcon,
          colorValue: FolderColors.colors[_selectedColorIndex].value,
        );
      }

      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(_isEditing ? S.of(context).folderUpdated : S.of(context).folderAdded),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }
}
