import 'package:flutter_test/flutter_test.dart';
import 'package:macroforge/main.dart';
import 'package:macroforge/models/user_profile.dart';
import 'package:macroforge/state/app_state.dart';

void main() {
  testWidgets('App opens on the sign-up page', (tester) async {
    await tester.pumpWidget(const MacroForgeApp());
    await tester.pumpAndSettle();

    expect(find.text('Create Account'), findsOneWidget);
    expect(find.text('Admin Login'), findsOneWidget);
  });

  testWidgets('Existing users can switch to the login form', (tester) async {
    await tester.pumpWidget(const MacroForgeApp());
    await tester.pumpAndSettle();

    final loginLink = find.text('Already have an account? Log in');
    await tester.ensureVisible(loginLink);
    await tester.tap(loginLink);
    await tester.pumpAndSettle();

    expect(find.text('Log In'), findsOneWidget);
    expect(find.text('Full name'), findsNothing);
    expect(find.text('DAILY TARGETS'), findsNothing);
  });

  test('Signing in does not create a demo food log', () {
    final state = AppState();
    const profile = UserProfile(
      name: 'New User',
      email: 'new@example.com',
      calorieTarget: 2400,
      proteinTarget: 180,
      carbsTarget: 240,
      fatTarget: 80,
    );

    state.signIn(profile);

    expect(state.foods, isEmpty);
    expect(state.logEntries, isEmpty);
  });
}
