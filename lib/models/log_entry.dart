import 'food_item.dart';

/// One logged meal: a [food] eaten in some number of [servings] at [loggedAt].
class LogEntry {
  const LogEntry({
    required this.id,
    required this.food,
    required this.servings,
    required this.loggedAt,
    this.calculatedCalories,
    this.calculatedProtein,
    this.calculatedCarbs,
    this.calculatedFat,
  });

  final String id;
  final FoodItem food;
  final double servings;
  final DateTime loggedAt;
  final double? calculatedCalories;
  final double? calculatedProtein;
  final double? calculatedCarbs;
  final double? calculatedFat;

  double get calories => calculatedCalories ?? food.calories * servings;
  double get protein => calculatedProtein ?? food.protein * servings;
  double get carbs => calculatedCarbs ?? food.carbs * servings;
  double get fat => calculatedFat ?? food.fat * servings;

  factory LogEntry.fromJson(Map<String, dynamic> json) {
    return LogEntry(
      id: json['id'] as String,
      food: FoodItem.fromJson(Map<String, dynamic>.from(json['food'] as Map)),
      servings: (json['servings'] as num).toDouble(),
      loggedAt: DateTime.parse(json['logged_at'] as String),
      calculatedCalories: (json['calculated_calories'] as num?)?.toDouble(),
      calculatedProtein: (json['calculated_protein'] as num?)?.toDouble(),
      calculatedCarbs: (json['calculated_carbs'] as num?)?.toDouble(),
      calculatedFat: (json['calculated_fat'] as num?)?.toDouble(),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'food': food.toJson(),
        'servings': servings,
        'logged_at': loggedAt.toIso8601String(),
        'calculated_calories': calories,
        'calculated_protein': protein,
        'calculated_carbs': carbs,
        'calculated_fat': fat,
      };

  LogEntry copyWith({double? servings}) => LogEntry(
        id: id,
        food: food,
        servings: servings ?? this.servings,
        loggedAt: loggedAt,
      );
}
