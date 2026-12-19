import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/config/calorie_config.dart';
import '../../core/sync/sync_orchestrator.dart';
import '../../database/drift/local_database.dart';
import '../../database/firebase/auth/firebase_provider.dart';
import '../../database/shared_preference/sync_preferences.dart';
import '../../features/cloud_sync/data/cloud_sync_service.dart';

enum _AccountSwitchChoice {
  wipe,
  merge,
  cancel,
}

/// Runs Google sign-in while preventing automatic cloud sync until any
/// cross-account local data conflict has been resolved by the user.
Future<User?> handleSignInWithAccountCheck(
  BuildContext context,
  WidgetRef ref,
) async {
  final orchestrator = ref.read(syncOrchestratorProvider);
  orchestrator.pauseForAccountSwitch();
  bool resumed = false;

  void resume({bool forceFullPull = false}) {
    if (resumed) return;
    resumed = true;
    orchestrator.resumeAfterAccountSwitch(forceFullPull: forceFullPull);
  }

  try {
    final user = await ref.read(authRepositoryProvider).signInWithGoogle();
    if (user == null) {
      resume();
      return null;
    }

    final prefs = ref.read(sharedPreferencesProvider);
    final syncPrefs = prefs != null ? SyncPreferences(prefs) : null;
    final lastBoundUid = syncPrefs?.lastBoundUserId;
    final isDifferentAccount =
        lastBoundUid != null && lastBoundUid.isNotEmpty && lastBoundUid != user.uid;

    if (!isDifferentAccount) {
      await syncPrefs?.setLastBoundUserId(user.uid);
      resume();
      return user;
    }

    final db = ref.read(localDatabaseProvider);
    final hasDbData = await db.hasAnyUserData();
    final settingsRepo = ref.read(userSettingsRepositoryProvider);
    final hasLocalSettings = settingsRepo.getSettings().updateCounter > 0;
    final hasLocalData = hasDbData || hasLocalSettings;

    if (!hasLocalData) {
      await syncPrefs?.clearForUser(lastBoundUid);
      await syncPrefs?.setLastBoundUserId(user.uid);
      resume(forceFullPull: true);
      return user;
    }

    if (!context.mounted) {
      await ref.read(authRepositoryProvider).signOut();
      resume();
      return null;
    }

    final choice = await showDialog<_AccountSwitchChoice>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Switch Google account?'),
        content: Text(
          'This device already has local data from a previous account. '
          'How would you like to continue with ${user.email ?? 'this account'}?',
        ),
        actions: [
          TextButton(
            onPressed: () =>
                Navigator.of(dialogContext).pop(_AccountSwitchChoice.cancel),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () =>
                Navigator.of(dialogContext).pop(_AccountSwitchChoice.merge),
            child: const Text('Keep & merge'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(dialogContext).colorScheme.error,
              foregroundColor: Theme.of(dialogContext).colorScheme.onError,
            ),
            onPressed: () =>
                Navigator.of(dialogContext).pop(_AccountSwitchChoice.wipe),
            child: const Text('Wipe local data'),
          ),
        ],
      ),
    );

    if (choice == _AccountSwitchChoice.cancel || choice == null) {
      await ref.read(authRepositoryProvider).signOut();
      resume();
      return null;
    }

    if (choice == _AccountSwitchChoice.wipe) {
      await db.clearAllUserData();
      await settingsRepo.resetToDefaults();
      ref.read(userSettingsProvider.notifier).refreshFromRepository();
      await ref.read(calorieGoalTimelineProvider.notifier).reloadFromDatabase();
    }

    await syncPrefs?.clearForUser(lastBoundUid);
    await syncPrefs?.setLastBoundUserId(user.uid);
    resume(forceFullPull: true);
    return user;
  } finally {
    if (!resumed) {
      resume();
    }
  }
}

/// Checks for unsynced local changes before signing out and prompts if any exist.
/// Returns `true` if the user was signed out.
Future<bool> handleSignOutWithPendingWarning(
  BuildContext context,
  WidgetRef ref,
) async {
  final pendingCount = await ref.read(cloudSyncServiceProvider).computePendingCount();

  if (pendingCount > 0 && context.mounted) {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Unsynced changes'),
        content: Text(
          '$pendingCount unsynced change${pendingCount == 1 ? '' : 's'} will remain '
          'on this device and won\'t sync until you sign back in.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(dialogContext).colorScheme.error,
              foregroundColor: Theme.of(dialogContext).colorScheme.onError,
            ),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Sign Out'),
          ),
        ],
      ),
    );
    if (confirmed != true) return false;
  }

  await ref.read(authRepositoryProvider).signOut();
  if (context.mounted) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Signed out successfully'),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }
  return true;
}
