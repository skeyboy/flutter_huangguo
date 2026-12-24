import 'package:material_ui/material_ui.dart';

/// 设计令牌：清爽白底 + 品牌红 + 沉浸黑场（对齐短剧内容产品视觉语言）。
///
/// 详细规范见 `docs/04-design-style.md`。
class AppColors {
  AppColors._();

  /// 品牌主红：选中态、主操作、进度条、强调数字。
  static const brand = Color(0xFFFF4A3D);
  static const brandPressed = Color(0xFFE03A2E);
  static const brandSoft = Color(0xFFFFEFED);

  /// 次级强调色：评分、热度、排行徽标。
  static const amber = Color(0xFFFF9F1C);

  // 浅色中性色阶（刻意保持中性灰，避免 M3 种子色生成的粉调）
  static const lightBg = Color(0xFFFFFFFF);
  static const lightSurfaceLow = Color(0xFFF7F8FA);
  static const lightSurface = Color(0xFFF1F3F6);
  static const lightSurfaceHigh = Color(0xFFE9ECF0);
  static const lightSurfaceHighest = Color(0xFFE2E5EA);
  static const lightText = Color(0xFF17181A);
  static const lightTextVariant = Color(0xFF878D96);
  static const lightOutline = Color(0xFFB4B9C2);
  static const lightOutlineVariant = Color(0xFFEDEFF2);

  // 深色中性色阶
  static const darkBg = Color(0xFF0E0F12);
  static const darkSurfaceLow = Color(0xFF16181C);
  static const darkSurface = Color(0xFF1C1F24);
  static const darkSurfaceHigh = Color(0xFF24272E);
  static const darkSurfaceHighest = Color(0xFF2E323A);
  static const darkText = Color(0xFFF3F4F6);
  static const darkTextVariant = Color(0xFF989EA8);
  static const darkOutline = Color(0xFF6E747E);
  static const darkOutlineVariant = Color(0xFF262A30);

  /// 沉浸播放场（播放器 / 刷短剧始终深色）
  static const stage = Color(0xFF0B0C0E);
  static const stageElevated = Color(0xFF16171A);
}

/// 圆角令牌
class AppRadius {
  AppRadius._();

  static const double pill = 999;
  static const double card = 12;
  static const double banner = 16;
  static const double sheet = 22;
  static const double dialog = 20;
  static const double button = 999;
}

/// 间距令牌
class AppSpacing {
  AppSpacing._();

  /// 页面左右安全边距
  static const double page = 12;

  /// 分区之间/分区标题上下留白
  static const double section = 16;
}

/// 应用主题（浅色/深色/跟随系统）
class AppTheme {
  static ThemeData light() => _build(Brightness.light);
  static ThemeData dark() => _build(Brightness.dark);

  static ColorScheme _scheme(Brightness brightness) {
    final isDark = brightness == Brightness.dark;
    return ColorScheme(
      brightness: brightness,
      primary: isDark ? const Color(0xFFFF6154) : AppColors.brand,
      onPrimary: Colors.white,
      primaryContainer: isDark ? const Color(0xFF451A15) : AppColors.brandSoft,
      onPrimaryContainer:
          isDark ? const Color(0xFFFFB4AA) : AppColors.brandPressed,
      secondary: AppColors.amber,
      onSecondary: Colors.white,
      secondaryContainer:
          isDark ? const Color(0xFF3D2A0B) : const Color(0xFFFFF3DF),
      onSecondaryContainer:
          isDark ? const Color(0xFFFFD8A0) : const Color(0xFF8A5200),
      tertiary: isDark ? const Color(0xFFB7C4FF) : const Color(0xFF4B5FD6),
      onTertiary: Colors.white,
      tertiaryContainer:
          isDark ? const Color(0xFF1F2A5C) : const Color(0xFFEEF1FF),
      onTertiaryContainer:
          isDark ? const Color(0xFFD7DEFF) : const Color(0xFF3546B0),
      error: isDark ? const Color(0xFFFF6B6B) : const Color(0xFFE5484D),
      onError: Colors.white,
      errorContainer:
          isDark ? const Color(0xFF4A1717) : const Color(0xFFFFEFEF),
      onErrorContainer:
          isDark ? const Color(0xFFFFC9C9) : const Color(0xFFB42318),
      surface: isDark ? AppColors.darkBg : AppColors.lightBg,
      onSurface: isDark ? AppColors.darkText : AppColors.lightText,
      surfaceContainerLowest:
          isDark ? const Color(0xFF0A0B0D) : Colors.white,
      surfaceContainerLow:
          isDark ? AppColors.darkSurfaceLow : AppColors.lightSurfaceLow,
      surfaceContainer:
          isDark ? AppColors.darkSurface : AppColors.lightSurface,
      surfaceContainerHigh:
          isDark ? AppColors.darkSurfaceHigh : AppColors.lightSurfaceHigh,
      surfaceContainerHighest:
          isDark ? AppColors.darkSurfaceHighest : AppColors.lightSurfaceHighest,
      onSurfaceVariant:
          isDark ? AppColors.darkTextVariant : AppColors.lightTextVariant,
      outline: isDark ? AppColors.darkOutline : AppColors.lightOutline,
      outlineVariant:
          isDark ? AppColors.darkOutlineVariant : AppColors.lightOutlineVariant,
      shadow: Colors.black,
      scrim: Colors.black,
      inverseSurface:
          isDark ? const Color(0xFFF3F4F6) : const Color(0xFF23262B),
      onInverseSurface:
          isDark ? const Color(0xFF17181A) : const Color(0xFFF7F8FA),
      inversePrimary:
          isDark ? AppColors.brand : const Color(0xFFFF8C84),
    );
  }

  static ThemeData _build(Brightness brightness) {
    final scheme = _scheme(brightness);
    final surface = scheme.surface;
    final onSurface = scheme.onSurface;

    final base = ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: scheme,
    );

    return base.copyWith(
      scaffoldBackgroundColor: surface,
      canvasColor: surface,
      splashColor: scheme.primary.withValues(alpha: 0.06),
      highlightColor: Colors.transparent,
      appBarTheme: AppBarTheme(
        centerTitle: false,
        elevation: 0,
        scrolledUnderElevation: 0,
        backgroundColor: surface,
        surfaceTintColor: Colors.transparent,
        foregroundColor: onSurface,
        titleSpacing: 16,
        titleTextStyle: TextStyle(
          fontSize: 22,
          fontWeight: FontWeight.w800,
          letterSpacing: 0.2,
          color: onSurface,
        ),
      ),
      bottomNavigationBarTheme: BottomNavigationBarThemeData(
        backgroundColor: surface,
        selectedItemColor: scheme.primary,
        unselectedItemColor: scheme.onSurfaceVariant,
        type: BottomNavigationBarType.fixed,
        elevation: 0,
        selectedLabelStyle: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700),
        unselectedLabelStyle: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w500),
        showUnselectedLabels: true,
      ),
      tabBarTheme: TabBarThemeData(
        labelColor: onSurface,
        unselectedLabelColor: scheme.onSurfaceVariant,
        labelStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
        unselectedLabelStyle:
            const TextStyle(fontSize: 15, fontWeight: FontWeight.w500),
        indicatorSize: TabBarIndicatorSize.label,
        dividerColor: Colors.transparent,
        indicator: UnderlineTabIndicator(
          borderSide: BorderSide(width: 3, color: scheme.primary),
          insets: const EdgeInsets.symmetric(horizontal: 12),
          borderRadius: BorderRadius.circular(2),
        ),
      ),
      cardTheme: CardThemeData(
        color: scheme.surfaceContainerLow,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
        ),
      ),
      dividerTheme: DividerThemeData(
        color: scheme.outlineVariant,
        thickness: 0.6,
        space: 0.6,
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.dialog),
        ),
        titleTextStyle: TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.w700,
          color: onSurface,
        ),
        contentTextStyle: TextStyle(
          fontSize: 14,
          height: 1.5,
          color: scheme.onSurfaceVariant,
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: surface,
        modalBackgroundColor: surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        modalElevation: 0,
        dragHandleColor: scheme.outlineVariant,
        shape: const RoundedRectangleBorder(
          borderRadius:
              BorderRadius.vertical(top: Radius.circular(AppRadius.sheet)),
        ),
        clipBehavior: Clip.antiAlias,
      ),
      chipTheme: ChipThemeData(
        backgroundColor: scheme.surfaceContainerLow,
        selectedColor: scheme.primary,
        disabledColor: scheme.surfaceContainerLow,
        showCheckmark: false,
        elevation: 0,
        pressElevation: 0,
        labelStyle: TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w500,
          color: onSurface,
        ),
        shape: const StadiumBorder(),
      ),
      inputDecorationTheme: InputDecorationThemeData(
        filled: true,
        fillColor: scheme.surfaceContainerLow,
        hintStyle: TextStyle(fontSize: 14, color: scheme.onSurfaceVariant),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.pill),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.pill),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.pill),
          borderSide: BorderSide(color: scheme.primary, width: 1.2),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: scheme.inverseSurface,
        elevation: 0,
        contentTextStyle: TextStyle(
          fontSize: 13.5,
          color: scheme.onInverseSurface,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        insetPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(0, 44),
          padding: const EdgeInsets.symmetric(horizontal: 20),
          shape: const StadiumBorder(),
          textStyle: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(0, 44),
          padding: const EdgeInsets.symmetric(horizontal: 20),
          shape: const StadiumBorder(),
          side: BorderSide(color: scheme.outlineVariant),
          textStyle: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          shape: const StadiumBorder(),
          textStyle: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      listTileTheme: ListTileThemeData(
        iconColor: scheme.onSurfaceVariant,
        titleTextStyle: TextStyle(
          fontSize: 15,
          fontWeight: FontWeight.w500,
          color: onSurface,
        ),
        subtitleTextStyle: TextStyle(
          fontSize: 12,
          color: scheme.onSurfaceVariant,
        ),
        minLeadingWidth: 20,
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: scheme.primary,
      ),
      visualDensity: VisualDensity.standard,
    );
  }
}
