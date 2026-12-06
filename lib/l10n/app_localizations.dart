import 'package:flutter/material.dart';

class S {
  final Locale locale;
  S(this.locale);

  static S of(BuildContext context) {
    return Localizations.of<S>(context, S)!;
  }

  static const LocalizationsDelegate<S> delegate = _SDelegate();

  static const List<Locale> supportedLocales = [
    Locale('ko'),
    Locale('en'),
  ];

  bool get _isEn => locale.languageCode == 'en';

  // ── Language ──
  String get language => _isEn ? 'Language' : '언어';
  String get systemDefault => _isEn ? 'System Default' : '시스템 기본값';
  String get korean => _isEn ? '한국어' : '한국어';
  String get english => _isEn ? 'English' : 'English';

  // ── Common ──
  String get settings => _isEn ? 'Settings' : '설정';
  String get delete => _isEn ? 'Delete' : '삭제';
  String get cancel => _isEn ? 'Cancel' : '취소';
  String get edit => _isEn ? 'Edit' : '수정';
  String get add => _isEn ? 'Add' : '추가';
  String get save => _isEn ? 'Save' : '저장';
  String get links => _isEn ? 'Links' : '링크';
  String get images => _isEn ? 'Images' : '이미지';
  String get folder => _isEn ? 'Folder' : '폴더';
  String get folders => _isEn ? 'Folders' : '폴더';
  String get allTab => _isEn ? 'All' : '전체';
  String get recentlySaved => _isEn ? 'RECENTLY SAVED' : '최근 저장';
  String get foldersLabel => _isEn ? 'FOLDERS' : '폴더';
  String homeSummary(int links, int folders) => _isEn
      ? '$links links in $folders folders'
      : '링크 $links개 · 폴더 $folders개';
  String allSummary(int links, int images) => _isEn
      ? '$links links · $images images'
      : '링크 $links개 · 이미지 $images개';
  String get customOrder => _isEn ? 'Custom' : '직접 정렬';
  String get undo => _isEn ? 'Undo' : '실행 취소';
  String get color => _isEn ? 'Color' : '색상';
  String get icon => _isEn ? 'Icon' : '아이콘';
  String get version => _isEn ? 'Version' : '버전';

  // ── Time / Date ──
  String minutesAgo(int n) => _isEn ? '${n}m ago' : '$n분 전';
  String hoursAgo(int n) => _isEn ? '${n}h ago' : '$n시간 전';
  String get yesterday => _isEn ? 'Yesterday' : '어제';
  String daysAgo(int n) => _isEn ? '${n}d ago' : '$n일 전';
  String get am => _isEn ? 'AM' : '오전';
  String get pm => _isEn ? 'PM' : '오후';

  // ── All Screen ──
  String get searchLinks => _isEn ? 'Search links...' : '링크 검색...';
  String get noSavedLinks => _isEn ? 'No saved links' : '저장된 링크가 없습니다';
  String get noSavedLinksSubtitle => _isEn
      ? 'Share links from other apps\nor tap + to add one'
      : '다른 앱에서 링크를 공유하거나\n버튼을 눌러 링크를 추가하세요';
  String get noImageLinks => _isEn ? 'No image links' : '이미지가 있는 링크가 없습니다';
  String get noImageLinksSubtitle => _isEn
      ? 'Links with thumbnails will appear here'
      : '썸네일이 있는 링크가 여기에 표시됩니다';

  // ── Home Screen ──
  String nFolders(int n) => _isEn ? '$n folders' : '$n개의 폴더';
  String get alphabetical => _isEn ? 'A-Z' : '가나다순';
  String get custom => _isEn ? 'Custom' : '사용자 지정';
  String get addFolder => _isEn ? 'Add Folder' : '폴더 추가';
  String get noLinks => _isEn ? 'No links' : '링크가 없습니다';
  String get noLinksSubtitle =>
      _isEn ? 'Try adding links to this folder' : '이 폴더에 링크를 추가해보세요';
  String nLinks(int n) => _isEn ? '$n links' : '$n개의 링크';
  String get deleteFolder => _isEn ? 'Delete Folder' : '폴더 삭제';
  String deleteFolderConfirm(int n) => _isEn
      ? 'Deleting this folder will also delete $n links. Are you sure?'
      : '이 폴더를 삭제하면 $n개의 링크도 함께 삭제됩니다.\n정말 삭제하시겠습니까?';
  String get deleteFolderConfirmEmpty =>
      _isEn ? 'Delete this folder?' : '이 폴더를 삭제하시겠습니까?';
  String get folderDeleted => _isEn ? 'Folder deleted' : '폴더가 삭제되었습니다';

  // ── Link Context Menu ──
  String get copyUrl => _isEn ? 'Copy URL' : 'URL 복사';
  String get urlCopied => _isEn ? 'URL copied' : 'URL이 복사되었습니다';
  String get share => _isEn ? 'Share' : '공유하기';
  String get moveToFolder => _isEn ? 'Move to Folder' : '폴더 이동';
  String get setReminder => _isEn ? 'Set Reminder' : '리마인더 설정';
  String get changeReminder => _isEn ? 'Change Reminder' : '리마인더 변경';
  String get cancelReminder => _isEn ? 'Cancel Reminder' : '리마인더 취소';
  String get linkDeleted => _isEn ? 'Link deleted' : '링크가 삭제되었습니다';
  String get selectFolder => _isEn ? 'Select Folder' : '폴더 선택';
  String get reminder => _isEn ? 'Reminder' : '리마인더 설정';
  String inMinutes(int n) => _isEn ? 'In $n min' : '$n분 후';
  String get inOneHour => _isEn ? 'In 1 hour' : '1시간 후';
  String get tonight8pm => _isEn ? 'Tonight 8 PM' : '오늘 저녁 8시';
  String get tomorrowMorning => _isEn ? 'Tomorrow 9 AM' : '내일 오전 9시';
  String get customTime => _isEn ? 'Custom' : '직접 설정';
  String get cannotSelectPast =>
      _isEn ? 'Cannot select a past time' : '과거 시간은 선택할 수 없습니다';
  String get tomorrow => _isEn ? 'Tomorrow' : '내일';

  // ── Save Link Sheet ──
  String get saveLink => _isEn ? 'Save Link' : '링크 저장';
  String get enterUrl => _isEn ? 'Please enter a URL' : 'URL을 입력해주세요';
  String get invalidUrl => _isEn ? 'Invalid URL format' : '올바른 URL 형식이 아닙니다';
  String get memoOptional => _isEn ? 'Memo (optional)' : '메모 (선택)';
  String get enterMemo => _isEn ? 'Enter a memo' : '메모를 입력하세요';
  String get linkSaved => _isEn ? 'Link saved' : '링크가 저장되었습니다';
  String get linkSaveFailed => _isEn ? 'Failed to save link' : '링크 저장에 실패했습니다';

  // ── Add Folder Sheet ──
  String get newFolder => _isEn ? 'New Folder' : '새 폴더';
  String get editFolder => _isEn ? 'Edit Folder' : '폴더 수정';
  String get folderName => _isEn ? 'Folder Name' : '폴더 이름';
  String get enterFolderName =>
      _isEn ? 'Enter folder name' : '폴더 이름을 입력하세요';
  String get folderUpdated => _isEn ? 'Folder updated' : '폴더가 수정되었습니다';
  String get folderAdded => _isEn ? 'Folder added' : '폴더가 추가되었습니다';

  // ── Settings Screen ──
  String get darkMode => _isEn ? 'Dark Mode' : '다크 모드';
  String get marketingNotifications =>
      _isEn ? 'Marketing Notifications' : '마케팅 정보 수신';
  String get openInExternalBrowser =>
      _isEn ? 'Open in External Browser' : '외부 브라우저에서 열기';
  String get pushNotificationSettings =>
      _isEn ? 'Push Notification Settings' : '푸시 알림 설정';
  String get exportData => _isEn ? 'Export Data' : '데이터 내보내기';
  String get announcements => _isEn ? 'Announcements' : '공지사항';
  String get contactUs => _isEn ? 'Contact Us' : '문의하기';
  String get openSourceLicenses =>
      _isEn ? 'Open Source Licenses' : '오픈소스 라이선스';
  String get guest => _isEn ? 'Guest' : '게스트';
  String get profileAndAccount =>
      _isEn ? 'Profile & Account' : '프로필 및 계정';
  String get savedLinks => _isEn ? 'Saved Links' : '저장된 링크';
  String get exportFailed => _isEn ? 'Export failed' : '내보내기에 실패했습니다';
  String get display => _isEn ? 'Display' : '화면';
  String get appInfo => _isEn ? 'App Info' : '앱 이용 정보';
  String get support => _isEn ? 'Support' : '고객지원';

  // ── Settings - About Sheet ──
  String get aboutGreeting =>
      _isEn ? 'Hello,\nI\'m the Linkdrop developer' : '안녕하세요,\nLinkdrop 개발자입니다';
  String get aboutBody => _isEn
      ? 'Thank you for using Linkdrop.\n\n'
          'This app was designed to help you neatly organize '
          'links and images shared from various apps in one place.\n\n'
          'I\'m always working to make the app better, '
          'so feel free to reach out with any feedback or ideas!'
      : 'Linkdrop을 사용해 주셔서 감사합니다.\n\n'
          '이 앱은 여러분이 다양한 앱에서 공유하는 '
          '링크와 이미지를 한 곳에 깔끔하게 정리할 수 있도록 만들었습니다.\n\n'
          '더 나은 앱을 만들기 위해 항상 노력하고 있으니, '
          '피드백이나 아이디어가 있으시면 언제든 연락해 주세요!';
  String get likeApp =>
      _isEn ? 'Enjoying Linkdrop?' : 'Linkdrop이 마음에 드시나요?';
  String get leaveReview => _isEn
      ? 'Leave a review on the App Store.\nIt helps the app grow!'
      : 'App Store에 리뷰를 남겨주세요.\n앱 발전에 큰 힘이 됩니다!';
  String get writeReview => _isEn ? 'Write a Review' : '리뷰 남기기';
  String get haveIdeas =>
      _isEn ? 'Have ideas or issues?' : '아이디어나 문제가 있으신가요?';
  String get sendEmailSubtitle => _isEn
      ? 'We\'d love to hear from you.\nReach out by email!'
      : '당신의 의견을 듣고 싶습니다.\n간편히 이메일로 연락 주세요!';
  String get sendEmail => _isEn ? 'Send Email' : '이메일 보내기';
  String get privacyPolicy => _isEn ? 'Privacy Policy' : '개인정보 보호정책';
  String get close => _isEn ? 'Close' : '닫기';
  String get termsOfService => _isEn ? 'Terms of Service' : '이용약관';

  // ── Notification Settings ──
  String get enableNotifications => _isEn ? 'Enable Notifications' : '알림 활성화';
  String get enableNotificationsSubtitle =>
      _isEn ? 'Enable to receive notifications' : '알림을 받으려면 활성화하세요';
  String get notificationTypes => _isEn ? 'Notification Types' : '알림 유형';
  String get unreadLinkReminder =>
      _isEn ? 'Unread Link Reminders' : '읽지 않은 링크 리마인더';
  String get unreadLinkReminderSubtitle => _isEn
      ? 'We\'ll remind you about unread links'
      : '저장 후 읽지 않은 링크를 알려드려요';
  String get appUpdates => _isEn ? 'App Updates' : '앱 업데이트 소식';
  String get appUpdatesSubtitle => _isEn
      ? 'Get notified about new features'
      : '새로운 기능과 개선 사항을 알려드려요';
  String get goToSystemSettings =>
      _isEn ? 'Go to System Settings' : '시스템 알림 설정으로 이동';
  String get notificationGuide => _isEn
      ? 'If notifications aren\'t working, check that Linkdrop has notification permission in system settings.'
      : '알림이 오지 않는 경우, 시스템 설정에서 Linkdrop의 알림 권한이 허용되어 있는지 확인해 주세요.';

  // ── Image Viewer ──
  String get cannotLoadImage =>
      _isEn ? 'Cannot load image' : '이미지를 불러올 수 없습니다';
  String get photoSaved =>
      _isEn ? 'Photo saved to album' : '사진이 앨범에 저장되었습니다';
  String get duplicateLink =>
      _isEn ? 'This link is already saved' : '이미 저장된 링크입니다';
  String get importBookmarks =>
      _isEn ? 'Import Browser Bookmarks' : '브라우저 북마크 가져오기';
  String get importBookmarksDesc => _isEn
      ? 'Safari/Chrome bookmarks (HTML) or Pocket (CSV)'
      : 'Safari/Chrome 북마크(HTML) 또는 Pocket(CSV)';
  String nLinksImported(int n) =>
      _isEn ? '$n links imported' : '$n개의 링크를 가져왔습니다';
  String get nothingToImport =>
      _isEn ? 'No new links to import' : '가져올 새 링크가 없습니다';
  String get checkDeadLinks =>
      _isEn ? 'Find Broken Links' : '깨진 링크 검사';
  String checkingLinks(int done, int total) =>
      _isEn ? 'Checking $done of $total...' : '$total개 중 $done개 확인 중...';
  String get noDeadLinks =>
      _isEn ? 'All links are working' : '모든 링크가 정상입니다';
  String nDeadLinksFound(int n) =>
      _isEn ? '$n broken links found' : '깨진 링크 $n개 발견';
  String get deleteAll => _isEn ? 'Delete All' : '모두 삭제';
  String get proFeatureDeadLinkCheck =>
      _isEn ? 'Broken link detection' : '깨진 링크 검사';
  String get proFeatureBackup =>
      _isEn ? 'iCloud auto backup' : 'iCloud 자동 백업';
  String get icloudBackup =>
      _isEn ? 'iCloud Auto Backup' : 'iCloud 자동 백업';
  String get icloudRestore =>
      _isEn ? 'Restore from iCloud' : 'iCloud에서 복원';
  String get backupDone =>
      _isEn ? 'Backed up to iCloud' : 'iCloud에 백업되었습니다';
  String get backupFailed => _isEn
      ? 'Backup failed. Check iCloud settings.'
      : '백업에 실패했습니다. iCloud 설정을 확인해주세요.';
  String get noBackupFound =>
      _isEn ? 'No iCloud backup found' : 'iCloud 백업을 찾을 수 없습니다';
  String get imageSaveFailed =>
      _isEn ? 'Failed to save image' : '이미지 저장에 실패했습니다';

  // ── Connectivity ──
  String get noInternet =>
      _isEn ? 'No internet connection' : '인터넷에 연결되어 있지 않습니다';

  // ── Notification Service ──
  String get linkReminderTitle => _isEn ? 'Link Reminder' : '링크 리마인더';
  String get linkReminderChannel => _isEn ? 'Link Reminders' : '링크 리마인더';
  String get linkReminderChannelDesc => _isEn
      ? 'Reminder notifications for saved links'
      : '저장한 링크의 리마인더 알림';

  // ── Export / Import ──
  String get exportSubject => _isEn ? 'Linkdrop Data Export' : 'Linkdrop 데이터 내보내기';
  String get importData => _isEn ? 'Import Data' : '데이터 가져오기';
  String get exportSuccess => _isEn ? 'Data exported' : '데이터를 내보냈습니다';
  String importConfirm(int folders, int links, int tags) => _isEn
      ? 'Import $folders folders, $links links${tags > 0 ? ', $tags tags' : ''}?'
      : '$folders개 폴더, $links개 링크${tags > 0 ? ', $tags개 태그' : ''}를 가져올까요?';
  String get importSuccess => _isEn ? 'Data imported successfully' : '데이터를 가져왔습니다';
  String get importFailed => _isEn ? 'Import failed' : '가져오기에 실패했습니다';
  String get invalidFileFormat =>
      _isEn ? 'Invalid file format' : '올바르지 않은 파일 형식입니다';
  String get completed => _isEn ? 'Done' : '완료';
  String get confirm => _isEn ? 'Confirm' : '확인';

  // ── Sort ──
  String get sortNewest => _isEn ? 'Newest' : '최신순';
  String get sortOldest => _isEn ? 'Oldest' : '오래된순';
  String get sortByName => _isEn ? 'By Name' : '이름순';

  // ── Favorite ──
  String get addToFavorites => _isEn ? 'Add to Favorites' : '즐겨찾기 추가';
  String get removeFromFavorites =>
      _isEn ? 'Remove from Favorites' : '즐겨찾기 해제';

  // ── Add Link ──
  String get addLink => _isEn ? 'Add Link' : '링크 추가';

  // ── Onboarding ──
  String get onboardingTitle1 => _isEn ? 'Save links instantly' : '링크를 바로 저장하세요';
  String get onboardingBody1 => _isEn
      ? 'Tap Share in any app\nto save links to Linkdrop'
      : '다른 앱에서 공유하기를 눌러\nLinkdrop에 링크를 저장하세요';
  String get onboardingTitle2 => _isEn ? 'Organize with folders' : '폴더로 깔끔하게 정리';
  String get onboardingBody2 => _isEn
      ? 'Create folders and sort\nyour links the way you want'
      : '폴더를 만들어 원하는 대로\n링크를 분류하세요';
  String get onboardingTitle3 => _isEn ? 'Never forget a link' : '나중에 볼 링크, 잊지 마세요';
  String get onboardingBody3 => _isEn
      ? 'Set a reminder for later —\n1 hour, tonight, or tomorrow.\nWe\'ll notify you at the right time'
      : '1시간 후, 오늘 저녁, 내일 아침\n원하는 시간에 알림을 받아보세요.\n저장만 하고 잊어버리는 일은 이제 없어요';
  String get getStarted => _isEn ? 'Get Started' : '시작하기';
  String get next => _isEn ? 'Next' : '다음';
  String get skip => _isEn ? 'Skip' : '건너뛰기';

  // ── Premium ──
  String get upgradeToPro => _isEn ? 'Upgrade to Pro' : 'Pro로 업그레이드';
  String get proSubtitle => _isEn
      ? 'Save without limits, organize faster.'
      : '제한 없이 저장하고, 더 빠르게 정리하세요.';
  String get proFeatureUnlimitedLinks =>
      _isEn ? 'Unlimited saved links' : '무제한 링크 저장';
  String get proFeatureMultiSelect =>
      _isEn ? 'Multi-select (batch delete/move)' : '다중 선택 (일괄 삭제/이동)';
  String get proFeatureTags => _isEn ? 'Tags & Labels' : '태그 및 라벨';
  String get restorePurchase =>
      _isEn ? 'Restore Purchases' : '구매 복원';
  String get annualPlan => _isEn ? 'Annual' : '연간';
  String get lifetimePlan => _isEn ? 'Lifetime' : '평생 이용권';
  String get bestValue => _isEn ? 'Best value' : '최고 가성비';
  String get payOnceForever =>
      _isEn ? 'Pay once, yours forever' : '한 번 결제로 평생 사용';
  String get perYearSuffix => _isEn ? '/year' : '/년';
  String get continueLabel => _isEn ? 'Continue' : '계속하기';
  String get pro => _isEn ? 'Pro' : 'Pro';
  String get purchaseSuccess =>
      _isEn ? 'You\'re Pro now!' : 'Pro가 되신 것을 환영해요!';
  String get purchaseError => _isEn
      ? 'Purchase failed. Please try again.'
      : '결제에 실패했습니다. 다시 시도해주세요.';
  String get restoreSuccess =>
      _isEn ? 'Purchases restored' : '구매 내역이 복원되었습니다';
  String get restoreNoneFound =>
      _isEn ? 'No previous purchases found' : '복원할 구매 내역이 없습니다';
  String get restoreError => _isEn
      ? 'Restore failed. Please try again.'
      : '복원에 실패했습니다. 다시 시도해주세요.';
  String get manageSubscription =>
      _isEn ? 'Manage Subscription' : '구독 관리';
  String get purchases => _isEn ? 'Purchases' : '구매';
  String get annualDisclosure => _isEn
      ? 'Auto-renews yearly. Charged to your Apple ID; cancel anytime in Settings at least 24h before renewal.'
      : '연 단위 자동 갱신 구독입니다. Apple ID로 청구되며, 갱신 24시간 전까지 설정에서 언제든 해지할 수 있습니다.';
  String get lifetimeDisclosure => _isEn
      ? 'One-time purchase. No subscription.'
      : '1회 결제 상품입니다. 구독이 아닙니다.';
  String get termsOfUse => _isEn ? 'Terms of Use' : '이용약관';
  String get couldNotLoadPrices => _isEn
      ? 'Couldn\'t load prices. Check your connection.'
      : '가격 정보를 불러오지 못했습니다. 연결을 확인해주세요.';
  String get retry => _isEn ? 'Retry' : '다시 시도';
  String get premiumFeature =>
      _isEn ? 'This is a Pro feature' : '프로 전용 기능입니다';
  String get upgradeToPremium =>
      _isEn ? 'Upgrade to Pro' : 'Pro 업그레이드';
  String linkLimitReachedMessage(int max) => _isEn
      ? 'You\'ve used all $max free links. Upgrade for unlimited saves.'
      : '무료 링크 $max개를 모두 사용했어요. 업그레이드하고 무제한으로 저장하세요.';
  String linkUsage(int n, int max) =>
      _isEn ? '$n of $max free links used' : '무료 링크 $n/$max개 사용 중';

  // ── Multi-select ──
  String get select => _isEn ? 'Select' : '선택';
  String get selectAll => _isEn ? 'Select All' : '전체 선택';
  String get deselectAll => _isEn ? 'Deselect All' : '선택 해제';
  String nSelected(int n) => _isEn ? '$n selected' : '$n개 선택됨';
  String get moveSelected => _isEn ? 'Move' : '이동';
  String get deleteSelected => _isEn ? 'Delete' : '삭제';
  String nLinksDeleted(int n) =>
      _isEn ? '$n links deleted' : '$n개의 링크가 삭제되었습니다';
  String nLinksMoved(int n, String folder) =>
      _isEn ? '$n links moved to $folder' : '$n개의 링크가 $folder(으)로 이동했습니다';

  // ── Tags ──
  String get tags => _isEn ? 'Tags' : '태그';
  String get addTag => _isEn ? 'Add Tag' : '태그 추가';
  String get editTags => _isEn ? 'Edit Tags' : '태그 편집';
  String get tagName => _isEn ? 'Tag Name' : '태그 이름';
  String get enterTagName => _isEn ? 'Enter tag name' : '태그 이름을 입력하세요';
  String get noTags => _isEn ? 'No tags yet' : '아직 태그가 없습니다';
  String get manageTags => _isEn ? 'Manage Tags' : '태그 관리';

  // ── Folder Reorder ──
  String get reorderFolders => _isEn ? 'Reorder Folders' : '폴더 순서 변경';
  String get folderOrderSaved =>
      _isEn ? 'Folder order saved' : '폴더 순서가 저장되었습니다';
  String get done => _isEn ? 'Done' : '완료';
  String get dragToReorder =>
      _isEn ? 'Drag to reorder' : '드래그하여 순서를 변경하세요';

  // ── Folder Picker ──
  String movedToFolder(String name) =>
      _isEn ? 'Moved to $name' : '$name(으)로 이동했습니다';

  // ── Reminder ──
  String get reminderCancelled =>
      _isEn ? 'Reminder cancelled' : '리마인더가 취소되었습니다';
  String reminderSet(String time) =>
      _isEn ? 'Reminder set ($time)' : '리마인더가 설정되었습니다 ($time)';

  // ── Misc ──
  String get comingSoon => _isEn ? 'Coming soon' : '준비 중입니다';
  String get urlLabel => _isEn ? 'URL' : 'URL';
  String get urlHint => 'https://example.com';
  String get defaultFolderDisplayName =>
      _isEn ? 'Uncategorized' : '미분류';
  String get feedbackSubject =>
      _isEn ? 'Linkdrop Feedback' : 'Linkdrop 피드백';
  String get inquirySubject =>
      _isEn ? 'Linkdrop Inquiry' : 'Linkdrop 문의';
  String get cannotOpenUrl =>
      _isEn ? 'Cannot open this URL' : '이 URL을 열 수 없습니다';
}

class _SDelegate extends LocalizationsDelegate<S> {
  const _SDelegate();

  @override
  bool isSupported(Locale locale) =>
      ['ko', 'en'].contains(locale.languageCode);

  @override
  Future<S> load(Locale locale) async => S(locale);

  @override
  bool shouldReload(covariant LocalizationsDelegate<S> old) => false;
}
