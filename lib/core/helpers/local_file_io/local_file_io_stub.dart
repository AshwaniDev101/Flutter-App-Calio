// Web / non-`dart:io` counterpart to `local_file_io_io.dart`.
// Selected automatically by `local_file_io.dart` when `dart.library.io` is
// unavailable (e.g. Web / Wasm builds) so the app compiles without `dart:io`.
import 'dart:typed_data';

import 'local_file_io.dart';

/// Returns `null` on Web so callers fall back to `SharedPreferences` instead of disk storage.
Future<LocalFileStore?> createLocalFileStore(
  String fileName, {
  String? overrideDirectoryPath,
}) async =>
    null;

/// No-op on Web, where filesystem paths do not exist; callers rely on `PlatformFile.readAsBytes()`.
Future<Uint8List?> readFileBytesFromPath(String path) async => null;
