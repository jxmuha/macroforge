import 'package:flutter/material.dart';

import '../api_services.dart';
import '../routes.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../utils/validators.dart';
import '../widgets/app_card.dart';
import '../widgets/app_text_field.dart';
import '../widgets/backdrop.dart';
import '../widgets/gradient_button.dart';

/// Admin gate: Admin ID + passcode, then on to the food-addition page.
class AdminLoginPage extends StatefulWidget {
  const AdminLoginPage({super.key});

  @override
  State<AdminLoginPage> createState() => _AdminLoginPageState();
}

class _AdminLoginPageState extends State<AdminLoginPage> {
  static const Gradient _adminGradient = LinearGradient(
    colors: [AppColors.orange, Color(0xFFFFB35C)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  final _formKey = GlobalKey<FormState>();
  final _id = TextEditingController();
  final _passcode = TextEditingController();
  bool _loading = false;
  String? _error;

  @override
  void dispose() {
    _id.dispose();
    _passcode.dispose();
    super.dispose();
  }

  Future<void> _authenticate() async {
    FocusScope.of(context).unfocus();
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final state = AppScope.read(context);
    final navigator = Navigator.of(context);
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final token = await ApiService.loginAdmin(
        adminId: _id.text.trim(),
        passcode: _passcode.text,
      );
      if (!mounted) return;
      state.adminLogin(token);
      // Replace the login page so "back" from the admin page skips it.
      navigator.pushReplacementNamed(Routes.adminFood);
    } catch (error) {
      if (!mounted) return;
      setState(() => _error = error.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final signedIn = AppScope.of(context).user != null;

    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        scrolledUnderElevation: 0,
        leading: IconButton(
          tooltip: 'Back',
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
          onPressed: () => Routes.back(context),
        ),
      ),
      body: Backdrop(
        glow: AppColors.orange,
        alignment: Alignment.topCenter,
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            child: Align(
              alignment: Alignment.topCenter,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 520),
                child: Form(
                  key: _formKey,
                  child: Column(
                    children: [
                      const _ShieldHeader(),
                      const SizedBox(height: 24),
                      const Text('Admin Portal', style: AppText.h1),
                      const SizedBox(height: 6),
                      const Text(
                        'Restricted area. Authorised personnel only.',
                        style: AppText.caption,
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 28),
                      AppTextField(
                        controller: _id,
                        label: 'Admin ID',
                        icon: Icons.badge_rounded,
                        validator: (v) => Validators.required(v, 'Admin ID'),
                      ),
                      const SizedBox(height: 14),
                      AppTextField(
                        controller: _passcode,
                        label: 'Passcode',
                        icon: Icons.lock_rounded,
                        obscure: true,
                        textInputAction: TextInputAction.done,
                        onSubmitted: (_) => _authenticate(),
                        validator: (v) => Validators.required(v, 'Passcode'),
                      ),
                      if (_error != null) ...[
                        const SizedBox(height: 14),
                        _ErrorBanner(message: _error!),
                      ],
                      const SizedBox(height: 24),
                      GradientButton(
                        label: _loading
                            ? 'Authenticating…'
                            : 'Authenticate & Enter',
                        icon: _loading ? null : Icons.verified_user_rounded,
                        gradient: _adminGradient,
                        onPressed: _loading ? null : _authenticate,
                      ),
                      const SizedBox(height: 20),
                      const _DemoHint(),
                      const SizedBox(height: 12),
                      TextButton.icon(
                        onPressed: () => Routes.back(context),
                        icon: const Icon(Icons.arrow_back_rounded, size: 18),
                        label: Text(
                          signedIn ? 'Back to dashboard' : 'Back to sign up',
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
}

/// Glowing shield with a lock inside.
class _ShieldHeader extends StatelessWidget {
  const _ShieldHeader();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 104,
      height: 104,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: AppColors.surface,
        border: Border.all(color: AppColors.orange.withValues(alpha: 0.5)),
        boxShadow: [
          BoxShadow(
            color: AppColors.orange.withValues(alpha: 0.30),
            blurRadius: 36,
            spreadRadius: 2,
          ),
        ],
      ),
      child: const Stack(
        alignment: Alignment.center,
        children: [
          Icon(Icons.shield_rounded, size: 64, color: AppColors.orange),
          Icon(Icons.lock_rounded, size: 26, color: AppColors.onAccent),
        ],
      ),
    );
  }
}

class _ErrorBanner extends StatelessWidget {
  const _ErrorBanner({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.danger.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(color: AppColors.danger.withValues(alpha: 0.5)),
      ),
      child: Row(
        children: [
          const Icon(Icons.error_outline_rounded,
              color: AppColors.danger, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(
                color: AppColors.danger,
                fontWeight: FontWeight.w600,
                fontSize: 13.5,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Prototype-only reminder of the demo credentials.
class _DemoHint extends StatelessWidget {
  const _DemoHint();

  @override
  Widget build(BuildContext context) {
    return const AppCard(
      color: AppColors.surfaceAlt,
      child: Row(
        children: [
          Icon(Icons.info_outline_rounded, color: AppColors.textMuted),
          SizedBox(width: 12),
          Expanded(
            child: Text(
              'Demo credentials\n'
              'Admin ID: ${AppState.adminId}\n'
              'Passcode: ${AppState.adminPasscode}',
              style: AppText.caption,
            ),
          ),
        ],
      ),
    );
  }
}
