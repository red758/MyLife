import 'package:flutter/material.dart';

class AppColors{
  static const Color warmCream=Color(0xFFF5EBDD); //Main bg and surfaces
  static const Color deepNavy=Color(0xFF142238); //Primary text, buttons and navigations
  static const Color warmGold=Color(0xFFC78325); //Small highlights
  static const Color softSand=Color(0xFFD9C7AD); //Borders and surfaces
  static const Color charcoal=Color(0xFF171717); //Photo viewer background
  static const Color beetroot=Color(0xFF6B1D3A); //Default cover color when no photo is present
}

ThemeData buildAppTheme(){
  return ThemeData(
    scaffoldBackgroundColor: AppColors.warmCream,
    dividerColor: AppColors.softSand,
    colorScheme: const ColorScheme.light(
      primary: AppColors.deepNavy,
      onPrimary: AppColors.warmCream,
      secondary: AppColors.warmGold,
      surface: AppColors.warmCream,
      onSurface: AppColors.deepNavy,
      outline: AppColors.softSand,
    ),
    bottomNavigationBarTheme: const BottomNavigationBarThemeData(
      backgroundColor: AppColors.warmCream,
      selectedItemColor: AppColors.deepNavy,
      unselectedItemColor: AppColors.deepNavy,
    ),
  );
}