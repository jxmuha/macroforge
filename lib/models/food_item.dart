/// Category names used by filters and by the admin form.
class FoodCategories {
  FoodCategories._();

  static const String all = 'All';

  /// Categories a food can actually belong to.
  static const List<String> editable = [
    'Proteins',
    'Carbs',
    'Fats',
    'Batch Meals',
  ];

  /// Categories shown as filter chips ("All" + the real ones).
  static const List<String> filters = [all, ...editable];
}

/// A food in the database. Macros are stored per one [servingSize].
class FoodItem {
  const FoodItem({
    required this.id,
    required this.name,
    required this.category,
    required this.servingSize,
    required this.calories,
    required this.protein,
    required this.carbs,
    required this.fat,
    this.imageUrl,
  });

  final String id;
  final String name;
  final String category;
  final String servingSize; // e.g. "100 g" or "1 large"
  final int calories;
  final double protein;
  final double carbs;
  final double fat;
  final String? imageUrl;

  factory FoodItem.fromJson(Map<String, dynamic> json) {
    return FoodItem(
      id: json['id'].toString(),
      name: json['name'] as String,
      category: json['category'] as String,
      servingSize: json['serving_size'] as String,
      calories: (json['calories'] as num).round(),
      protein: (json['protein'] as num).toDouble(),
      carbs: (json['carbs'] as num).toDouble(),
      fat: (json['fat'] as num).toDouble(),
      imageUrl: json['image_url'] as String?,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'category': category,
        'serving_size': servingSize,
        'calories': calories,
        'protein': protein,
        'carbs': carbs,
        'fat': fat,
        'image_url': imageUrl,
      };
}
