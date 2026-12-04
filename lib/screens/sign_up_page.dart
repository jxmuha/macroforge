import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../api_services.dart';
import '../routes.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../utils/validators.dart';
import '../widgets/app_card.dart';
import '../widgets/app_text_field.dart';
import '../widgets/backdrop.dart';
import '../widgets/gradient_button.dart';

/// Onboarding form: account details + daily calorie / macro targets.
class SignUpPage extends StatefulWidget {
  const SignUpPage({
    super.key,
    this.goal = 'maintain',
    this.heightCm = 175.0,
    this.weightKg = 75.0,
    this.initialCalories = 2400,
    this.initialProtein = 180,
    this.initialCarbs = 240,
    this.initialFat = 80,
    this.initialLoginMode = false,
  });

  final String goal;
  final double heightCm;
  final double weightKg;
  final int initialCalories;
  final int initialProtein;
  final int initialCarbs;
  final int initialFat;
  final bool initialLoginMode;

  @override
  State<SignUpPage> createState() => _SignUpPageState();
}

class _SignUpPageState extends State<SignUpPage> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  late final TextEditingController _calories;
  late final TextEditingController _protein;
  late final TextEditingController _carbs;
  late final TextEditingController _fat;

  /// Once the user edits a macro by hand we stop auto-filling them.
  bool _macrosEdited = false;
  late bool _isLogin;
  bool _loading = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _calories = TextEditingController(text: widget.initialCalories.toString());
    _protein = TextEditingController(text: widget.initialProtein.toString());
    _carbs = TextEditingController(text: widget.initialCarbs.toString());
    _fat = TextEditingController(text: widget.initialFat.toString());
    _isLogin = widget.initialLoginMode;
  }

  @override
  void dispose() {
    for (final c in [
      _name,
      _email,
      _password,
      _calories,
      _protein,
      _carbs,
      _fat
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  /// Suggests a 30% protein / 40% carbs / 30% fat split from the calories.
  void _onCaloriesChanged(String value) {
    if (_macrosEdited) return;
    final kcal = int.tryParse(value);
    if (kcal == null) return;
    _protein.text = (kcal * 0.30 / 4).round().toString();
    _carbs.text = (kcal * 0.40 / 4).round().toString();
    _fat.text = (kcal * 0.30 / 9).round().toString();
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    if (_loading || !(_formKey.currentState?.validate() ?? false)) return;

    final state = AppScope.read(context);
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final profile = _isLogin
          ? await ApiService.loginUser(
              email: _email.text.trim(),
              password: _password.text,
            )
          : await ApiService.registerUser(
              name: _name.text.trim(),
              email: _email.text.trim(),
              password: _password.text,
              calorieTarget: int.parse(_calories.text.trim()),
              proteinTarget: int.parse(_protein.text.trim()),
              carbsTarget: int.parse(_carbs.text.trim()),
              fatTarget: int.parse(_fat.text.trim()),
              goal: widget.goal,
              heightCm: widget.heightCm,
              weightKg: widget.weightKg,
            );
      if (!mounted) return;

      await state.signIn(profile);
      if (!mounted) return;
      // Replace the whole stack so "back" never returns to the form.
      Navigator.of(context)
          .pushNamedAndRemoveUntil(Routes.main, (route) => false);
    } catch (error) {
      if (!mounted) return;
      setState(() => _error = error.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _toggleMode() {
    setState(() {
      _isLogin = !_isLogin;
      _error = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Backdrop(
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 24, 20, 32),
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
                      const SizedBox(height: 28),
                      Text(
                        _isLogin
                            ? 'Welcome\nback.'
                            : 'Forge your\nperfect macros.',
                        style: AppText.h1.copyWith(fontSize: 34),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        _isLogin
                            ? 'Log in to your MacroForge account.'
                            : 'Create your account and set your daily targets.',
                        style: AppText.caption,
                      ),
                      const SizedBox(height: 28),

                      // ---- Account ----
                      if (!_isLogin) ...[
                        _GoalSummary(
                          goal: widget.goal,
                          heightCm: widget.heightCm,
                          weightKg: widget.weightKg,
                          onChange: () =>
                              Navigator.of(context).pushNamedAndRemoveUntil(
                            Routes.onboarding,
                            (route) => false,
                          ),
                        ),
                        const SizedBox(height: 20),
                        AppTextField(
                          controller: _name,
                          label: 'Full name',
                          icon: Icons.person_rounded,
                          keyboardType: TextInputType.name,
                          autofillHints: const [AutofillHints.name],
                          validator: (v) => Validators.required(v, 'Name'),
                        ),
                        const SizedBox(height: 14),
                      ],
                      AppTextField(
                        controller: _email,
                        label: 'Email',
                        icon: Icons.mail_rounded,
                        keyboardType: TextInputType.emailAddress,
                        autofillHints: const [AutofillHints.email],
                        validator: Validators.email,
                      ),
                      const SizedBox(height: 14),
                      AppTextField(
                        controller: _password,
                        label: 'Password',
                        icon: Icons.lock_rounded,
                        obscure: true,
                        validator: Validators.password,
                      ),

                      // ---- Targets ----
                      if (!_isLogin) ...[
                        const SizedBox(height: 28),
                        const Text('DAILY TARGETS', style: AppText.label),
                        const SizedBox(height: 12),
                        AppTextField(
                          controller: _calories,
                          label: 'Calories',
                          icon: Icons.bolt_rounded,
                          suffixText: 'kcal',
                          keyboardType: TextInputType.number,
                          inputFormatters: [
                            FilteringTextInputFormatter.digitsOnly
                          ],
                          onChanged: _onCaloriesChanged,
                          validator: (v) => Validators.intRange(
                            v,
                            800,
                            6000,
                            message: 'Enter 800–6000 kcal',
                          ),
                        ),
                        const SizedBox(height: 14),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: _macroField(_protein, 'Protein'),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: _macroField(_carbs, 'Carbs'),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: _macroField(_fat, 'Fat', last: true),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        const Text(
                          'Macros auto-fill at 30% protein / 40% carbs / 30% fat '
                          'until you edit them.',
                          style: AppText.caption,
                        ),
                      ],

                      if (_error != null) ...[
                        const SizedBox(height: 20),
                        Text(
                          _error!,
                          style: const TextStyle(color: AppColors.danger),
                        ),
                      ],
                      const SizedBox(height: 28),
                      GradientButton(
                        label: _loading
                            ? (_isLogin
                                ? 'Logging in...'
                                : 'Creating account...')
                            : (_isLogin ? 'Log In' : 'Create Account'),
                        icon: _loading ? null : Icons.arrow_forward_rounded,
                        onPressed: _loading ? null : _submit,
                      ),

                      const SizedBox(height: 12),
                      Center(
                        child: TextButton(
                          onPressed: _toggleMode,
                          child: Text(
                            _isLogin
                                ? 'Need an account? Sign up'
                                : 'Already have an account? Log in',
                          ),
                        ),
                      ),

                      // ---- Admin link ----
                      const SizedBox(height: 20),
                      Center(
                        child: Wrap(
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            const Text('Are you an admin?',
                                style: AppText.caption),
                            TextButton(
                              onPressed: () => Navigator.of(context)
                                  .pushNamed(Routes.adminLogin),
                              child: const Text('Admin Login'),
                            ),
                          ],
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

  /// Compact grams field used for protein / carbs / fat.
  Widget _macroField(TextEditingController controller, String label,
      {bool last = false}) {
    return AppTextField(
      controller: controller,
      label: label,
      suffixText: 'g',
      keyboardType: TextInputType.number,
      textInputAction: last ? TextInputAction.done : TextInputAction.next,
      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
      onChanged: (_) => _macrosEdited = true,
      validator: (v) => Validators.intRange(v, 0, 1000),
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

class _GoalSummary extends StatelessWidget {
  const _GoalSummary({
    required this.goal,
    required this.heightCm,
    required this.weightKg,
    required this.onChange,
  });

  final String goal;
  final double heightCm;
  final double weightKg;
  final VoidCallback onChange;

  @override
  Widget build(BuildContext context) {
    final goalLabel = switch (goal) {
      'lose' => 'Lose Weight',
      'gain' => 'Gain Weight',
      _ => 'Maintain Weight',
    };
    return AppCard(
      padding: const EdgeInsets.fromLTRB(14, 12, 8, 12),
      child: Row(
        children: [
          const Icon(Icons.track_changes_rounded, color: AppColors.neon),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              '$goalLabel · ${heightCm.toStringAsFixed(0)} cm · '
              '${weightKg.toStringAsFixed(1)} kg',
              style: AppText.body,
            ),
          ),
          TextButton(
            onPressed: onChange,
            child: const Text('Change'),
          ),
        ],
      ),
    );
  }
}
