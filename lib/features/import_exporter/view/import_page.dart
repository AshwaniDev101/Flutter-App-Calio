import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/utils/logger.dart';
import '../data/backup_service.dart';
import '../data/backup_utils.dart';
import 'import_preview_page.dart';

class ImportPage extends ConsumerStatefulWidget {
  const ImportPage({super.key});

  @override
  ConsumerState<ImportPage> createState() => _ImportPageState();
}

class _ImportPageState extends ConsumerState<ImportPage> {
  PlatformFile? _selectedFile;
  int _fileSize = 0;
  BackupPreviewResult? _previewResult;
  bool _isLoadingPreview = false;
  String? _statusMessage;
  bool _isError = false;

  Future<void> _pickFile() async {
    try {
      final PlatformFile? file = await FilePicker.pickFile(
        type: FileType.custom,
        allowedExtensions: ['json', 'csv'],
      );

      if (!mounted) return;
      if (file == null) return;

      Uint8List? bytes;
      try {
        bytes = await file.readAsBytes();
      } catch (_) {
        if (file.path != null) {
          bytes = await File(file.path!).readAsBytes();
        }
      }

      if (!mounted) return;

      if (bytes == null || bytes.isEmpty) {
        setState(() {
          _selectedFile = null;
          _fileSize = 0;
          _previewResult = null;
          _isError = true;
          _statusMessage = 'Selected backup file is empty or unreadable.';
        });
        return;
      }

      final contentStr = utf8.decode(bytes);
      final preview =
          BackupUtils.inspectBackupFile(contentStr, file.extension ?? '');

      if (!mounted) return;
      setState(() {
        _selectedFile = file;
        _fileSize = bytes!.length;
        _previewResult = preview;
        if (preview.parseError != null) {
          _isError = true;
          _statusMessage = preview.parseError;
        } else if (preview.items.isEmpty && preview.fileIssues.isEmpty) {
          _isError = true;
          _statusMessage = 'The selected file contains no records or settings to restore.';
        } else {
          _statusMessage = null;
          _isError = false;
        }
      });
    } on FormatException {
      if (!mounted) return;
      setState(() {
        _selectedFile = null;
        _fileSize = 0;
        _previewResult = null;
        _isError = true;
        _statusMessage =
            'Unable to decode file as UTF-8 text. Please re-export or convert the file to UTF-8.';
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _selectedFile = null;
        _fileSize = 0;
        _previewResult = null;
        _isError = true;
        _statusMessage = 'Failed to pick file: $e';
      });
    }
  }

  Future<void> _openPreview() async {
    final file = _selectedFile;
    final preview = _previewResult;
    if (file == null || preview == null || !preview.isValid) return;
    if (preview.items.isEmpty && preview.fileIssues.isEmpty) return;

    setState(() {
      _isLoadingPreview = true;
      _statusMessage = 'Checking backup against local database...';
      _isError = false;
    });

    try {
      final existingLookup =
          await ref.read(backupServiceProvider).loadExistingLookup();

      if (!mounted) return;
      setState(() {
        _isLoadingPreview = false;
        _statusMessage = null;
      });

      final outcome = await Navigator.of(context).push<ImportPreviewOutcome>(
        MaterialPageRoute(
          builder: (_) => ImportPreviewPage(
            fileName: file.name,
            previewResult: preview,
            existingLookup: existingLookup,
          ),
        ),
      );

      if (!mounted || outcome == null) return;
      final summary = outcome.toSummaryMessage();
      setState(() {
        _isError = false;
        _statusMessage = summary;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(summary),
          backgroundColor: Colors.green.shade700,
        ),
      );
    } catch (e, st) {
      AppLogger.e('ImportPage: Failed to open import preview', error: e, stack: st);
      if (!mounted) return;
      setState(() {
        _isLoadingPreview = false;
        _isError = true;
        _statusMessage = 'Failed to prepare preview: $e';
      });
    }
  }

  String _formatFileSize(int bytes) {
    if (bytes <= 0) return '0 B';
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }

  String _formatDate(DateTime dt) {
    return DateFormat('yyyy-MM-dd HH:mm').format(dt.toLocal());
  }

  String _buildInspectorSummary(BackupPreviewResult preview) {
    final parts = <String>[
      if (preview.globalFoodsCount > 0) '${preview.globalFoodsCount} Foods',
      if (preview.historyCount > 0) '${preview.historyCount} History Entries',
      if (preview.goalRulesCount > 0) '${preview.goalRulesCount} Goal Rules',
      if (preview.hasUserSettings) 'User Settings',
    ];
    final base = parts.isEmpty ? 'No importable items found' : 'Contains ${parts.join(' • ')}';
    final datePart = preview.exportedAt != null
        ? ' • Exported ${_formatDate(preview.exportedAt!)}'
        : '';
    return '$base$datePart';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final preview = _previewResult;
    final hasValidItems = preview != null &&
        preview.isValid &&
        (preview.items.isNotEmpty || preview.fileIssues.isNotEmpty);

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 750),
        child: ListView(
          padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 24.0),
          children: [
            // TITLE & HEADER
            Text(
              'Restore Backup',
              style: theme.textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 6),
            Text(
              'Select a previously exported .json or .csv backup file. You will review items, configure import options, and resolve any issues on the preview screen before importing.',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 28),

            // FILE PICKER CARD
            Text(
              'Select Backup File',
              style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            Card(
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
                side: BorderSide(color: theme.colorScheme.outlineVariant),
              ),
              child: Padding(
                padding: const EdgeInsets.all(24.0),
                child: Column(
                  children: [
                    Icon(
                      _selectedFile != null ? Icons.description_outlined : Icons.upload_file_rounded,
                      size: 48,
                      color: theme.colorScheme.primary,
                    ),
                    const SizedBox(height: 16),
                    Text(
                      _selectedFile != null ? _selectedFile!.name : 'No backup file selected',
                      style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
                      textAlign: TextAlign.center,
                    ),
                    if (_selectedFile != null) ...[
                      const SizedBox(height: 4),
                      Text(
                        'Size: ${_formatFileSize(_fileSize)} • Format: ${_selectedFile!.extension?.toUpperCase()}',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                    const SizedBox(height: 20),
                    OutlinedButton.icon(
                      onPressed: _isLoadingPreview ? null : _pickFile,
                      icon: const Icon(Icons.folder_open_rounded),
                      label: Text(_selectedFile != null ? 'Change File' : 'Choose File'),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),

            // PREVIEW CARD IF FILE SELECTED
            if (preview != null && preview.isValid) ...[
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: theme.colorScheme.surfaceContainerHigh,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: theme.colorScheme.outlineVariant.withValues(alpha: 0.5),
                  ),
                ),
                child: Row(
                  children: [
                    Icon(Icons.inventory_2_outlined, color: theme.colorScheme.primary, size: 32),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Backup File Inspector',
                            style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.bold),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            _buildInspectorSummary(preview),
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 28),
            ],

            // STATUS CONTAINER
            if (_statusMessage != null) ...[
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: _isError
                      ? theme.colorScheme.errorContainer
                      : theme.colorScheme.primaryContainer,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: _isError
                        ? theme.colorScheme.error
                        : theme.colorScheme.primary,
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      _isError ? Icons.error_outline : Icons.check_circle_outline,
                      color: _isError
                          ? theme.colorScheme.onErrorContainer
                          : theme.colorScheme.onPrimaryContainer,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        _statusMessage!,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: _isError
                              ? theme.colorScheme.onErrorContainer
                              : theme.colorScheme.onPrimaryContainer,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 28),
            ],

            // ACTION BUTTON
            SizedBox(
              height: 52,
              child: FilledButton.icon(
                onPressed: (!hasValidItems || _isLoadingPreview) ? null : _openPreview,
                icon: _isLoadingPreview
                    ? SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: theme.colorScheme.onPrimary,
                        ),
                      )
                    : const Icon(Icons.preview_rounded),
                label: Text(
                  _isLoadingPreview ? 'Preparing Preview...' : 'Review & Preview Backup',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 32),
          ],
        ),
      ),
    );
  }
}
