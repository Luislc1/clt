import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'app_colors.dart';
import 'app_text.dart';

/// Temas do CLT (mídia kit v2): claro (padrão) e escuro "black piano", da mesma [AppPalette].
class AppTheme {
  AppTheme._();

  static ThemeData light() => _build(AppPalette.light, Brightness.light);
  static ThemeData dark() => _build(AppPalette.dark, Brightness.dark);

  /// Raio dos botões grandes.
  static const buttonRadius = 18.0;

  /// Barra de status e de navegação do sistema combinando com o tema.
  static SystemUiOverlayStyle overlayFor(Brightness b) {
    final p = b == Brightness.dark ? AppPalette.dark : AppPalette.light;
    final icons = b == Brightness.dark ? Brightness.light : Brightness.dark;
    return SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: icons,
      statusBarBrightness: b, // iOS: brilho do fundo, não dos ícones
      systemNavigationBarColor: p.navFill,
      systemNavigationBarIconBrightness: icons,
    );
  }

  /// Barras do sistema sobre a tela de gravação (sempre escura).
  static const voiceOverlay = SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.light,
    statusBarBrightness: Brightness.dark,
    systemNavigationBarColor: AppColors.voiceBackground,
    systemNavigationBarIconBrightness: Brightness.light,
  );

  static ThemeData _build(AppPalette p, Brightness b) {
    final isDark = b == Brightness.dark;
    final scheme = ColorScheme(
      brightness: b,
      // Destaques do Material (calendário, seleção): tinta no claro, ouro no escuro.
      primary: isDark ? p.accent : p.ink,
      onPrimary: isDark ? p.onAccent : p.onInk,
      secondary: p.accent,
      onSecondary: p.onAccent,
      surface: p.surface,
      onSurface: p.textPrimary,
      onSurfaceVariant: p.textSecondary,
      surfaceContainerHighest: p.surfaceRaised,
      surfaceContainerHigh: p.surface,
      surfaceContainer: p.surface,
      error: p.danger,
      onError: Colors.white,
      outline: p.border,
      outlineVariant: p.divider,
    );
    final t = AppTextStyles(p);
    final radius = BorderRadius.circular(buttonRadius);
    final fieldRadius = BorderRadius.circular(16);
    OutlineInputBorder field(Color c, [double w = 1]) => OutlineInputBorder(
      borderRadius: fieldRadius,
      borderSide: BorderSide(color: c, width: w),
    );

    return ThemeData(
      useMaterial3: true,
      brightness: b,
      colorScheme: scheme,
      extensions: [p],
      scaffoldBackgroundColor: p.background,
      canvasColor: p.background,
      fontFamily: AppText.body,
      dividerColor: p.divider,
      dividerTheme: DividerThemeData(color: p.divider, thickness: 1, space: 1),
      appBarTheme: AppBarTheme(
        backgroundColor: p.background,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: t.h2,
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
      // Principal: amarelo da moeda. Desativado: cinza, com o texto dizendo o que falta.
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: p.accent,
          foregroundColor: p.onAccent,
          disabledBackgroundColor: p.surfaceDisabled,
          disabledForegroundColor: p.textMuted,
          minimumSize: const Size.fromHeight(54),
          textStyle: AppText.button,
          shape: RoundedRectangleBorder(borderRadius: radius),
          elevation: 0,
        ),
      ),
      // Secundário: fundo claro com borda.
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: p.textPrimary,
          backgroundColor: p.surface,
          disabledForegroundColor: p.textMuted,
          side: BorderSide(color: p.border),
          minimumSize: const Size.fromHeight(54),
          textStyle: AppText.button,
          shape: RoundedRectangleBorder(borderRadius: radius),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: p.accentText,
          minimumSize: const Size(44, 44),
          textStyle: AppText.bodyM.copyWith(fontWeight: FontWeight.w600),
        ),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(minimumSize: const Size(44, 44)),
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: SegmentedButton.styleFrom(
          backgroundColor: p.surfaceRaised,
          foregroundColor: p.textSecondary,
          selectedBackgroundColor: p.ink,
          selectedForegroundColor: p.onInk,
          side: BorderSide(color: p.border),
          minimumSize: const Size(44, 46),
          textStyle: AppText.bodyM.copyWith(fontWeight: FontWeight.w600),
        ),
      ),
      inputDecorationTheme: InputDecorationThemeData(
        filled: true,
        fillColor: p.surfaceRaised,
        labelStyle: t.bodyS,
        floatingLabelStyle: TextStyle(color: p.textSecondary),
        hintStyle: t.bodyM.copyWith(color: p.textMuted),
        helperStyle: t.bodyS.copyWith(fontSize: 12),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
        border: field(Colors.transparent),
        enabledBorder: field(Colors.transparent),
        focusedBorder: field(isDark ? p.accent : p.ink, 1.5),
        errorBorder: field(p.alertBorder),
        focusedErrorBorder: field(p.alertText, 1.5),
        errorStyle: TextStyle(color: p.alertText),
      ),
      textSelectionTheme: TextSelectionThemeData(
        cursorColor: isDark ? p.accent : AppColors.goldDeep,
        selectionHandleColor: isDark ? p.accent : AppColors.goldDeep,
        selectionColor: p.accent.withValues(alpha: 0.4),
      ),
      // Chips: selecionado em tinta com texto branco; os outros brancos com borda.
      chipTheme: ChipThemeData(
        color: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? p.ink : p.surface,
        ),
        side: WidgetStateBorderSide.resolveWith(
          (s) => BorderSide(color: s.contains(WidgetState.selected) ? p.ink : p.border),
        ),
        labelStyle: AppText.bodyL.copyWith(
          color: p.textPrimary,
          fontSize: 14,
          fontWeight: FontWeight.w500,
        ),
        secondaryLabelStyle: AppText.bodyL.copyWith(
          color: p.onInk,
          fontSize: 14,
          fontWeight: FontWeight.w600,
        ),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
        shape: const StadiumBorder(),
        showCheckmark: false,
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? p.onAccent : p.textMuted,
        ),
        trackColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? p.accent : p.surfaceRaised,
        ),
        trackOutlineColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? p.accent : p.border,
        ),
      ),
      checkboxTheme: CheckboxThemeData(
        fillColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? p.ink : Colors.transparent,
        ),
        checkColor: WidgetStatePropertyAll(p.onInk),
        side: BorderSide(color: p.textMuted, width: 1.5),
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: isDark ? p.accent : p.ink,
        linearTrackColor: p.surfaceRaised,
        circularTrackColor: Colors.transparent,
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: p.surface,
        surfaceTintColor: Colors.transparent,
        titleTextStyle: t.h3,
        contentTextStyle: AppText.bodyM.copyWith(color: p.textSecondary),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
      ),
      datePickerTheme: DatePickerThemeData(
        backgroundColor: p.surface,
        surfaceTintColor: Colors.transparent,
        headerBackgroundColor: p.surface,
        headerForegroundColor: p.textPrimary,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: p.surface,
        surfaceTintColor: Colors.transparent,
        textStyle: t.bodyM,
        shape: RoundedRectangleBorder(borderRadius: fieldRadius),
      ),
      // Aviso flutuante no cartão escuro (tinta no claro).
      snackBarTheme: SnackBarThemeData(
        backgroundColor: p.night,
        contentTextStyle: AppText.bodyM.copyWith(color: p.onNight, fontWeight: FontWeight.w500),
        actionTextColor: AppColors.gold,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: fieldRadius),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: p.surface,
        surfaceTintColor: Colors.transparent,
        modalBarrierColor: isDark ? Colors.black87 : const Color(0x6610201A),
        dragHandleColor: p.border,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
        ),
      ),
      listTileTheme: ListTileThemeData(
        iconColor: p.textSecondary,
        titleTextStyle: t.bodyM.copyWith(fontWeight: FontWeight.w600),
        subtitleTextStyle: t.bodyS,
      ),
    );
  }
}
