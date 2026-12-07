import 'dart:async';
import 'dart:developer' as developer;
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';

/// Global POS configuration controller synced with Firestore (`settings/app_config`)
/// and cached locally via GetStorage so feature flags work seamlessly across devices.
class AppSettingsController extends GetxController {
  static const String _settingsCollection = 'settings';
  static const String _appConfigDoc = 'app_config';
  static const String _quickBillStorageKey = 'quickBillEnabled';

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final RxBool isQuickBillEnabled = false.obs;
  final RxBool isUpdatingQuickBill = false.obs;

  StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>? _configSub;

  GetStorage get _storage {
    try {
      return Get.find<GetStorage>();
    } catch (_) {
      return GetStorage('GetStorage');
    }
  }

  @override
  void onInit() {
    super.onInit();
    // Seed synchronously from local cache before Firestore responds
    isQuickBillEnabled.value =
        (_storage.read(_quickBillStorageKey) as bool?) ?? false;
    _listenToAppConfig();
  }

  void _listenToAppConfig() {
    try {
      _configSub = _firestore
          .collection(_settingsCollection)
          .doc(_appConfigDoc)
          .snapshots()
          .listen(
            (snapshot) {
              if (snapshot.exists && snapshot.data() != null) {
                final enabled =
                    (snapshot.data()!['quickBillEnabled'] as bool?) ?? false;
                isQuickBillEnabled.value = enabled;
                _storage.write(_quickBillStorageKey, enabled);
              }
            },
            onError: (e) {
              developer.log(
                '[AppSettingsController] Firestore config listener error: $e',
              );
            },
          );
    } catch (e) {
      developer.log('[AppSettingsController] Failed to subscribe to config: $e');
    }
  }

  /// Toggles the Quick Bill mode in Firestore and local cache.
  Future<bool> setQuickBillEnabled(bool enabled) async {
    if (isUpdatingQuickBill.value) return false;
    final previous = isQuickBillEnabled.value;
    isUpdatingQuickBill.value = true;
    isQuickBillEnabled.value = enabled;
    _storage.write(_quickBillStorageKey, enabled);

    try {
      await _firestore
          .collection(_settingsCollection)
          .doc(_appConfigDoc)
          .set({
            'quickBillEnabled': enabled,
            'updatedAt': FieldValue.serverTimestamp(),
          }, SetOptions(merge: true));
      return true;
    } catch (e) {
      developer.log(
        '[AppSettingsController] Failed to persist quickBillEnabled: $e',
      );
      isQuickBillEnabled.value = previous;
      _storage.write(_quickBillStorageKey, previous);
      return false;
    } finally {
      isUpdatingQuickBill.value = false;
    }
  }

  @override
  void onClose() {
    _configSub?.cancel();
    super.onClose();
  }
}
