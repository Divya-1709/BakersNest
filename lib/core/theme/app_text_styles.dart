import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'app_colors.dart';

class AppTextStyles {
  AppTextStyles._();

  // ── Display / Brand (Cormorant Garamond) ───────────────
  static TextStyle displayLarge(BuildContext context) =>
      GoogleFonts.cormorantGaramond(
        fontSize: 36,
        fontWeight: FontWeight.w700,
        color: Theme.of(context).colorScheme.onSurface,
        letterSpacing: 0.5,
        height: 1.1,
      );

  static TextStyle displayMedium(BuildContext context) =>
      GoogleFonts.cormorantGaramond(
        fontSize: 28,
        fontWeight: FontWeight.w600,
        color: Theme.of(context).colorScheme.onSurface,
        letterSpacing: 0.3,
        height: 1.2,
      );

  static TextStyle displaySmall(BuildContext context) =>
      GoogleFonts.cormorantGaramond(
        fontSize: 22,
        fontWeight: FontWeight.w600,
        color: Theme.of(context).colorScheme.onSurface,
        height: 1.2,
      );

  static TextStyle sectionTitle(BuildContext context) =>
      GoogleFonts.cormorantGaramond(
        fontSize: 18,
        fontWeight: FontWeight.w600,
        color: Theme.of(context).colorScheme.onSurface,
      );

  // ── UI Text (Jost) ─────────────────────────────────────
  static TextStyle labelLarge(BuildContext context) =>
      GoogleFonts.jost(
        fontSize: 14,
        fontWeight: FontWeight.w500,
        color: Theme.of(context).colorScheme.onSurface,
        letterSpacing: 0.1,
      );

  static TextStyle labelMedium(BuildContext context) =>
      GoogleFonts.jost(
        fontSize: 12,
        fontWeight: FontWeight.w500,
        color: Theme.of(context).colorScheme.onSurface,
        letterSpacing: 0.1,
      );

  static TextStyle labelSmall(BuildContext context) =>
      GoogleFonts.jost(
        fontSize: 11,
        fontWeight: FontWeight.w400,
        color: Theme.of(context).colorScheme.onSurface,
        letterSpacing: 0.08,
      );

  static TextStyle bodyMedium(BuildContext context) =>
      GoogleFonts.jost(
        fontSize: 14,
        fontWeight: FontWeight.w400,
        color: Theme.of(context).colorScheme.onSurfaceVariant,
        height: 1.5,
      );

  static TextStyle bodySmall(BuildContext context) =>
      GoogleFonts.jost(
        fontSize: 12,
        fontWeight: FontWeight.w400,
        color: Theme.of(context).colorScheme.onSurfaceVariant,
        height: 1.4,
      );

  static TextStyle caption(BuildContext context) =>
      GoogleFonts.jost(
        fontSize: 10,
        fontWeight: FontWeight.w400,
        color: Theme.of(context).colorScheme.outline,
        letterSpacing: 0.12,
      );

  static TextStyle overline(BuildContext context) =>
      GoogleFonts.jost(
        fontSize: 10,
        fontWeight: FontWeight.w500,
        color: AppColors.caramel,
        letterSpacing: 0.16,
      );

  static TextStyle buttonText(BuildContext context) =>
      GoogleFonts.jost(
        fontSize: 14,
        fontWeight: FontWeight.w500,
        letterSpacing: 0.06,
      );

  static TextStyle price(BuildContext context) =>
      GoogleFonts.jost(
        fontSize: 16,
        fontWeight: FontWeight.w600,
        color: AppColors.caramel,
        letterSpacing: 0.02,
      );
}