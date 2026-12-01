import 'package:flutter/material.dart';

import '../models/food_item.dart';
import '../theme/app_theme.dart';
import '../theme/category_style.dart';
import '../utils/format.dart';
import 'app_card.dart';
import 'macro_pill.dart';

/// Card for one food: icon, name, serving size, calories and macro pills.
/// Also reused (without [onTap]) as the live preview on the admin page.
class FoodCard extends StatelessWidget {
  const FoodCard({super.key, required this.food, this.onTap});

  final FoodItem food;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final color = categoryColor(food.category);

    return AppCard(
      onTap: onTap,
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(categoryIcon(food.category), color: color),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  food.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.title,
                ),
                const SizedBox(height: 2),
                Text(food.servingSize, style: AppText.caption),
                const SizedBox(height: 8),
                MacroPillRow(
                  protein: food.protein,
                  carbs: food.carbs,
                  fat: food.fat,
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                fmtInt(food.calories),
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textPrimary,
                ),
              ),
              const Text('kcal', style: AppText.caption),
              if (onTap != null) ...[
                const SizedBox(height: 6),
                const Icon(
                  Icons.add_circle_rounded,
                  color: AppColors.neon,
                  size: 24,
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}
