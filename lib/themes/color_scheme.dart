import 'package:flutter/material.dart';

class AppLightPalette {
  AppLightPalette._();

  static const bg = Color(0xFFF8F9FA);     // Soft background
  static const primary = Color(0xFF44A09F); // Teal
  static const secondary = Color(0xFFEDC115); // Mustard Yellow
  static const surface = Colors.white; // Surface
  static const text = Color(0xFF1E293B); // Dark text
  static const textLight = Color(0xFF64748B); // Slate text
  static const error = Color(0xFFE63946); // Error Red
}

class AppDarkPalette {
  AppDarkPalette._();

  static const bg = Color(0xFF0F172A); // Deep Slate
  static const primary = Color(0xFF4EE6E5); // Bright Teal
  static const secondary = Color(0xFFFBE065); // Bright Mustard Yellow
  static const surface = Color(0xFF1E293B); // Surface
  static const text = Color(0xFFF8FAFC); // Light text
  static const textDark = Color(0xFF94A3B8); // Slate text
  static const error = Color(0xFFEF4444); // Error Red
}

const ColorScheme lightColorScheme = ColorScheme(
  primary: AppLightPalette.primary,
  onPrimary: Colors.white,
  primaryContainer: AppLightPalette.primary,
  onPrimaryContainer: Colors.white,
  secondary: AppLightPalette.secondary,
  onSecondary: Colors.black,
  secondaryContainer: AppLightPalette.secondary,
  onSecondaryContainer: Colors.black,
  tertiary: AppLightPalette.textLight,
  onTertiary: Colors.white,
  background: AppLightPalette.bg,
  onBackground: AppLightPalette.text,
  error: AppLightPalette.error,
  onError: Colors.white,
  surface: AppLightPalette.surface,
  onSurface: AppLightPalette.text,
  outline: AppLightPalette.textLight,
  brightness: Brightness.light,
);

const ColorScheme darkColorScheme = ColorScheme(
  primary: AppDarkPalette.primary,
  onPrimary: Colors.black,
  primaryContainer: AppDarkPalette.primary,
  onPrimaryContainer: Colors.black,
  secondary: AppDarkPalette.secondary,
  onSecondary: Colors.black,
  secondaryContainer: AppDarkPalette.secondary,
  onSecondaryContainer: Colors.black,
  tertiary: AppDarkPalette.textDark,
  onTertiary: Colors.black,
  background: AppDarkPalette.bg,
  onBackground: AppDarkPalette.text,
  error: AppDarkPalette.error,
  onError: Colors.black,
  surface: AppDarkPalette.surface,
  onSurface: AppDarkPalette.text,
  outline: AppDarkPalette.textDark,
  brightness: Brightness.dark,
);
