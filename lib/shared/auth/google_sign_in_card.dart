import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/sync/sync_status.dart';
import '../../database/firebase/auth/firebase_provider.dart';
import '../../features/cloud_sync/data/cloud_sync_service.dart';
import 'account_switch_helper.dart';

class GoogleSignInCard extends ConsumerWidget {
  const GoogleSignInCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final authState = ref.watch(authStateProvider);

    return authState.when(
      data: (user) {
        if (user == null) {
          return _buildSignedOutCard(context, ref, theme);
        } else {
          return _buildSignedInCard(context, ref, theme, user);
        }
      },
      loading: () => _buildLoadingCard(theme),
      error: (_, _) => _buildSignedOutCard(context, ref, theme),
    );
  }

  Widget _buildLoadingCard(ThemeData theme) {
    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: theme.colorScheme.outlineVariant.withValues(alpha: 0.5)),
      ),
      child: const Padding(
        padding: EdgeInsets.all(20),
        child: Center(child: CircularProgressIndicator()),
      ),
    );
  }

  Widget _buildSignedOutCard(BuildContext context, WidgetRef ref, ThemeData theme) {
    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: theme.colorScheme.outlineVariant.withValues(alpha: 0.5)),
      ),
      color: theme.colorScheme.surfaceContainerLow,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: theme.colorScheme.surface,
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.08),
                    blurRadius: 4,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Icon(Icons.account_circle_outlined, color: theme.colorScheme.primary, size: 28),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'Sign in with Google',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Backup & sync your meals across devices',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            ElevatedButton(
              onPressed: () async {
                try {
                  final user = await handleSignInWithAccountCheck(context, ref);
                  if (user != null && context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('Signed in as ${user.email}')),
                    );
                  }
                } catch (e) {
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('Sign in failed: $e'),
                        backgroundColor: theme.colorScheme.error,
                      ),
                    );
                  }
                }
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: theme.colorScheme.primary,
                foregroundColor: theme.colorScheme.onPrimary,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              child: const Text('Sign In'),
            ),
          ],
        ),
      ),
    );
  }

  String _formatRelativeSyncTime(DateTime? lastSyncedAt) {
    if (lastSyncedAt == null) return 'Not synced yet';
    final diff = DateTime.now().difference(lastSyncedAt);
    if (diff.inSeconds < 45) return 'Synced just now';
    if (diff.inMinutes < 60) return 'Synced ${diff.inMinutes}m ago';
    if (diff.inHours < 24) return 'Synced ${diff.inHours}h ago';
    return 'Synced ${diff.inDays}d ago';
  }

  Widget _buildSyncStatusRow(BuildContext context, WidgetRef ref, ThemeData theme) {
    final status = ref.watch(syncStatusProvider);

    final (icon, color, text) = switch (status.phase) {
      SyncPhase.syncing => (
          Icons.sync_rounded,
          theme.colorScheme.primary,
          'Syncing…',
        ),
      SyncPhase.offline => (
          Icons.cloud_off_rounded,
          theme.colorScheme.tertiary,
          status.pendingCount > 0
              ? 'Offline · ${status.pendingCount} pending'
              : 'Offline',
        ),
      SyncPhase.error => (
          Icons.error_outline_rounded,
          theme.colorScheme.error,
          status.failedItemCount > 0
              ? 'Error · ${status.failedItemCount} failed'
              : 'Sync error',
        ),
      SyncPhase.disabled => (
          Icons.cloud_queue_rounded,
          theme.colorScheme.onSurfaceVariant,
          'Cloud sync disabled',
        ),
      SyncPhase.idle => (
          Icons.cloud_done_rounded,
          theme.colorScheme.primary,
          status.pendingCount > 0
              ? '${_formatRelativeSyncTime(status.lastSyncedAt)} · ${status.pendingCount} pending'
              : _formatRelativeSyncTime(status.lastSyncedAt),
        ),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface.withValues(alpha: 0.7),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: theme.colorScheme.outlineVariant.withValues(alpha: 0.4),
        ),
      ),
      child: Row(
        children: [
          Icon(icon, size: 16, color: color),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: theme.textTheme.bodySmall?.copyWith(
                color: status.phase == SyncPhase.error
                    ? theme.colorScheme.error
                    : theme.colorScheme.onSurfaceVariant,
                fontWeight: status.hasAttentionNeeded ? FontWeight.w600 : FontWeight.normal,
              ),
              overflow: TextOverflow.ellipsis,
            ),
          ),
          if (status.phase != SyncPhase.disabled)
            TextButton.icon(
              onPressed: status.phase == SyncPhase.syncing
                  ? null
                  : () {
                      ref
                          .read(cloudSyncServiceProvider)
                          .resetBackoffAndSync(pullRemote: true);
                    },
              icon: const Icon(Icons.refresh_rounded, size: 14),
              label: const Text('Sync now'),
              style: TextButton.styleFrom(
                visualDensity: VisualDensity.compact,
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                minimumSize: const Size(0, 28),
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildSignedInCard(BuildContext context, WidgetRef ref, ThemeData theme, dynamic user) {
    final photoUrl = user.photoURL;
    final email = user.email ?? 'Signed In';
    final displayName = user.displayName ?? 'Google Account';

    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: theme.colorScheme.primary.withValues(alpha: 0.4), width: 1.5),
      ),
      color: theme.colorScheme.surfaceContainerLow,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                CircleAvatar(
                  radius: 22,
                  backgroundColor: theme.colorScheme.primaryContainer,
                  backgroundImage: photoUrl != null ? NetworkImage(photoUrl) : null,
                  child: photoUrl == null
                      ? Text(
                          displayName.isNotEmpty ? displayName[0].toUpperCase() : 'U',
                          style: TextStyle(fontWeight: FontWeight.bold, color: theme.colorScheme.onPrimaryContainer),
                        )
                      : null,
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        displayName,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        email,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                OutlinedButton(
                  onPressed: () async {
                    await handleSignOutWithPendingWarning(context, ref);
                  },
                  style: OutlinedButton.styleFrom(
                    foregroundColor: theme.colorScheme.error,
                    side: BorderSide(color: theme.colorScheme.error.withValues(alpha: 0.5)),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  child: const Text('Sign Out'),
                ),
              ],
            ),
            const SizedBox(height: 12),
            _buildSyncStatusRow(context, ref, theme),
          ],
        ),
      ),
    );
  }
}
