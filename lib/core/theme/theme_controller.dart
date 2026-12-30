import 'package:material_ui/material_ui.dart';

class ThemeController extends ValueNotifier<ThemeMode> {
  ThemeController([super.value = ThemeMode.system]);

  void setThemeMode(ThemeMode mode) {
    if (value != mode) {
      value = mode;
    }
  }

  void toggleLightDark(Brightness platformBrightness) {
    final isCurrentlyDark = switch (value) {
      ThemeMode.dark => true,
      ThemeMode.light => false,
      ThemeMode.system => platformBrightness == Brightness.dark,
    };
    value = isCurrentlyDark ? ThemeMode.light : ThemeMode.dark;
  }
}
