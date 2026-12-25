import 'package:flutter/material.dart';

class ThemeController {
  static final ValueNotifier<ThemeMode> mode =
      ValueNotifier<ThemeMode>(ThemeMode.light);

  static Future<void> load(Future<bool> Function() readDarkMode) async {
    final dark = await readDarkMode();
    mode.value = dark ? ThemeMode.dark : ThemeMode.light;
  }

  static Future<void> setDark(
    bool enabled,
    Future<void> Function(bool enabled) save,
  ) async {
    await save(enabled);
    mode.value = enabled ? ThemeMode.dark : ThemeMode.light;
  }
}
