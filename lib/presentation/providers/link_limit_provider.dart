import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/constants/app_constants.dart';
import 'link_provider.dart';
import 'premium_provider.dart';

/// 무료 티어 링크 저장 제한의 단일 진실 공급원.
/// 모든 게이트(저장 시트, 공유 인텐트, 사용량 표시)는 이 provider를 참조한다.
///
/// 정책:
/// - 프리미엄은 무제한.
/// - 제한 초과 상태여도 기존 링크의 읽기/수정/삭제는 항상 가능 — '추가'만 게이트.
/// - 가져오기(import)는 본인 데이터 복원이므로 차단하지 않는다.
class LinkLimitState {
  final int count;
  final int limit;
  final bool isPremium;

  const LinkLimitState({
    required this.count,
    required this.limit,
    required this.isPremium,
  });

  bool get canAdd => isPremium || count < limit;
  bool get isAtLimit => !isPremium && count >= limit;
  bool get isNearLimit => !isPremium && count >= (limit * 0.8).floor();
}

final linkLimitProvider = Provider<LinkLimitState>((ref) {
  return LinkLimitState(
    count: ref.watch(linksProvider).length,
    limit: AppConstants.freeLinkLimit,
    isPremium: ref.watch(isPremiumProvider),
  );
});
