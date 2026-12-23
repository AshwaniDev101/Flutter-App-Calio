// Native `dart:io` counterpart to `local_file_io_stub.dart`.
// Kept in its own file so `local_file_io.dart` can conditionally export it
// only when `dart.library.io` is available (Android, desktop, and VM tests),
// preventing `dart:io` from breaking Web / Wasm compilation.
import 'dart:io';
import 'dart:typed_data';

import 'package:path_provider/path_provider.dart';

import 'local_file_io.dart';

class _IoLocalFileStore implements LocalFileStore {
  final File _file;

  const _IoLocalFileStore(this._file);

  @override
  Future<bool> exists() => _file.exists();

  @override
  Future<String> readAsString() => _file.readAsString();

  @override
  Future<void> writeAsString(String content) async {
    await _file.writeAsString(content);
  }
}

/// Creates a disk-backed [LocalFileStore] inside [overrideDirectoryPath] or
/// the platform application support directory.
Future<LocalFileStore?> createLocalFileStore(
  String fileName, {
  String? overrideDirectoryPath,
}) async {
  final dir = overrideDirectoryPath != null
      ? Directory(overrideDirectoryPath)
      : await getApplicationSupportDirectory();
  if (!await dir.exists()) {
    await dir.create(recursive: true);
  }
  return _IoLocalFileStore(File('${dir.path}/$fileName'));
}

/// Native IO fallback for reading a selected file's bytes from disk.
Future<Uint8List?> readFileBytesFromPath(String path) => File(path).readAsBytes();
