import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../routes.dart';
import '../theme/app_theme.dart';
import '../utils/calorie_calculator.dart';
import '../widgets/app_card.dart';
import '../widgets/app_text_field.dart';
import '../widgets/backdrop.dart';
import '../widgets/gradient_button.dart';

class GoalOnboardingPage extends StatefulWidget {
  const GoalOnboardingPage({super.key});

  @override
  State<GoalOnboardingPage> createState() => _GoalOnboardingPageState();
}

class _GoalOnboardingPageState extends State<GoalOnboardingPage> {
  final _formKey = GlobalKey<FormState>();
  final _height = TextEditingController(text: '175');
  final _weight = TextEditingController(text: '75');
  String _goal = 'maintain';

  @override
  void dispose() {
    _height.dispose();
    _weight.dispose();
    super.dispose();
  }

  double? get _heightCm => double.tryParse(_height.text.trim());
  double? get _weightKg => double.tryParse(_weight.text.trim());

  CalorieTargets? get _targets {
    final height = _heightCm;
    final weight = _weightKg;
    if (height == null ||
        weight == null ||
        height < 100 ||
        height > 250 ||
        weight < 30 ||
        weight > 350) {
      return null;
    }
    return calculateCalorieTargets(
      goal: _goal,
      heightCm: height,
      weightKg: weight,
    );
  }

  void _continue() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final height = _heightCm!;
    final weight = _weightKg!;
    final targets = calculateCalorieTargets(
      goal: _goal,
      heightCm: height,
      weightKg: weight,
    );
    Navigator.of(context).pushNamed(
      Routes.signUp,
      arguments: SignUpArguments(
        goal: _goal,
        heightCm: height,
        weightKg: weight,
        initialCalories: targets.calories,
        initialProtein: targets.protein,
        initialCarbs: targets.carbs,
        initialFat: targets.fat,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final targets = _targets;
    return Scaffold(
      body: Backdrop(
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 24, 20, 28),
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            child: Align(
              alignment: Alignment.topCenter,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 520),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const _Brand(),
                      const SizedBox(height: 32),
                      Text(
                        'Build a plan\nthat fits you.',
                        style: AppText.h1.copyWith(fontSize: 36),
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'Choose your goal to get a personalized daily target.',
                        style: AppText.caption,
                      ),
                      const SizedBox(height: 28),
                      const Text('YOUR GOAL', style: AppText.label),
                      const SizedBox(height: 12),
                      Column(
                        children: [
                          _GoalCard(
                            title: 'Lose Weight',
                            detail: 'A steady calorie deficit',
                            icon: Icons.trending_down_rounded,
                            selected: _goal == 'lose',
                            onTap: () => setState(() => _goal = 'lose'),
                          ),
                          const SizedBox(height: 10),
                          _GoalCard(
                            title: 'Maintain Weight',
                            detail: 'Stay close to your current weight',
                            icon: Icons.swap_horiz_rounded,
                            selected: _goal == 'maintain',
                            onTap: () => setState(() => _goal = 'maintain'),
                          ),
                          const SizedBox(height: 10),
                          _GoalCard(
                            title: 'Gain Weight',
                            detail: 'A gradual calorie surplus',
                            icon: Icons.trending_up_rounded,
                            selected: _goal == 'gain',
                            onTap: () => setState(() => _goal = 'gain'),
                          ),
                        ],
                      ),
                      const SizedBox(height: 24),
                      const Text('YOUR MEASUREMENTS', style: AppText.label),
                      const SizedBox(height: 12),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: AppTextField(
                              controller: _height,
                              label: 'Height (cm)',
                              icon: Icons.height_rounded,
                              suffixText: 'cm',
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                decimal: true,
                              ),
                              inputFormatters: [
                                FilteringTextInputFormatter.allow(
                                  RegExp(r'[0-9.]'),
                                ),
                              ],
                              onChanged: (_) => setState(() {}),
                              validator: (value) => _decimalRange(
                                value,
                                100,
                                250,
                                'Enter 100–250 cm',
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: AppTextField(
                              controller: _weight,
                              label: 'Weight (kg)',
                              icon: Icons.monitor_weight_outlined,
                              suffixText: 'kg',
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                decimal: true,
                              ),
                              inputFormatters: [
                                FilteringTextInputFormatter.allow(
                                  RegExp(r'[0-9.]'),
                                ),
                              ],
                              onChanged: (_) => setState(() {}),
                              validator: (value) => _decimalRange(
                                value,
                                30,
                                350,
                                'Enter 30–350 kg',
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 20),
                      _TargetPreview(targets: targets),
                      const SizedBox(height: 22),
                      GradientButton(
                        label: 'Continue to Sign Up',
                        icon: Icons.arrow_forward_rounded,
                        onPressed: _continue,
                      ),
                      const SizedBox(height: 8),
                      Center(
                        child: TextButton(
                          onPressed: () => Navigator.of(context).pushNamed(
                            Routes.signUp,
                            arguments: const SignUpArguments(
                              initialLoginMode: true,
                            ),
                          ),
                          child: const Text(
                            'Already have an account? Log in',
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  String? _decimalRange(
    String? value,
    double min,
    double max,
    String message,
  ) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) return 'Required';
    final number = double.tryParse(text);
    if (number == null || !number.isFinite) return 'Numbers only';
    if (number < min || number > max) return message;
    return null;
  }
}

class _GoalCard extends StatelessWidget {
  const _GoalCard({
    required this.title,
    required this.detail,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  final String title;
  final String detail;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final accent = selected ? AppColors.neon : AppColors.textMuted;
    return Semantics(
      button: true,
      selected: selected,
      label: title,
      child: AppCard(
        onTap: onTap,
        borderColor: selected ? AppColors.neon : AppColors.border,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
        child: Row(
          children: [
            Icon(icon, color: accent),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: AppText.title),
                  const SizedBox(height: 2),
                  Text(detail, style: AppText.caption),
                ],
              ),
            ),
            Icon(
              selected
                  ? Icons.radio_button_checked_rounded
                  : Icons.radio_button_off_rounded,
              color: accent,
            ),
          ],
        ),
      ),
    );
  }
}

class _TargetPreview extends StatelessWidget {
  const _TargetPreview({required this.targets});

  final CalorieTargets? targets;

  @override
  Widget build(BuildContext context) {
    final calculated = targets;
    return AppCard(
      padding: const EdgeInsets.all(18),
      gradient: const LinearGradient(
        colors: [AppColors.surfaceAlt, AppColors.surface],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('DAILY TARGET PREVIEW', style: AppText.label),
          const SizedBox(height: 12),
          if (calculated == null)
            const Text(
              'Enter valid height and weight to preview your targets.',
              style: AppText.caption,
            )
          else ...[
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  '${calculated.calories}',
                  style: AppText.h1.copyWith(
                    color: AppColors.neon,
                    fontSize: 32,
                  ),
                ),
                const Padding(
                  padding: EdgeInsets.only(left: 7, bottom: 5),
                  child: Text('kcal / day', style: AppText.caption),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _MacroChip('Protein', calculated.protein, AppColors.protein),
                _MacroChip('Carbs', calculated.carbs, AppColors.carbs),
                _MacroChip('Fat', calculated.fat, AppColors.fat),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _MacroChip extends StatelessWidget {
  const _MacroChip(this.label, this.grams, this.color);

  final String label;
  final int grams;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        '$label $grams g',
        style: TextStyle(color: color, fontWeight: FontWeight.w700),
      ),
    );
  }
}

class _Brand extends StatelessWidget {
  const _Brand();

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            gradient: AppColors.accent,
            borderRadius: BorderRadius.circular(14),
            boxShadow: [
              BoxShadow(
                color: AppColors.neon.withValues(alpha: 0.35),
                blurRadius: 18,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: const Icon(
            Icons.local_fire_department_rounded,
            color: AppColors.onAccent,
          ),
        ),
        const SizedBox(width: 12),
        const Text('MacroForge', style: AppText.h2),
      ],
    );
  }
}
