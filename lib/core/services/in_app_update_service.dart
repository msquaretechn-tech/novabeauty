import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:in_app_update/in_app_update.dart';

/// Handles Google Play In-App Updates on Android.
///
/// - Uses an **immediate** update when `updatePriority >= 4` (or when
///   [preferImmediate] is `true`) and immediate updates are allowed.
/// - Otherwise uses a **flexible** background download and prompts the user
///   with a SnackBar to restart and apply the update once downloaded.
/// - Safely no-ops on non-Android platforms, web, and sideloaded/debug builds
///   where Google Play Store update info is unavailable.
class InAppUpdateService {
  InAppUpdateService._();

  static final InAppUpdateService instance = InAppUpdateService._();

  bool _checking = false;

  Future<void> checkForUpdate(
    BuildContext context, {
    bool preferImmediate = false,
  }) async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return;
    if (_checking) return;
    _checking = true;

    try {
      final info = await InAppUpdate.checkForUpdate();
      if (info.updateAvailability != UpdateAvailability.updateAvailable) {
        return;
      }

      final shouldUseImmediate =
          (preferImmediate || info.updatePriority >= 4) &&
          info.immediateUpdateAllowed;

      if (shouldUseImmediate) {
        await InAppUpdate.performImmediateUpdate();
        return;
      }

      if (info.flexibleUpdateAllowed) {
        final result = await InAppUpdate.startFlexibleUpdate();
        if (result != AppUpdateResult.success) return;

        if (!context.mounted) {
          await InAppUpdate.completeFlexibleUpdate();
          return;
        }

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text('A new version of Nova Beauty is ready.'),
            duration: const Duration(seconds: 10),
            action: SnackBarAction(
              label: 'RESTART',
              onPressed: () {
                InAppUpdate.completeFlexibleUpdate().catchError((Object e) {
                  debugPrint('completeFlexibleUpdate failed: $e');
                });
              },
            ),
          ),
        );
      }
    } catch (e) {
      debugPrint('InAppUpdate check skipped: $e');
    } finally {
      _checking = false;
    }
  }
}
