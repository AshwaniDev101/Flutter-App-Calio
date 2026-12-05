import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:window_manager/window_manager.dart';

import '../../database/shared_preference/layout_preferences.dart';
import 'platform_helper.dart';

/// Listens to native desktop window resize, maximize, unmaximize, and close events
/// and persists the geometry and state to [SharedPreferences].
class DesktopWindowHandler extends WindowListener {
  static final DesktopWindowHandler instance = DesktopWindowHandler._();
  DesktopWindowHandler._();

  SharedPreferences? _prefs;
  Timer? _resizeDebounce;
  bool _isInitialized = false;

  Future<void> init(SharedPreferences prefs) async {
    _prefs = prefs;
    if (_isInitialized || !PlatformHelper.isNativeDesktop) return;

    windowManager.addListener(this);
    _isInitialized = true;
  }

  void dispose() {
    _resizeDebounce?.cancel();
    _resizeDebounce = null;
    if (_isInitialized) {
      windowManager.removeListener(this);
      _isInitialized = false;
    }
  }

  /// Immediately flushes current window size and maximized status to preferences.
  Future<void> flushWindowState() async {
    _resizeDebounce?.cancel();
    _resizeDebounce = null;

    if (_isInitialized && _prefs != null) {
      final layoutPrefs = LayoutPreferences(_prefs!);
      final isMax = await windowManager.isMaximized();
      await layoutPrefs.setWindowMaximized(isMax);

      if (!isMax && !await windowManager.isMinimized()) {
        final size = await windowManager.getSize();
        await layoutPrefs.setWindowSize(size.width, size.height);
      }
    }
  }

  void _debounceWindowSizeSave() {
    _resizeDebounce?.cancel();
    _resizeDebounce = Timer(const Duration(milliseconds: 600), () async {
      if (_isInitialized && _prefs != null) {
        if (await windowManager.isMaximized() || await windowManager.isMinimized()) {
          return;
        }
        final size = await windowManager.getSize();
        final layoutPrefs = LayoutPreferences(_prefs!);
        await layoutPrefs.setWindowSize(size.width, size.height);
      }
    });
  }

  @override
  void onWindowResize() {
    _debounceWindowSizeSave();
  }

  @override
  void onWindowResized() {
    _debounceWindowSizeSave();
  }

  @override
  void onWindowMaximize() async {
    if (_isInitialized && _prefs != null) {
      final layoutPrefs = LayoutPreferences(_prefs!);
      await layoutPrefs.setWindowMaximized(true);
    }
  }

  @override
  void onWindowUnmaximize() async {
    if (_isInitialized && _prefs != null) {
      final layoutPrefs = LayoutPreferences(_prefs!);
      await layoutPrefs.setWindowMaximized(false);
      _debounceWindowSizeSave();
    }
  }

  @override
  void onWindowClose() async {
    await flushWindowState();
  }
}
