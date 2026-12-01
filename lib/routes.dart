import 'package:flutter/material.dart';

import 'screens/admin_food_addition_page.dart';
import 'screens/admin_login_page.dart';
import 'screens/food_selection_page.dart';
import 'screens/main_user_page.dart';
import 'screens/sign_up_page.dart';
import 'state/app_state.dart';

/// Central place for route names, route construction (with a shared
/// fade + slide transition) and a few navigation helpers.
class Routes {
  Routes._();

  static const String signUp = '/';
  static const String main = '/main';
  static const String food = '/food';
  static const String adminLogin = '/admin-login';
  static const String adminFood = '/admin-food';

  /// Builds the page for [settings]. Simple guards keep the flow sane:
  /// user pages need a signed-up user, the admin page needs authentication.
  static Route<dynamic> generate(RouteSettings settings, AppState state) {
    final Widget page;
    switch (settings.name) {
      case main:
        page = state.user == null ? const SignUpPage() : const MainUserPage();
        break;
      case food:
        page = state.user == null
            ? const SignUpPage()
            : const FoodSelectionPage();
        break;
      case adminLogin:
        page = const AdminLoginPage();
        break;
      case adminFood:
        page = state.isAdmin
            ? const AdminFoodAdditionPage()
            : const AdminLoginPage();
        break;
      case signUp:
      default:
        page = const SignUpPage();
    }
    return _fadeSlide<dynamic>(page, settings);
  }

  static PageRoute<T> _fadeSlide<T>(Widget page, RouteSettings settings) {
    return PageRouteBuilder<T>(
      settings: settings,
      transitionDuration: const Duration(milliseconds: 320),
      reverseTransitionDuration: const Duration(milliseconds: 260),
      pageBuilder: (context, animation, secondaryAnimation) => page,
      transitionsBuilder: (context, animation, secondaryAnimation, child) {
        final curved = CurvedAnimation(
          parent: animation,
          curve: Curves.easeOutCubic,
          reverseCurve: Curves.easeInCubic,
        );
        return FadeTransition(
          opacity: curved,
          child: SlideTransition(
            position: Tween<Offset>(
              begin: const Offset(0.06, 0),
              end: Offset.zero,
            ).animate(curved),
            child: child,
          ),
        );
      },
    );
  }

  /// Pops if possible, otherwise lands on the dashboard (or sign-up).
  static void back(BuildContext context) {
    final nav = Navigator.of(context);
    if (nav.canPop()) {
      nav.pop();
    } else {
      nav.pushReplacementNamed(_home(context));
    }
  }

  /// Clears the stack and shows the dashboard (or sign-up if no user yet).
  static void toHome(BuildContext context) {
    Navigator.of(context).pushNamedAndRemoveUntil(
      _home(context),
      (route) => false,
    );
  }

  static String _home(BuildContext context) =>
      AppScope.read(context).user != null ? main : signUp;
}
