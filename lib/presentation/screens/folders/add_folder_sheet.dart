import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../data/models/folder.dart';
import '../../../l10n/app_localizations.dart';
import '../../providers/folder_provider.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/theme/app_colors.dart';
import '../../widgets/ink_widgets.dart';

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
    final c = AppInk.of(context);
    final bottomPadding = MediaQuery.of(context).viewInsets.bottom;

    return Container(
      decoration: BoxDecoration(
        color: theme.scaffoldBackgroundColor,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
      ),
      padding: EdgeInsets.only(bottom: bottomPadding),
      child: SafeArea(
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // 핸들
              const Center(child: SheetGrabber()),
              Padding(
                padding: const EdgeInsets.fromLTRB(kGutter, 8, kGutter, 0),
                child: Text(
                  _isEditing ? S.of(context).editFolder : S.of(context).newFolder,
                  style: InkType.display(c.ink).copyWith(fontSize: 28),
                ),
              ),
              const SizedBox(height: 16),
              // 이름: 목록에 보일 모습 그대로 (아이콘 + 큰 글씨)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: kGutter),
                child: Row(
                  children: [
                    Icon(
                      FolderIcons.getIcon(_selectedIcon),
                      color: FolderColors.colors[_selectedColorIndex],
                      size: 22,
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: TextField(
                        controller: _nameController,
                        style: InkType.headline(c.ink),
                        cursorColor: c.accent,
                        decoration: InputDecoration(
                          hintText: S.of(context).enterFolderName,
                          hintStyle: InkType.headline(c.ink3)
                              .copyWith(fontWeight: FontWeight.w400),
                        ),
                        textCapitalization: TextCapitalization.sentences,
                        onChanged: (_) => setState(() {}),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 28),
              // 색상 선택
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: kGutter),
                child: Text(S.of(context).color, style: InkType.label(c.ink3)),
              ),
              const SizedBox(height: 8),
              SizedBox(
                height: 44,
                child: ListView.builder(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: kGutter - 8),
                  itemCount: FolderColors.colors.length,
                  itemBuilder: (context, index) {
                    final color = FolderColors.colors[index];
                    final isSelected = index == _selectedColorIndex;
                    return GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () => setState(() => _selectedColorIndex = index),
                      child: SizedBox(
                        width: 44,
                        height: 44,
                        child: Center(
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 150),
                            width: 30,
                            height: 30,
                            padding: const EdgeInsets.all(3),
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: isSelected ? c.ink : Colors.transparent,
                                width: 1.5,
                              ),
                            ),
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                color: color,
                                shape: BoxShape.circle,
                              ),
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: 20),
              // 아이콘 선택
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: kGutter),
                child: Text(S.of(context).icon, style: InkType.label(c.ink3)),
              ),
              const SizedBox(height: 8),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: kGutter - 10),
                child: Wrap(
                  children: FolderIcons.icons.entries.map((entry) {
                    final isSelected = entry.key == _selectedIcon;
                    return GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () => setState(() => _selectedIcon = entry.key),
                      child: SizedBox(
                        width: 46,
                        height: 46,
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              entry.value,
                              color: isSelected ? c.ink : c.ink3,
                              size: 22,
                            ),
                            const SizedBox(height: 5),
                            Container(
                              width: 16,
                              height: 2,
                              color: isSelected ? c.accent : Colors.transparent,
                            ),
                          ],
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ),
              const SizedBox(height: 28),
              // 저장 버튼
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: kGutter),
                child: SizedBox(
                  height: 54,
                  child: ElevatedButton(
                    onPressed: _nameController.text.trim().isEmpty || _isLoading
                        ? null
                        : _saveFolder,
                    child: _isLoading
                        ? CupertinoActivityIndicator(color: c.paper)
                        : Text(_isEditing ? S.of(context).edit : S.of(context).add),
                  ),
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
