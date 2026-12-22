import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'app_colors.dart';
import 'app_text.dart';

/// Temas do CLT: claro (padrão) e escuro, montados da mesma [AppPalette].
class AppTheme {
  AppTheme._();

  static ThemeData light() => _build(AppPalette.light, Brightness.light);
  static ThemeData dark() => _build(AppPalette.dark, Brightness.dark);

  /// Barra de status e de navegação do sistema combinando com o tema.
  static SystemUiOverlayStyle overlayFor(Brightness b) {
    final p = b == Brightness.dark ? AppPalette.dark : AppPalette.light;
    final icons = b == Brightness.dark ? Brightness.light : Brightness.dark;
    return SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: icons,
      statusBarBrightness: b, // iOS: brilho do fundo, não dos ícones
      systemNavigationBarColor: p.background,
      systemNavigationBarIconBrightness: icons,
    );
  }

  static ThemeData _build(AppPalette p, Brightness b) {
    final isDark = b == Brightness.dark;
    final scheme = ColorScheme(
      brightness: b,
      // No claro, o ouro puro some no branco: texto e destaques usam o ouro escuro.
      primary: isDark ? p.accent : p.accentText,
      onPrimary: isDark ? p.onAccent : Colors.white,
      secondary: p.accent,
      onSecondary: p.onAccent,
      surface: p.surface,
      onSurface: p.textPrimary,
      onSurfaceVariant: p.textSecondary,
      surfaceContainerHighest: p.surfaceRaised,
      error: p.danger,
      onError: Colors.white,
      outline: p.glassBorder,
      outlineVariant: p.divider,
    );
    final t = AppTextStyles(p);
    final radius = BorderRadius.circular(14);

    return ThemeData(
      useMaterial3: true,
      brightness: b,
      colorScheme: scheme,
      extensions: [p],
      scaffoldBackgroundColor: p.background,
      canvasColor: p.background,
      fontFamily: AppText.body,
      dividerColor: p.divider,
      dividerTheme: DividerThemeData(color: p.divider),
      appBarTheme: AppBarTheme(
        backgroundColor: p.background,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: t.h3,
        foregroundColor: p.textPrimary,
        systemOverlayStyle: overlayFor(b),
      ),
      textTheme: TextTheme(
        headlineMedium: t.h1,
        titleLarge: t.h2,
        titleMedium: t.h3,
        bodyLarge: t.bodyL,
        bodyMedium: t.bodyM,
        bodySmall: t.bodyS,
        labelSmall: t.label,
      ),
      iconTheme: IconThemeData(color: p.textPrimary),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: p.accent,
          foregroundColor: p.onAccent,
          disabledBackgroundColor: p.surfaceRaised,
          disabledForegroundColor: p.textMuted,
          minimumSize: const Size.fromHeight(52),
          textStyle: AppText.button,
          shape: RoundedRectangleBorder(borderRadius: radius),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: p.textPrimary,
          backgroundColor: p.glassFill,
          side: BorderSide(color: p.glassBorder),
          minimumSize: const Size.fromHeight(52),
          textStyle: AppText.button,
          shape: RoundedRectangleBorder(borderRadius: radius),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(foregroundColor: p.accentText, minimumSize: const Size(44, 44)),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(minimumSize: const Size(44, 44)),
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: SegmentedButton.styleFrom(
          backgroundColor: Colors.transparent,
          foregroundColor: p.textPrimary,
          selectedBackgroundColor: p.accent,
          selectedForegroundColor: p.onAccent,
          side: BorderSide(color: p.glassBorder),
          minimumSize: const Size(44, 46),
          textStyle: AppText.bodyM.copyWith(fontWeight: FontWeight.w500),
        ),
      ),
      inputDecorationTheme: InputDecorationThemeData(
        filled: true,
        fillColor: p.glassFill,
        labelStyle: t.bodyS,
        floatingLabelStyle: TextStyle(color: p.accentText),
        hintStyle: t.bodyS,
        helperStyle: t.bodyS.copyWith(fontSize: 12),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: radius,
          borderSide: BorderSide(color: p.glassBorder),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: radius,
          borderSide: BorderSide(color: p.glassBorder),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: radius,
          borderSide: BorderSide(color: p.accentText),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: radius,
          borderSide: BorderSide(color: p.expense),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: radius,
          borderSide: BorderSide(color: p.expense, width: 1.5),
        ),
        errorStyle: TextStyle(color: p.expense),
      ),
      textSelectionTheme: TextSelectionThemeData(
        cursorColor: p.accentText,
        selectionHandleColor: p.accentText,
        selectionColor: p.accent.withValues(alpha: 0.4),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: Colors.transparent,
        selectedColor: p.accent,
        side: BorderSide(color: p.glassBorder),
        labelStyle: AppText.bodyS.copyWith(color: p.textPrimary),
        secondaryLabelStyle: AppText.bodyS.copyWith(color: p.onAccent, fontWeight: FontWeight.w600),
        shape: const StadiumBorder(),
        showCheckmark: false,
      ),
      checkboxTheme: CheckboxThemeData(
        fillColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? p.accent : Colors.transparent,
        ),
        checkColor: WidgetStatePropertyAll(p.onAccent),
        side: BorderSide(color: p.textMuted, width: 1.5),
      ),
      // Barras: ouro da moeda (no claro, o tom do aro, que aparece sobre o cinza).
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: isDark ? p.accent : AppColors.goldDeep,
        linearTrackColor: p.surfaceRaised,
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: p.surface,
        surfaceTintColor: Colors.transparent,
        titleTextStyle: t.h3,
        contentTextStyle: AppText.bodyM.copyWith(color: p.textSecondary),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      ),
      datePickerTheme: DatePickerThemeData(
        backgroundColor: p.surface,
        surfaceTintColor: Colors.transparent,
        headerBackgroundColor: p.surface,
        headerForegroundColor: p.textPrimary,
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: p.surface,
        surfaceTintColor: Colors.transparent,
        textStyle: t.bodyM,
        shape: RoundedRectangleBorder(borderRadius: radius),
      ),
      // Aviso flutuante invertido: escuro no tema claro, folha no tema escuro.
      snackBarTheme: SnackBarThemeData(
        backgroundColor: isDark ? p.surfaceRaised : AppPalette.dark.surface,
        contentTextStyle: AppText.bodyM.copyWith(color: AppPalette.dark.textPrimary),
        actionTextColor: AppColors.gold,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: radius),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: p.surface,
        surfaceTintColor: Colors.transparent,
        modalBarrierColor: isDark ? Colors.black54 : Colors.black38,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
      ),
    );
  }
}
