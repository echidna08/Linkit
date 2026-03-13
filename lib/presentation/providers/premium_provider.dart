import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/services/premium_service.dart';

final isPremiumProvider = StateNotifierProvider<PremiumNotifier, bool>((ref) {
  return PremiumNotifier();
});

class PremiumNotifier extends StateNotifier<bool> {
  PremiumNotifier() : super(false);

  Future<void> checkStatus() async {
    state = await PremiumService.instance.checkPremiumStatus();
  }

  Future<bool> purchase(package) async {
    final success = await PremiumService.instance.purchase(package);
    if (success) state = true;
    return success;
  }

  Future<bool> restore() async {
    final success = await PremiumService.instance.restore();
    if (success) state = true;
    return success;
  }

  void setPremium(bool value) => state = value;
}
