import 'package:flutter/material.dart';

import 'app_theme.dart';

/// Accent colour for a food category.
Color categoryColor(String category) {
  switch (category) {
    case 'Proteins':
      return AppColors.protein;
    case 'Carbs':
      return AppColors.carbs;
    case 'Fats':
      return AppColors.fat;
    case 'Batch Meals':
      return AppColors.sky;
    default:
      return AppColors.textMuted;
  }
}

/// Icon for a food category.
IconData categoryIcon(String category) {
  switch (category) {
    case 'Proteins':
      return Icons.egg_alt_rounded;
    case 'Carbs':
      return Icons.rice_bowl_rounded;
    case 'Fats':
      return Icons.water_drop_rounded;
    case 'Batch Meals':
      return Icons.restaurant_rounded;
    default:
      return Icons.fastfood_rounded;
  }
}
