import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:purchases_flutter/purchases_flutter.dart';

/// 구매 시도 결과 — 유저 취소는 오류가 아니므로 구분한다.
enum PurchaseOutcome { success, cancelled, failed }

/// 복원 시도 결과 — "복원할 구매 없음"과 네트워크 오류를 구분한다.
enum RestoreOutcome { restored, noneFound, failed }

class PremiumService {
  static final PremiumService instance = PremiumService._();
  PremiumService._();

  static const _apiKeyIos = String.fromEnvironment('REVENUECAT_IOS_KEY', defaultValue: '');
  static const _apiKeyAndroid = String.fromEnvironment('REVENUECAT_ANDROID_KEY', defaultValue: '');
  static const entitlementId = 'pro';

  bool _initialized = false;

  /// RevenueCat이 실제로 설정되었는지 (키 미설정 빌드에서는 false)
  bool get isConfigured => _initialized;

  Future<void> init() async {
    if (_initialized) return;

    final apiKey = Platform.isIOS ? _apiKeyIos : _apiKeyAndroid;
    if (apiKey.isEmpty) {
      debugPrint(
        'WARNING: RevenueCat API key not configured — purchases are DISABLED. '
        'Pass --dart-define=REVENUECAT_IOS_KEY=appl_xxx (or REVENUECAT_ANDROID_KEY) at build time.',
      );
      return;
    }

    await Purchases.setLogLevel(kDebugMode ? LogLevel.debug : LogLevel.info);
    await Purchases.configure(PurchasesConfiguration(apiKey));
    _initialized = true;
  }

  /// entitlement 변경(갱신/해지/환불 등)을 서버에서 받아 전파한다.
  void setEntitlementListener(void Function(bool isPro) onChanged) {
    if (!_initialized) return;
    Purchases.addCustomerInfoUpdateListener((info) {
      onChanged(info.entitlements.active.containsKey(entitlementId));
    });
  }

  /// 프리미엄 여부. 확인 실패(네트워크 등) 시 null — 호출부는 기존 상태 유지(last-known-good).
  Future<bool?> checkPremiumStatus() async {
    if (!_initialized) return null;
    try {
      final info = await Purchases.getCustomerInfo();
      return info.entitlements.active.containsKey(entitlementId);
    } catch (e) {
      debugPrint('Failed to check premium: $e');
      return null;
    }
  }

  Future<List<Package>> getPackages() async {
    if (!_initialized) return [];
    try {
      final offerings = await Purchases.getOfferings();
      return offerings.current?.availablePackages ?? [];
    } catch (e) {
      debugPrint('Failed to get offerings: $e');
      return [];
    }
  }

  Future<PurchaseOutcome> purchase(Package package) async {
    if (!_initialized) return PurchaseOutcome.failed;
    try {
      await Purchases.purchasePackage(package);
      final info = await Purchases.getCustomerInfo();
      final isPro = info.entitlements.active.containsKey(entitlementId);
      return isPro ? PurchaseOutcome.success : PurchaseOutcome.failed;
    } on PlatformException catch (e) {
      final code = PurchasesErrorHelper.getErrorCode(e);
      if (code == PurchasesErrorCode.purchaseCancelledError) {
        return PurchaseOutcome.cancelled;
      }
      debugPrint('Purchase failed: $e');
      return PurchaseOutcome.failed;
    } catch (e) {
      debugPrint('Purchase failed: $e');
      return PurchaseOutcome.failed;
    }
  }

  Future<RestoreOutcome> restore() async {
    if (!_initialized) return RestoreOutcome.failed;
    try {
      final info = await Purchases.restorePurchases();
      final isPro = info.entitlements.active.containsKey(entitlementId);
      return isPro ? RestoreOutcome.restored : RestoreOutcome.noneFound;
    } catch (e) {
      debugPrint('Restore failed: $e');
      return RestoreOutcome.failed;
    }
  }
}
