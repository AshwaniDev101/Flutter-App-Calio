import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/helpers/platform_helper.dart';
import '../../core/sync/sync_status.dart';
import '../../database/firebase/auth/firebase_provider.dart';
import '../../features/cloud_sync/data/cloud_sync_service.dart';
import '../sheets/app_bottom_sheet.dart';
import 'account_switch_helper.dart';

class GoogleAuthProfileBadge extends ConsumerStatefulWidget {
  const GoogleAuthProfileBadge({super.key});

  @override
  ConsumerState<GoogleAuthProfileBadge> createState() => _GoogleAuthProfileBadgeState();
}

class _GoogleAuthProfileBadgeState extends ConsumerState<GoogleAuthProfileBadge> {
  bool _isSigningIn = false;

  Future<void> _handleSignIn() async {
    if (_isSigningIn) return;
    setState(() => _isSigningIn = true);

    try {
      final user = await handleSignInWithAccountCheck(context, ref);
      if (user != null && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Signed in as ${user.email}'),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Sign in failed: $e'),
            backgroundColor: Theme.of(context).colorScheme.error,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isSigningIn = false);
      }
    }
  }

  void _openProfilePanel(BuildContext context, User user) {
    if (PlatformHelper.isWideLayout(context)) {
      showDialog(
        context: context,
        builder: (dialogContext) => Dialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 400),
            child: Padding(
              padding: const EdgeInsets.all(24.0),
              child: _GoogleAuthProfilePanelContent(
                user: user,
                onSignOut: () async {
                  Navigator.of(dialogContext).pop();
                  await handleSignOutWithPendingWarning(context, ref);
                },
              ),
            ),
          ),
        ),
      );
    } else {
      AppBottomSheet.show(
        context: context,
        builder: (sheetContext, setModalState) {
          return Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
            child: _GoogleAuthProfilePanelContent(
              user: user,
              onSignOut: () async {
                Navigator.of(sheetContext).pop();
                await handleSignOutWithPendingWarning(context, ref);
              },
            ),
          );
        },
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final authState = ref.watch(authStateProvider);

    return authState.when(
      data: (user) {
        if (user == null) {
          return _buildSignedOutButton(context, theme);
        } else {
          return _buildSignedInBadge(context, theme, user);
        }
      },
      loading: () => _buildLoadingWidget(theme),
      error: (err, stack) => _buildSignedOutButton(context, theme),
    );
  }

  Widget _buildLoadingWidget(ThemeData theme) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8.0, vertical: 4.0),
      child: Center(
        child: SizedBox(
          width: 18,
          height: 18,
          child: CircularProgressIndicator(
            strokeWidth: 2,
            color: theme.colorScheme.primary,
          ),
        ),
      ),
    );
  }

  Widget _buildSignedOutButton(BuildContext context, ThemeData theme) {
    if (_isSigningIn) {
      return _buildLoadingWidget(theme);
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4.0),
      child: TextButton.icon(
        onPressed: _handleSignIn,
        icon: Icon(
          Icons.login_rounded,
          size: 16,
          color: theme.colorScheme.primary,
        ),
        label: Text(
          'Sign in',
          style: theme.textTheme.labelMedium?.copyWith(
            color: theme.colorScheme.primary,
            fontWeight: FontWeight.w600,
          ),
        ),
        style: TextButton.styleFrom(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          minimumSize: const Size(0, 32),
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          visualDensity: VisualDensity.compact,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
      ),
    );
  }

  String _syncTooltipSuffix(SyncStatusState status) {
    return switch (status.phase) {
      SyncPhase.error => status.failedItemCount > 0
          ? ' • Sync error (${status.failedItemCount} failed)'
          : ' • Sync error',
      SyncPhase.offline => status.pendingCount > 0
          ? ' • Offline (${status.pendingCount} pending)'
          : ' • Offline',
      SyncPhase.syncing => ' • Syncing…',
      _ => status.pendingCount > 0 ? ' • ${status.pendingCount} pending' : '',
    };
  }

  Color? _statusDotColor(ThemeData theme, SyncStatusState status) {
    if (!status.hasAttentionNeeded) return null;
    if (status.phase == SyncPhase.error) {
      return theme.colorScheme.error;
    }
    if (status.phase == SyncPhase.offline) {
      return theme.colorScheme.tertiary;
    }
    return theme.colorScheme.primary;
  }

  Widget _buildSignedInBadge(BuildContext context, ThemeData theme, User user) {
    final photoUrl = user.photoURL;
    final displayName = user.displayName ?? user.email ?? 'Google User';
    final initial = displayName.isNotEmpty ? displayName[0].toUpperCase() : 'G';
    final syncStatus = ref.watch(syncStatusProvider);
    final dotColor = _statusDotColor(theme, syncStatus);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 6.0, vertical: 4.0),
      child: Tooltip(
        message: 'Google Account ($displayName)${_syncTooltipSuffix(syncStatus)}',
        child: InkWell(
          onTap: () => _openProfilePanel(context, user),
          customBorder: const CircleBorder(),
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              CircleAvatar(
                radius: 16,
                backgroundColor: theme.colorScheme.primaryContainer,
                foregroundImage: (photoUrl != null && photoUrl.isNotEmpty)
                    ? NetworkImage(photoUrl)
                    : null,
                child: Text(
                  initial,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: theme.colorScheme.onPrimaryContainer,
                  ),
                ),
              ),
              if (dotColor != null)
                Positioned(
                  right: -1,
                  bottom: -1,
                  child: Container(
                    width: 10,
                    height: 10,
                    decoration: BoxDecoration(
                      color: dotColor,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: theme.colorScheme.surface,
                        width: 1.5,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _GoogleAuthProfilePanelContent extends ConsumerWidget {
  final User user;
  final VoidCallback onSignOut;

  const _GoogleAuthProfilePanelContent({
    required this.user,
    required this.onSignOut,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final syncStatus = ref.watch(syncStatusProvider);
    final photoUrl = user.photoURL;
    final displayName = user.displayName ?? 'Google User';
    final email = user.email ?? 'No email provided';
    final initial = displayName.isNotEmpty ? displayName[0].toUpperCase() : 'G';

    final (syncIcon, syncColor, syncLabel) = switch (syncStatus.phase) {
      SyncPhase.syncing => (
          Icons.sync_rounded,
          theme.colorScheme.primary,
          'Syncing meal history & settings…',
        ),
      SyncPhase.offline => (
          Icons.cloud_off_rounded,
          theme.colorScheme.tertiary,
          syncStatus.pendingCount > 0
              ? 'Offline • ${syncStatus.pendingCount} pending change${syncStatus.pendingCount == 1 ? '' : 's'}'
              : 'Offline • changes will sync when back online',
        ),
      SyncPhase.error => (
          Icons.cloud_off_rounded,
          theme.colorScheme.error,
          syncStatus.failedItemCount > 0
              ? 'Sync issue • ${syncStatus.failedItemCount} item(s) failed'
              : 'Sync issue • tap Sync now to retry',
        ),
      SyncPhase.disabled => (
          Icons.cloud_queue_rounded,
          theme.colorScheme.onSurfaceVariant,
          'Cloud Sync paused',
        ),
      SyncPhase.idle => (
          Icons.cloud_done_rounded,
          theme.colorScheme.primary,
          syncStatus.pendingCount > 0
              ? 'Cloud Sync enabled • ${syncStatus.pendingCount} pending'
              : 'Cloud Sync up to date',
        ),
    };

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              children: [
                Icon(
                  Icons.account_circle_rounded,
                  color: theme.colorScheme.primary,
                  size: 24,
                ),
                const SizedBox(width: 8),
                Text(
                  'Google Account',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            IconButton(
              icon: const Icon(Icons.close_rounded, size: 20),
              onPressed: () => Navigator.of(context).pop(),
              tooltip: 'Close',
              visualDensity: VisualDensity.compact,
            ),
          ],
        ),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: theme.colorScheme.surfaceContainerLow,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: theme.colorScheme.outlineVariant.withValues(alpha: 0.5),
            ),
          ),
          child: Column(
            children: [
              CircleAvatar(
                radius: 36,
                backgroundColor: theme.colorScheme.primaryContainer,
                foregroundImage: (photoUrl != null && photoUrl.isNotEmpty)
                    ? NetworkImage(photoUrl)
                    : null,
                child: Text(
                  initial,
                  style: TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.bold,
                    color: theme.colorScheme.onPrimaryContainer,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Text(
                displayName,
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 4),
              Text(
                email,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: theme.colorScheme.primaryContainer.withValues(alpha: 0.5),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.check_circle_rounded,
                      size: 14,
                      color: theme.colorScheme.primary,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      'Signed in with Google',
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: theme.colorScheme.primary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: theme.colorScheme.surfaceContainerLow,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            children: [
              Icon(syncIcon, color: syncColor, size: 20),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  syncLabel,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
              if (syncStatus.phase != SyncPhase.disabled)
                TextButton(
                  onPressed: syncStatus.phase == SyncPhase.syncing
                      ? null
                      : () {
                          ref
                              .read(cloudSyncServiceProvider)
                              .resetBackoffAndSync(pullRemote: true);
                        },
                  style: TextButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                  ),
                  child: const Text('Sync now'),
                ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        OutlinedButton.icon(
          onPressed: onSignOut,
          icon: Icon(
            Icons.logout_rounded,
            size: 18,
            color: theme.colorScheme.error,
          ),
          label: Text(
            'Sign Out',
            style: TextStyle(
              color: theme.colorScheme.error,
              fontWeight: FontWeight.w600,
            ),
          ),
          style: OutlinedButton.styleFrom(
            padding: const EdgeInsets.symmetric(vertical: 12),
            side: BorderSide(color: theme.colorScheme.error.withValues(alpha: 0.5)),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
          ),
        ),
      ],
    );
  }
}
