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

class ImportPage extends ConsumerStatefulWidget {
  const ImportPage({super.key});

  @override
  ConsumerState<ImportPage> createState() => _ImportPageState();
}

class _ImportPageState extends ConsumerState<ImportPage> {
  PlatformFile? _selectedFile;
  int _fileSize = 0;
  BackupPreviewResult? _previewResult;
  bool _useFreshTimestamp = false;
  bool _importAsDuplicates = false;
  bool _isImporting = false;
  String? _statusMessage;
  bool _isError = false;

  Future<void> _pickFile() async {
    try {
      final PlatformFile? file = await FilePicker.pickFile(
        type: FileType.custom,
        allowedExtensions: ['json', 'csv'],
      );

      if (file != null) {
        Uint8List? bytes;
        try {
          bytes = await file.readAsBytes();
        } catch (_) {
          if (file.path != null) {
            bytes = await File(file.path!).readAsBytes();
          }
        }

        BackupPreviewResult? preview;
        int computedSize = bytes?.length ?? 0;

        if (bytes != null && bytes.isNotEmpty) {
          final contentStr = utf8.decode(bytes);
          preview = BackupUtils.inspectBackupFile(contentStr, file.extension ?? '');
        }

        setState(() {
          _selectedFile = file;
          _fileSize = computedSize;
          _previewResult = preview;
          _statusMessage = null;
          _isError = false;
        });
      }
    } catch (e) {
      setState(() {
        _isError = true;
        _statusMessage = 'Failed to pick file: $e';
      });
    }
  }

  Future<void> _processImport() async {
    if (_selectedFile == null) return;

    setState(() {
      _isImporting = true;
      _statusMessage = 'Reading backup file...';
      _isError = false;
    });

    try {
      Uint8List bytes;
      try {
        bytes = await _selectedFile!.readAsBytes();
      } catch (_) {
        if (_selectedFile!.path != null) {
          bytes = await File(_selectedFile!.path!).readAsBytes();
        } else {
          throw Exception("Unable to read backup file content.");
        }
      }

      if (bytes.isEmpty) {
        throw Exception("Failed to read file content or file is empty.");
      }

      final fileString = utf8.decode(bytes);
      final fileExt = _selectedFile!.extension?.toLowerCase();

      List<Map<String, dynamic>> rawFoodMaps = [];
      List<Map<String, dynamic>> rawHistoryMaps = [];
      List<Map<String, dynamic>> rawGoalRuleMaps = [];
      Map<String, dynamic>? rawUserSettings;

      if (fileExt == 'json') {
        final decoded = jsonDecode(fileString);
        if (decoded is Map<String, dynamic>) {
          if (decoded['globalFoods'] is List) {
            rawFoodMaps = (decoded['globalFoods'] as List)
                .whereType<Map<String, dynamic>>()
                .map((e) => Map<String, dynamic>.from(e))
                .toList();
          }
          if (decoded['consumedFoodHistory'] is List) {
            rawHistoryMaps = (decoded['consumedFoodHistory'] as List)
                .whereType<Map<String, dynamic>>()
                .map((e) => Map<String, dynamic>.from(e))
                .toList();
          } else if (decoded['data'] is List) {
            rawHistoryMaps = (decoded['data'] as List)
                .whereType<Map<String, dynamic>>()
                .map((e) => Map<String, dynamic>.from(e))
                .toList();
          }
          if (decoded['calorieGoalHistory'] is List) {
            rawGoalRuleMaps = (decoded['calorieGoalHistory'] as List)
                .whereType<Map<String, dynamic>>()
                .map((e) => Map<String, dynamic>.from(e))
                .toList();
          }
          if (decoded['userSettings'] is Map<String, dynamic>) {
            rawUserSettings =
                Map<String, dynamic>.from(decoded['userSettings'] as Map);
          }
        } else if (decoded is List) {
          rawHistoryMaps = decoded
              .whereType<Map<String, dynamic>>()
              .map((e) => Map<String, dynamic>.from(e))
              .toList();
        }
      } else if (fileExt == 'csv') {
        final csvMaps = BackupUtils.parseCsvToMaps(fileString);
        if (csvMaps.isNotEmpty) {
          final firstKeys = csvMaps.first.keys.toSet();
          if (firstKeys.contains('quantity') || firstKeys.contains('consumedAt') || firstKeys.contains('globalFoodId')) {
            rawHistoryMaps = csvMaps;
          } else {
            rawFoodMaps = csvMaps;
          }
        }
      } else {
        throw Exception("Unsupported file format. Please choose a .json or .csv file.");
      }

      if (rawFoodMaps.isEmpty &&
          rawHistoryMaps.isEmpty &&
          rawGoalRuleMaps.isEmpty &&
          rawUserSettings == null) {
        throw Exception("The selected file contains no foods or history records to restore.");
      }

      setState(() {
        _statusMessage = 'Restoring ${rawFoodMaps.length} foods & ${rawHistoryMaps.length} history records...';
      });

      final result = await ref.read(backupServiceProvider).executeImport(
        rawGlobalFoodMaps: rawFoodMaps,
        rawHistoryMaps: rawHistoryMaps,
        rawGoalRuleMaps: rawGoalRuleMaps,
        rawUserSettings: rawUserSettings,
        useFreshTimestamp: _useFreshTimestamp,
        importAsDuplicates: _importAsDuplicates,
      );

      final String successMsg = 'Successfully restored ${result.importedFoods} foods & ${result.importedHistory} history entries!';

      setState(() {
        _isImporting = false;
        _isError = false;
        _statusMessage = successMsg;
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(successMsg),
            backgroundColor: Colors.green.shade700,
          ),
        );
      }
    } catch (e, st) {
      AppLogger.e('ImportPage: Failed to process import', error: e, stack: st);
      setState(() {
        _isImporting = false;
        _isError = true;
        _statusMessage = 'Import failed: $e';
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Import failed: $e'),
            backgroundColor: Theme.of(context).colorScheme.error,
          ),
        );
      }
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

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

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
              'Select a previously exported .json or .csv backup file to restore your food catalog and consumed history into your local database.',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 28),

            // 1. FILE PICKER CARD
            Text(
              '1. Select Backup File',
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
                      onPressed: _isImporting ? null : _pickFile,
                      icon: const Icon(Icons.folder_open_rounded),
                      label: Text(_selectedFile != null ? 'Change File' : 'Choose File'),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),

            // PREVIEW CARD IF FILE SELECTED
            if (_previewResult != null) ...[
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: theme.colorScheme.surfaceContainerHigh,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: theme.colorScheme.outlineVariant.withValues(alpha: 0.5)),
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
                            'Contains ${_previewResult!.globalFoodsCount} Foods & ${_previewResult!.historyCount} History Entries'
                            '${_previewResult!.hasUserSettings ? ' • User Settings' : ''}'
                            '${_previewResult!.exportedAt != null ? ' • Exported ${_formatDate(_previewResult!.exportedAt!)}' : ''}',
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

            // 2. IMPORT OPTIONS
            Text(
              '2. Import Options',
              style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            Card(
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
                side: BorderSide(color: theme.colorScheme.outlineVariant),
              ),
              child: Column(
                children: [
                  CheckboxListTile(
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    title: const Text('Fresh timestamp', style: TextStyle(fontWeight: FontWeight.w600)),
                    subtitle: const Text(
                      'Updates creation and modification dates to now, preserving relative order.',
                    ),
                    value: _useFreshTimestamp,
                    onChanged: _isImporting
                        ? null
                        : (val) {
                            setState(() {
                              _useFreshTimestamp = val ?? false;
                            });
                          },
                    activeColor: theme.colorScheme.primary,
                  ),
                  const Divider(height: 1),
                  CheckboxListTile(
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    title: const Text('Import as new copies (Duplicate)', style: TextStyle(fontWeight: FontWeight.w600)),
                    subtitle: const Text(
                      'Generates new unique IDs so existing foods and history in your database are never overwritten.',
                    ),
                    value: _importAsDuplicates,
                    onChanged: _isImporting
                        ? null
                        : (val) {
                            setState(() {
                              _importAsDuplicates = val ?? false;
                            });
                          },
                    activeColor: theme.colorScheme.primary,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 28),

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
                onPressed: (_selectedFile == null || _isImporting) ? null : _processImport,
                icon: _isImporting
                    ? SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: theme.colorScheme.onPrimary,
                        ),
                      )
                    : const Icon(Icons.restore_rounded),
                label: Text(
                  _isImporting ? 'Processing Backup...' : 'Restore Backup Data',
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
