class CalorieTargets {
  const CalorieTargets({
    required this.calories,
    required this.protein,
    required this.carbs,
    required this.fat,
  });

  final int calories;
  final int protein;
  final int carbs;
  final int fat;
}

CalorieTargets calculateCalorieTargets({
  required String goal,
  required double heightCm,
  required double weightKg,
}) {
  final adjustment = switch (goal) {
    'lose' => -500,
    'gain' => 400,
    _ => 0,
  };
  final maintenance = ((10 * weightKg) + (6.25 * heightCm) - 100) * 1.45;
  final calories =
      (((maintenance + adjustment) / 10).round() * 10).clamp(800, 6000).toInt();

  return CalorieTargets(
    calories: calories,
    protein: (calories * 0.30 / 4).round(),
    carbs: (calories * 0.40 / 4).round(),
    fat: (calories * 0.30 / 9).round(),
  );
}
