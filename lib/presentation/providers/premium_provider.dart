import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:purchases_flutter/purchases_flutter.dart';
import '../../core/constants/app_constants.dart';
import '../../data/services/premium_service.dart';

final isPremiumProvider = StateNotifierProvider<PremiumNotifier, bool>((ref) {
  return PremiumNotifier();
});

class PremiumNotifier extends StateNotifier<bool> {
  PremiumNotifier() : super(false);

  static const _premiumKey = 'isPremium';

  /// 앱 시작 시 호출: 캐시된 상태를 먼저 복원(오프라인 콜드스타트 보장)한 뒤
  /// RevenueCat에서 실제 상태를 확인하고 entitlement 변경 리스너를 등록한다.
  Future<void> init() async {
    final box = await Hive.openBox(AppConstants.settingsBoxName);
    state = box.get(_premiumKey, defaultValue: false) as bool;

    if (PremiumService.instance.isConfigured) {
      PremiumService.instance.setEntitlementListener(_setAndPersist);
      await checkStatus();
    }
  }

  Future<void> checkStatus() async {
    final result = await PremiumService.instance.checkPremiumStatus();
    // null = 확인 실패(오프라인 등) → 기존 상태 유지 (last-known-good)
    if (result != null) _setAndPersist(result);
  }

  Future<PurchaseOutcome> purchase(Package package) async {
    final outcome = await PremiumService.instance.purchase(package);
    if (outcome == PurchaseOutcome.success) _setAndPersist(true);
    return outcome;
  }

  Future<RestoreOutcome> restore() async {
    final outcome = await PremiumService.instance.restore();
    if (outcome == RestoreOutcome.restored) _setAndPersist(true);
    return outcome;
  }

  void _setAndPersist(bool value) {
    state = value;
    Hive.box(AppConstants.settingsBoxName).put(_premiumKey, value);
  }
}
