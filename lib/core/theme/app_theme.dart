import 'package:material_ui/material_ui.dart';

/// Bảng màu & Theme phong cách Soft Pastel Glass (Lavender / Blush Pink / Matte Black Pill).
class AppTheme {
  const AppTheme._();

  // Giữ lại các hằng màu cũ để tương thích mã nguồn hiện hữu
  static const Color hutechBlue = Color(0xFF5B6CF6);
  static const Color hutechBlueDark = Color(0xFF3E4DD1);
  static const Color matteBlack = Color(0xFF141519);
  static const Color softCanvasLight = Color(0xFFF3F1FA);
  static const Color softCanvasDark = Color(0xFF11131C);

  // Pastel gradients lấy cảm hứng từ layout mẫu
  static const Color pastelPinkStart = Color(0xFFFFE4EE);
  static const Color pastelPinkEnd = Color(0xFFFFC9DD);
  static const Color pastelBlueStart = Color(0xFFE6EAFF);
  static const Color pastelBlueEnd = Color(0xFFD2DBFF);
  static const Color pastelPeachStart = Color(0xFFFFE8DF);
  static const Color pastelPeachEnd = Color(0xFFFFD3C3);
  static const Color pastelMintStart = Color(0xFFE2FBE8);
  static const Color pastelMintEnd = Color(0xFFC5F4D2);

  static const Color pastelBlueBar = Color(0xFFB5C2FF);
  static const Color pastelPinkBar = Color(0xFFFFB2CE);

  static const Color ongoingGreen = Color(0xFF15803D);
  static const Color ongoingGreenSurface = Color(0xFFE3FBE9);
  static const Color offlineAmberBg = Color(0xFFFFF3E0);
  static const Color offlineAmberText = Color(0xFFB45309);
  static const Color dayHeaderAccent = Color(0xFF4F46E5);

  /// Nền gradient mềm nhẹ cho toàn màn hình.
  static BoxDecoration pageBackground(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return BoxDecoration(
      gradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: isDark
            ? const [Color(0xFF10121C), Color(0xFF171826), Color(0xFF14131E)]
            : const [Color(0xFFEEEBF9), Color(0xFFF8F4F9), Color(0xFFF7F5F0)],
      ),
    );
  }

  /// Danh sách gradient pastel xoay vòng cho thẻ môn học / khóa học.
  static LinearGradient pastelCardGradient(int index, {bool isDark = false}) {
    if (isDark) {
      final darkPairs = [
        const [Color(0xFF2B2030), Color(0xFF241B29)],
        const [Color(0xFF1E243B), Color(0xFF1A1F33)],
        const [Color(0xFF2E2220), Color(0xFF261C1B)],
      ];
      final pair = darkPairs[index % darkPairs.length];
      return LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: pair,
      );
    }

    final lightPairs = [
      const [pastelPinkStart, pastelPinkEnd],
      const [pastelBlueStart, pastelBlueEnd],
      const [pastelPeachStart, pastelPeachEnd],
    ];
    final pair = lightPairs[index % lightPairs.length];
    return LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: pair,
    );
  }

  static ThemeData get light => _buildTheme(Brightness.light);

  static ThemeData get dark => _buildTheme(Brightness.dark);

  static ThemeData _buildTheme(Brightness brightness) {
    final isDark = brightness == Brightness.dark;
    final colorScheme = ColorScheme.fromSeed(
      seedColor: hutechBlue,
      brightness: brightness,
      primary: isDark ? const Color(0xFF9EA9FF) : matteBlack,
      surface: isDark ? const Color(0xFF1A1D2B) : Colors.white,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: isDark ? softCanvasDark : softCanvasLight,
      appBarTheme: AppBarTheme(
        centerTitle: false,
        elevation: 0,
        scrolledUnderElevation: 0,
        backgroundColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        foregroundColor: isDark ? Colors.white : matteBlack,
        titleTextStyle: TextStyle(
          color: isDark ? Colors.white : matteBlack,
          fontSize: 20,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.3,
        ),
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        color: isDark
            ? const Color(0xFF1D2030)
            : Colors.white.withValues(alpha: 0.92),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(22),
          side: BorderSide(
            color: isDark
                ? Colors.white.withValues(alpha: 0.08)
                : Colors.white.withValues(alpha: 0.95),
          ),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: isDark ? const Color(0xFF1D2030) : Colors.white,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(
            color: isDark
                ? Colors.white.withValues(alpha: 0.12)
                : const Color(0xFFE5E7EB),
          ),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(
            color: isDark
                ? Colors.white.withValues(alpha: 0.12)
                : const Color(0xFFE5E7EB),
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(
            color: isDark ? const Color(0xFF9EA9FF) : matteBlack,
            width: 1.5,
          ),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: isDark ? const Color(0xFF6366F1) : matteBlack,
          foregroundColor: Colors.white,
          minimumSize: const Size.fromHeight(50),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(999),
          ),
          textStyle: const TextStyle(
            fontSize: 15.5,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(999),
          ),
        ),
      ),
      chipTheme: ChipThemeData(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(999),
        ),
        side: BorderSide.none,
        backgroundColor: isDark ? const Color(0xFF25293C) : Colors.white,
        selectedColor: isDark ? const Color(0xFF6366F1) : matteBlack,
        labelStyle: TextStyle(
          color: isDark ? Colors.white : matteBlack,
          fontWeight: FontWeight.w600,
          fontSize: 13,
        ),
        secondaryLabelStyle: const TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.w600,
          fontSize: 13,
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        height: 70,
        backgroundColor: isDark
            ? const Color(0xFF191C2A)
            : Colors.white.withValues(alpha: 0.94),
        surfaceTintColor: Colors.transparent,
        indicatorColor: isDark ? const Color(0xFF313654) : pastelBlueStart,
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return TextStyle(
            fontSize: 12,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            color: selected
                ? (isDark ? Colors.white : matteBlack)
                : (isDark ? Colors.white60 : const Color(0xFF6B7280)),
          );
        }),
      ),
    );
  }
}
