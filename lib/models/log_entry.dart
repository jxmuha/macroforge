import 'food_item.dart';

/// One logged meal: a [food] eaten in some number of [servings] at [loggedAt].
class LogEntry {
  const LogEntry({
    required this.id,
    required this.food,
    required this.servings,
    required this.loggedAt,
  });

  final String id;
  final FoodItem food;
  final double servings;
  final DateTime loggedAt;

  double get calories => food.calories * servings;
  double get protein => food.protein * servings;
  double get carbs => food.carbs * servings;
  double get fat => food.fat * servings;

  LogEntry copyWith({double? servings}) => LogEntry(
        id: id,
        food: food,
        servings: servings ?? this.servings,
        loggedAt: loggedAt,
      );
}
