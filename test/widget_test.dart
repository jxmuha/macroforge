import 'package:flutter_test/flutter_test.dart';
import 'package:macroforge/main.dart';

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
}
