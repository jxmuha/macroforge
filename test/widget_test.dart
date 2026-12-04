import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:macroforge/api_services.dart';
import 'package:macroforge/main.dart';
import 'package:macroforge/models/food_item.dart';
import 'package:macroforge/models/user_profile.dart';
import 'package:macroforge/state/app_state.dart';
import 'package:macroforge/utils/calorie_calculator.dart';
import 'package:macroforge/widgets/food_card.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('App opens on goal onboarding', (tester) async {
    await tester.pumpWidget(const MacroForgeApp());
    await tester.pumpAndSettle();

    expect(find.text('Build a plan\nthat fits you.'), findsOneWidget);
    expect(find.text('Continue to Sign Up'), findsOneWidget);
    expect(find.text('Lose Weight'), findsOneWidget);
  });

  testWidgets('Onboarding login link opens the login form', (tester) async {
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

  testWidgets('Onboarding passes the selected goal and calculated targets',
      (tester) async {
    await tester.pumpWidget(const MacroForgeApp());
    await tester.pumpAndSettle();

    await tester.tap(find.text('Gain Weight'));
    final continueButton = find.text('Continue to Sign Up');
    await tester.ensureVisible(continueButton);
    await tester.tap(continueButton);
    await tester.pumpAndSettle();

    expect(
        find.textContaining('Gain Weight · 175 cm · 75.0 kg'), findsOneWidget);
    expect(find.text('2930'), findsOneWidget);
  });

  test('Calorie calculator applies goal changes and clamps its result', () {
    final maintain = calculateCalorieTargets(
      goal: 'maintain',
      heightCm: 175,
      weightKg: 75,
    );
    final lose = calculateCalorieTargets(
      goal: 'lose',
      heightCm: 175,
      weightKg: 75,
    );
    final gain = calculateCalorieTargets(
      goal: 'gain',
      heightCm: 175,
      weightKg: 75,
    );
    final minimum = calculateCalorieTargets(
      goal: 'lose',
      heightCm: 100,
      weightKg: 30,
    );
    final maximum = calculateCalorieTargets(
      goal: 'gain',
      heightCm: 250,
      weightKg: 350,
    );

    expect(maintain.calories, 2530);
    expect(lose.calories, 2030);
    expect(gain.calories, 2930);
    expect((gain.protein, gain.carbs, gain.fat), (220, 293, 98));
    expect(minimum.calories, 800);
    expect(maximum.calories, 6000);
  });

  test('Signing in does not create a demo food log', () async {
    final state = AppState();
    const profile = UserProfile(
      name: 'New User',
      email: 'new@example.com',
      calorieTarget: 2400,
      proteinTarget: 180,
      carbsTarget: 240,
      fatTarget: 80,
    );

    await state.signIn(profile);

    expect(state.foods, isEmpty);
    expect(state.logEntries, isEmpty);
    state.dispose();
  });

  test('Weight updates cache per user and recalculate targets on request',
      () async {
    SharedPreferences.setMockInitialValues({});
    final state = AppState();
    const profile = UserProfile(
      name: 'Weight User',
      email: 'weight@example.com',
      calorieTarget: 2400,
      proteinTarget: 180,
      carbsTarget: 240,
      fatTarget: 80,
      goal: 'maintain',
      heightCm: 175,
      weightKg: 75,
    );
    await state.signIn(profile);

    await state.updateUserWeight(80.04, recalculateTargets: true);
    expect(state.user?.weightKg, 80);
    expect(state.user?.calorieTarget, 2600);
    expect(state.user?.proteinTarget, 195);
    expect(state.user?.carbsTarget, 260);
    expect(state.user?.fatTarget, 87);

    await state.updateUserWeight(81);
    expect(state.user?.weightKg, 81);
    expect(state.user?.calorieTarget, 2600);

    final preferences = await SharedPreferences.getInstance();
    final cached = preferences.getString(
      'macroforge.userWeight.weight%40example.com',
    );
    expect(cached, isNotNull);
    expect(cached, contains('"weight_kg":81.0'));
    state.dispose();
  });

  test('Daily log persists during the day and resets on the next day',
      () async {
    SharedPreferences.setMockInitialValues({});
    var now = DateTime(2026, 12, 2, 23, 55);
    const profile = UserProfile(
      name: 'Daily User',
      email: 'daily@example.com',
      calorieTarget: 2400,
      proteinTarget: 180,
      carbsTarget: 240,
      fatTarget: 80,
    );
    const food = FoodItem(
      id: 'chicken',
      name: 'Chicken',
      category: 'Proteins',
      servingSize: '100 g',
      calories: 165,
      protein: 31,
      carbs: 0,
      fat: 3.6,
    );

    final firstSession = AppState(clock: () => now);
    await firstSession.signIn(profile);
    await firstSession.addLogEntry(food, 1, at: now);
    firstSession.dispose();

    final reopenedSession = AppState(clock: () => now);
    await reopenedSession.signIn(profile);
    expect(reopenedSession.totalCalories, 165);

    now = DateTime(2026, 12, 3);
    expect(reopenedSession.logEntries, isEmpty);
    expect(reopenedSession.totalCalories, 0);
    await Future<void>.delayed(const Duration(milliseconds: 10));
    reopenedSession.dispose();

    final nextDaySession = AppState(clock: () => now);
    await nextDaySession.signIn(profile);
    expect(nextDaySession.logEntries, isEmpty);
    nextDaySession.dispose();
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
