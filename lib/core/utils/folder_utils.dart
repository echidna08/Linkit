import 'package:flutter/widgets.dart';
import '../../data/models/folder.dart';
import '../../l10n/app_localizations.dart';
import '../constants/app_constants.dart';

String folderDisplayName(Folder folder, BuildContext context) {
  if (folder.id == AppConstants.defaultFolderId) {
    return S.of(context).defaultFolderDisplayName;
  }
  return folder.name;
}
