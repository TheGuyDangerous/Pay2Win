import 'package:flutter/material.dart';

class AppColors {
  static const Color black = Color(0xFF000000);
  static const Color white = Color(0xFFFFFFFF);
  
  static const Color lightGrey = Color(0xFFE0E0E0);
  static const Color darkGrey = Color(0xFF333333);
  
  static const Color red = Color(0xFFFF0000);
  
  static Color blackTransparent(double opacity) => black.withAlpha((opacity * 255).round());
  static Color whiteTransparent(double opacity) => white.withAlpha((opacity * 255).round());
  
  static const Color dotMatrix = Color(0xFFCCCCCC);
  
  static const Color success = Color(0xFF00FF00);
  static const Color warning = Color(0xFFFFFF00);
  static const Color info = Color(0xFF0000FF);
} 