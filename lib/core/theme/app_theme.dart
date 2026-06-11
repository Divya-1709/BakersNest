import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'app_colors.dart';

class AppTheme {
  AppTheme._();

  static ThemeData get light => _buildTheme(Brightness.light);
  static ThemeData get dark  => _buildTheme(Brightness.dark);

  static ThemeData _buildTheme(Brightness brightness) {
    final isLight = brightness == Brightness.light;

    final colorScheme = ColorScheme(
      brightness:          brightness,
      primary:             AppColors.caramel,
      onPrimary:           isLight ? AppColors.inkLight  : AppColors.inkLight,
      primaryContainer:    isLight ? AppColors.caramelLight : AppColors.caramelDark,
      onPrimaryContainer:  isLight ? AppColors.inkLight  : AppColors.ink2Dark,
      secondary:           isLight ? AppColors.ink2Light : AppColors.ink2Dark,
      onSecondary:         isLight ? AppColors.surfaceLight : AppColors.surfaceDark,
      secondaryContainer:  isLight ? AppColors.surfaceAltLight : AppColors.surfaceAltDark,
      onSecondaryContainer:isLight ? AppColors.inkLight  : AppColors.inkDark,
      surface:             isLight ? AppColors.surfaceLight  : AppColors.surfaceDark,
      onSurface:           isLight ? AppColors.inkLight  : AppColors.inkDark,
      surfaceContainerHighest: isLight ? AppColors.surfaceAltLight : AppColors.surfaceAltDark,
      onSurfaceVariant:    isLight ? AppColors.ink2Light : AppColors.ink2Dark,
      outline:             isLight ? AppColors.mutedLight : AppColors.mutedDark,
      outlineVariant:      isLight ? AppColors.borderLight : AppColors.borderDark,
      error:               AppColors.error,
      onError:             Colors.white,
      errorContainer:      isLight ? AppColors.errorBg : AppColors.errorBgDark,
      onErrorContainer:    AppColors.error,
      shadow:              Colors.transparent,
      scrim:               Colors.transparent,
    );

    final base = GoogleFonts.jostTextTheme();

    return ThemeData(
      useMaterial3:     true,
      colorScheme:      colorScheme,
      scaffoldBackgroundColor: isLight ? AppColors.bgLight : AppColors.bgDark,
      textTheme:        base,

      // AppBar
      appBarTheme: AppBarTheme(
        backgroundColor:  isLight ? AppColors.surfaceLight : AppColors.surfaceDark,
        foregroundColor:  isLight ? AppColors.inkLight     : AppColors.inkDark,
        elevation:        0,
        scrolledUnderElevation: 0,
        centerTitle:      true,
        titleTextStyle: GoogleFonts.cormorantGaramond(
          fontSize: 20,
          fontWeight: FontWeight.w600,
          color: isLight ? AppColors.inkLight : AppColors.inkDark,
        ),
        systemOverlayStyle: isLight
            ? SystemUiOverlayStyle.dark
            : SystemUiOverlayStyle.light,
        surfaceTintColor: Colors.transparent,
        shape: Border(
          bottom: BorderSide(
            color: isLight ? AppColors.borderLight : AppColors.borderDark,
            width: 0.5,
          ),
        ),
      ),

      // BottomNavigationBar
      bottomNavigationBarTheme: BottomNavigationBarThemeData(
        backgroundColor:   isLight ? AppColors.surfaceLight : AppColors.surfaceDark,
        selectedItemColor: AppColors.caramel,
        unselectedItemColor: isLight ? AppColors.mutedLight : AppColors.mutedDark,
        type:              BottomNavigationBarType.fixed,
        elevation:         0,
        selectedLabelStyle: GoogleFonts.jost(fontSize: 10, fontWeight: FontWeight.w500),
        unselectedLabelStyle: GoogleFonts.jost(fontSize: 10),
      ),

      // Cards
      cardTheme: CardThemeData(
        color:        isLight ? AppColors.surfaceLight : AppColors.surfaceDark,
        elevation:    0,
        margin:       EdgeInsets.zero,
        shape:        RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(
            color: isLight ? AppColors.borderLight : AppColors.borderDark,
            width: 0.5,
          ),
        ),
        surfaceTintColor: Colors.transparent,
      ),

      // Input
      inputDecorationTheme: InputDecorationTheme(
        filled:     true,
        fillColor:  isLight ? AppColors.bgLight : AppColors.surfaceAltDark,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(
            color: isLight ? AppColors.borderLight : AppColors.borderDark,
            width: 0.5,
          ),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(
            color: isLight ? AppColors.borderLight : AppColors.borderDark,
            width: 0.5,
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.caramel, width: 1.5),
        ),
        hintStyle: GoogleFonts.jost(
          fontSize: 14,
          color: isLight ? AppColors.hintLight : AppColors.hintDark,
        ),
        labelStyle: GoogleFonts.jost(fontSize: 14),
        prefixIconColor: isLight ? AppColors.mutedLight : AppColors.mutedDark,
      ),

      // ElevatedButton
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor:  AppColors.caramel,
          foregroundColor:  AppColors.inkLight,
          elevation:        0,
          shadowColor:      Colors.transparent,
          padding:    const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
          shape:      RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          textStyle:  GoogleFonts.jost(fontSize: 14, fontWeight: FontWeight.w500),
        ),
      ),

      // OutlinedButton
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: isLight ? AppColors.inkLight : AppColors.inkDark,
          side: BorderSide(
            color: isLight ? AppColors.borderLight : AppColors.borderDark,
            width: 0.5,
          ),
          padding:   const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
          shape:     RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          textStyle: GoogleFonts.jost(fontSize: 14, fontWeight: FontWeight.w500),
        ),
      ),

      // TextButton
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: AppColors.caramel,
          textStyle: GoogleFonts.jost(fontSize: 14, fontWeight: FontWeight.w500),
        ),
      ),

      // Divider
      dividerTheme: DividerThemeData(
        color:     isLight ? AppColors.borderLight : AppColors.borderDark,
        thickness: 0.5,
        space:     0,
      ),

      // Switch
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith(
              (s) => s.contains(WidgetState.selected) ? AppColors.caramel : null,
        ),
        trackColor: WidgetStateProperty.resolveWith(
              (s) => s.contains(WidgetState.selected)
              ? AppColors.caramel.withValues(alpha: 0.3)
              : null,
        ),
      ),

      // Chip
      chipTheme: ChipThemeData(
        backgroundColor: isLight ? AppColors.surfaceAltLight : AppColors.surfaceAltDark,
        selectedColor:   AppColors.caramel.withValues(alpha: 0.15),
        labelStyle: GoogleFonts.jost(fontSize: 12),
        side: BorderSide(
          color: isLight ? AppColors.borderLight : AppColors.borderDark,
          width: 0.5,
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      ),
    );
  }
}