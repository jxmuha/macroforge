import 'package:flutter/material.dart';

import '../api_services.dart';
import '../models/food_item.dart';
import '../theme/category_style.dart';

class FoodImage extends StatelessWidget {
  const FoodImage({
    super.key,
    required this.food,
    this.size = 56,
    this.imageProvider,
  });

  final FoodItem food;
  final double size;
  final ImageProvider<Object>? imageProvider;

  @override
  Widget build(BuildContext context) {
    final color = categoryColor(food.category);
    final imageUrl = food.imageUrl;
    final image = imageProvider ??
        (imageUrl == null || imageUrl.isEmpty
            ? null
            : imageUrl.startsWith('assets/')
                ? AssetImage(imageUrl)
                : NetworkImage(ApiService.imageUri(imageUrl).toString()));

    return ClipRRect(
      borderRadius: BorderRadius.circular(14),
      child: SizedBox(
        width: size,
        height: size,
        child: image == null
            ? _fallback(color)
            : Image(
                image: image,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => _fallback(color),
              ),
      ),
    );
  }

  Widget _fallback(Color color) {
    return Container(
      color: color.withValues(alpha: 0.14),
      child: Icon(categoryIcon(food.category), color: color),
    );
  }
}
