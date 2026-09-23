import "package:flutter/material.dart";

import "package:allypay_app/app/theme/app_colors.dart";

/// Temas claro e escuro da AllyPay (Material 3, seed âmbar).
abstract final class AppTheme {
  static ThemeData get light {
    final scheme = ColorScheme.fromSeed(seedColor: AppColors.ambarClaro, brightness: Brightness.light).copyWith(
      primary: AppColors.ambarClaro,
      surface: AppColors.fundoClaro,
      surfaceContainerLowest: AppColors.superficieClara,
    );
    return _base(scheme, SemanticColors.light);
  }

  static ThemeData get dark {
    final scheme = ColorScheme.fromSeed(seedColor: AppColors.ambarEscuro, brightness: Brightness.dark).copyWith(
      primary: AppColors.ambarEscuro,
      surface: AppColors.fundoEscuro,
      surfaceContainerLowest: AppColors.superficieEscura,
    );
    return _base(scheme, SemanticColors.dark);
  }

  static ThemeData _base(ColorScheme scheme, SemanticColors semanticColors) {
    final tema = ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: scheme.surface,
      extensions: [semanticColors],
      appBarTheme: AppBarTheme(
        backgroundColor: scheme.surface,
        foregroundColor: scheme.onSurface,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(color: scheme.onSurface, fontSize: 22, fontWeight: FontWeight.w700),
      ),
      cardTheme: CardThemeData(
        color: scheme.surfaceContainerLowest,
        elevation: 0,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        margin: EdgeInsets.zero,
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: scheme.surfaceContainerLowest,
        indicatorColor: scheme.primary.withValues(alpha: 0.18),
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: scheme.primary,
        foregroundColor: scheme.onPrimary,
      ),
      buttonTheme: const ButtonThemeData(alignedDropdown: true),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: scheme.surfaceContainerLowest,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: scheme.outlineVariant),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: scheme.outlineVariant),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: scheme.primary, width: 2),
        ),
      ),
    );

    return tema.copyWith(snackBarTheme: _snackBar(tema));
  }

  /// Escuro: superfície elevada, em vez do bloco claro do padrão invertido do
  /// Material 3. Claro: o invertido já contrasta com o fundo off-white.
  static SnackBarThemeData _snackBar(ThemeData tema) {
    final scheme = tema.colorScheme;
    final escuro = scheme.brightness == Brightness.dark;

    // O tema substitui o estilo padrão inteiro, e o tamanho da fonte só entra no
    // `Theme.of`. Localizar aqui reproduz o mesmo bodyMedium da tela.
    final corpo = ThemeData.localize(tema, tema.typography.englishLike).textTheme.bodyMedium;

    return SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: escuro ? BorderSide(color: scheme.outlineVariant) : BorderSide.none,
      ),
      backgroundColor: escuro ? scheme.surfaceContainerHighest : scheme.inverseSurface,
      contentTextStyle: corpo?.copyWith(color: escuro ? scheme.onSurface : scheme.onInverseSurface),
      actionTextColor: escuro ? scheme.primary : scheme.inversePrimary,
    );
  }
}
