import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:macroforge/api_services.dart';
import 'package:macroforge/main.dart';
import 'package:macroforge/models/food_item.dart';
import 'package:macroforge/models/user_profile.dart';
import 'package:macroforge/state/app_state.dart';
import 'package:macroforge/widgets/food_card.dart';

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

  test('Food image URL is optional and decoded when present', () {
    final food = FoodItem.fromJson({
      'id': 1,
      'name': 'Chicken',
      'category': 'Proteins',
      'serving_size': '100 g',
      'calories': 165,
      'protein': 31,
      'carbs': 0,
      'fat': 3.6,
      'image_url': 'assets/foods/chicken.jpg',
    });

    expect(food.imageUrl, 'assets/foods/chicken.jpg');
    expect(
      FoodItem.fromJson({
        'id': 2,
        'name': 'Egg',
        'category': 'Proteins',
        'serving_size': '1 large',
        'calories': 78,
        'protein': 6.3,
        'carbs': 0.6,
        'fat': 5.3,
      }).imageUrl,
      isNull,
    );
  });

  test('Uploaded food image paths resolve relative to the API', () {
    expect(
      ApiService.imageUri('uploads/photo.jpg').path,
      endsWith('/uploads/photo.jpg'),
    );
  });

  testWidgets('Food cards show their bundled photo', (tester) async {
    const food = FoodItem(
      id: 'chicken',
      name: 'Chicken',
      category: 'Proteins',
      servingSize: '100 g',
      calories: 165,
      protein: 31,
      carbs: 0,
      fat: 3.6,
      imageUrl: 'assets/foods/chicken.jpg',
    );

    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(body: FoodCard(food: food)),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(Image), findsOneWidget);
  });
}
