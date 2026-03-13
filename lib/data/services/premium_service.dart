import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:purchases_flutter/purchases_flutter.dart';

class PremiumService {
  static final PremiumService instance = PremiumService._();
  PremiumService._();

  static const _apiKeyIos = String.fromEnvironment('REVENUECAT_IOS_KEY', defaultValue: '');
  static const _apiKeyAndroid = String.fromEnvironment('REVENUECAT_ANDROID_KEY', defaultValue: '');
  static const entitlementId = 'pro';

  bool _initialized = false;

  Future<void> init() async {
    if (_initialized) return;

    final apiKey = Platform.isIOS ? _apiKeyIos : _apiKeyAndroid;
    if (apiKey.isEmpty) {
      debugPrint('RevenueCat API key not configured');
      return;
    }

    await Purchases.configure(PurchasesConfiguration(apiKey));
    _initialized = true;
  }

  Future<bool> checkPremiumStatus() async {
    if (!_initialized) return false;
    try {
      final info = await Purchases.getCustomerInfo();
      return info.entitlements.active.containsKey(entitlementId);
    } catch (e) {
      debugPrint('Failed to check premium: $e');
      return false;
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

  Future<bool> purchase(Package package) async {
    try {
      await Purchases.purchasePackage(package);
      final info = await Purchases.getCustomerInfo();
      return info.entitlements.active.containsKey(entitlementId);
    } catch (e) {
      debugPrint('Purchase failed: $e');
      return false;
    }
  }

  Future<bool> restore() async {
    try {
      final info = await Purchases.restorePurchases();
      return info.entitlements.active.containsKey(entitlementId);
    } catch (e) {
      debugPrint('Restore failed: $e');
      return false;
    }
  }
}
