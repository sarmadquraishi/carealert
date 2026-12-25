import 'package:carealert/services/session_service.dart';
import 'package:carealert/services/settings_service.dart';
import 'package:carealert/theme/theme_controller.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('dark mode preference is stored and updates the theme controller', () async {
    final settings = SettingsService(MemorySessionStore());
    expect(await settings.darkModeEnabled(), isFalse);

    await ThemeController.setDark(true, settings.setDarkMode);
    expect(await settings.darkModeEnabled(), isTrue);
    expect(ThemeController.mode.value, ThemeMode.dark);

    await ThemeController.setDark(false, settings.setDarkMode);
    expect(await settings.darkModeEnabled(), isFalse);
    expect(ThemeController.mode.value, ThemeMode.light);
  });
}
