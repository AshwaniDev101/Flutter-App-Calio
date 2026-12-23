// Why this is split into 3 files (`local_file_io.dart`, `_io.dart`, `_stub.dart`):
// Dart evaluates imports at compile time, so an unconditional `import 'dart:io';`
// breaks Web and Wasm builds even behind `if (kIsWeb)` (and `part` files share
// imports, so they cannot isolate it).
//
// Conditional export picks the native `dart:io` implementation on Android /
// Windows / desktop / VM tests, and the no-op stub on Web.
// Used by `UserSettingsRepository` (user_settings.json) and `ImportPage`
// (disk-path fallback when `PlatformFile.readAsBytes()` fails).
export 'local_file_io_stub.dart'
    if (dart.library.io) 'local_file_io_io.dart';

/// Platform-agnostic handle for reading and writing a persisted local text file.
abstract class LocalFileStore {
  Future<bool> exists();
  Future<String> readAsString();
  Future<void> writeAsString(String content);
}
