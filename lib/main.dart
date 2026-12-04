import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'routes.dart';
import 'state/app_state.dart';
import 'theme/app_theme.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  // Light status-bar icons over the dark UI.
  SystemChrome.setSystemUIOverlayStyle(
    SystemUiOverlayStyle.light.copyWith(statusBarColor: Colors.transparent),
  );
  runApp(const MacroForgeApp());
}

/// Root widget. Owns the single [AppState] and exposes it to the whole tree
/// through [AppScope] (an InheritedNotifier, so no extra packages are needed).
class MacroForgeApp extends StatefulWidget {
  const MacroForgeApp({super.key});

  @override
  State<MacroForgeApp> createState() => _MacroForgeAppState();
}

class _MacroForgeAppState extends State<MacroForgeApp> {
  final AppState _state = AppState();

  @override
  void dispose() {
    _state.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AppScope(
      notifier: _state,
      child: MaterialApp(
        title: 'MacroForge',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.dark(),
        darkTheme: AppTheme.dark(),
        themeMode: ThemeMode.dark,
        // '/' resolves to the goal onboarding page (see Routes.generate).
        onGenerateRoute: (settings) => Routes.generate(settings, _state),
      ),
    );
  }
}
