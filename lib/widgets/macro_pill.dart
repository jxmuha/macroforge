import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import '../utils/format.dart';

/// Tiny coloured "P 31g" tag used on food cards and log rows.
class MacroPill extends StatelessWidget {
  const MacroPill({
    super.key,
    required this.letter,
    required this.grams,
    required this.color,
  });

  final String letter;
  final double grams;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        '$letter ${fmtNum(grams)}g',
        style: TextStyle(
          color: color,
          fontSize: 12,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

/// Convenience row of the three macro pills.
class MacroPillRow extends StatelessWidget {
  const MacroPillRow({
    super.key,
    required this.protein,
    required this.carbs,
    required this.fat,
  });

  final double protein;
  final double carbs;
  final double fat;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 6,
      runSpacing: 6,
      children: [
        MacroPill(letter: 'P', grams: protein, color: AppColors.protein),
        MacroPill(letter: 'C', grams: carbs, color: AppColors.carbs),
        MacroPill(letter: 'F', grams: fat, color: AppColors.fat),
      ],
    );
  }
}
