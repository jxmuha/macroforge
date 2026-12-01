import 'package:flutter/material.dart';

import '../models/food_item.dart';
import '../theme/app_theme.dart';
import '../utils/format.dart';
import 'gradient_button.dart';
import 'macro_pill.dart';

/// Opens the quantity picker as a modal bottom sheet.
/// Resolves with the chosen number of servings, or null if dismissed.
Future<double?> showServingSheet(
  BuildContext context, {
  required FoodItem food,
  double initialServings = 1,
  String confirmLabel = 'Add to Log',
}) {
  return showModalBottomSheet<double>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.surface,
    showDragHandle: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (context) => _ServingSheet(
      food: food,
      initialServings: initialServings,
      confirmLabel: confirmLabel,
    ),
  );
}

class _ServingSheet extends StatefulWidget {
  const _ServingSheet({
    required this.food,
    required this.initialServings,
    required this.confirmLabel,
  });

  final FoodItem food;
  final double initialServings;
  final String confirmLabel;

  @override
  State<_ServingSheet> createState() => _ServingSheetState();
}

class _ServingSheetState extends State<_ServingSheet> {
  static const List<double> _quick = [0.5, 1, 1.5, 2, 3];
  static const double _step = 0.25;
  static const double _min = 0.25;
  static const double _max = 20;

  late double _servings = widget.initialServings;

  void _set(double value) =>
      setState(() => _servings = value.clamp(_min, _max).toDouble());

  @override
  Widget build(BuildContext context) {
    final food = widget.food;
    final kcal = food.calories * _servings;

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(food.name, style: AppText.h2),
            const SizedBox(height: 2),
            Text('1 serving = ${food.servingSize}', style: AppText.caption),
            const SizedBox(height: 20),

            // Stepper: − 1.5 +
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                _RoundButton(
                  icon: Icons.remove_rounded,
                  onPressed: _servings > _min ? () => _set(_servings - _step) : null,
                ),
                SizedBox(
                  width: 120,
                  child: Column(
                    children: [
                      Text(
                        fmtNum(_servings),
                        style: const TextStyle(
                          fontSize: 40,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -1,
                        ),
                      ),
                      Text(
                        _servings == 1 ? 'serving' : 'servings',
                        style: AppText.caption,
                      ),
                    ],
                  ),
                ),
                _RoundButton(
                  icon: Icons.add_rounded,
                  onPressed: _servings < _max ? () => _set(_servings + _step) : null,
                ),
              ],
            ),
            const SizedBox(height: 16),

            // Quick-pick chips
            Wrap(
              spacing: 8,
              runSpacing: 8,
              alignment: WrapAlignment.center,
              children: [
                for (final q in _quick)
                  ChoiceChip(
                    label: Text('${fmtNum(q)}×'),
                    selected: _servings == q,
                    onSelected: (_) => _set(q),
                    showCheckmark: false,
                    backgroundColor: AppColors.surfaceAlt,
                    selectedColor: AppColors.neon,
                    side: BorderSide.none,
                    labelStyle: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: _servings == q
                          ? AppColors.onAccent
                          : AppColors.textPrimary,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 20),

            // Live totals for the chosen quantity
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.surfaceAlt,
                borderRadius: BorderRadius.circular(AppRadius.card),
              ),
              child: Row(
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        fmtInt(kcal),
                        style: const TextStyle(
                          fontSize: 26,
                          fontWeight: FontWeight.w800,
                          color: AppColors.neon,
                        ),
                      ),
                      const Text('kcal', style: AppText.caption),
                    ],
                  ),
                  const Spacer(),
                  MacroPillRow(
                    protein: food.protein * _servings,
                    carbs: food.carbs * _servings,
                    fat: food.fat * _servings,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            GradientButton(
              label: widget.confirmLabel,
              icon: Icons.check_rounded,
              onPressed: () => Navigator.of(context).pop(_servings),
            ),
          ],
        ),
      ),
    );
  }
}

class _RoundButton extends StatelessWidget {
  const _RoundButton({required this.icon, required this.onPressed});

  final IconData icon;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return IconButton.filled(
      onPressed: onPressed,
      icon: Icon(icon),
      style: IconButton.styleFrom(
        backgroundColor: AppColors.surfaceAlt,
        foregroundColor: AppColors.textPrimary,
        disabledBackgroundColor: AppColors.surfaceAlt,
        disabledForegroundColor: AppColors.textMuted,
        fixedSize: const Size(48, 48),
      ),
    );
  }
}
