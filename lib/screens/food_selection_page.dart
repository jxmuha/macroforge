import 'dart:async';

import 'package:flutter/material.dart';

import '../models/food_item.dart';
import '../routes.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../utils/format.dart';
import '../widgets/app_card.dart';
import '../widgets/backdrop.dart';
import '../widgets/food_card.dart';
import '../widgets/serving_sheet.dart';

/// Searchable, filterable food list. Tapping a food opens the quantity sheet;
/// confirming logs it and returns to the dashboard.
class FoodSelectionPage extends StatefulWidget {
  const FoodSelectionPage({super.key});

  @override
  State<FoodSelectionPage> createState() => _FoodSelectionPageState();
}

class _FoodSelectionPageState extends State<FoodSelectionPage> {
  final _search = TextEditingController();
  String _query = '';
  String _category = FoodCategories.all;

  @override
  void initState() {
    super.initState();
    unawaited(AppScope.read(context).loadFoods());
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  List<FoodItem> _filtered(List<FoodItem> foods) {
    final q = _query.trim().toLowerCase();
    return foods.where((f) {
      final inCategory =
          _category == FoodCategories.all || f.category == _category;
      final matches = q.isEmpty ||
          f.name.toLowerCase().contains(q) ||
          f.category.toLowerCase().contains(q);
      return inCategory && matches;
    }).toList();
  }

  Future<void> _pick(FoodItem food) async {
    final state = AppScope.read(context);
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);

    final servings = await showServingSheet(context, food: food);
    if (servings == null || !mounted) return; // sheet dismissed

    await state.addLogEntry(food, servings);
    if (!mounted) return;
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            'Added ${fmtNum(servings)}× ${food.name} · '
            '${fmtInt(food.calories * servings)} kcal',
          ),
        ),
      );
    navigator.pop(); // back to the dashboard, which now shows new totals
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context); // new admin foods appear instantly
    final foods = _filtered(state.foods);

    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        scrolledUnderElevation: 0,
        leading: IconButton(
          tooltip: 'Back',
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
          onPressed: () => Routes.back(context),
        ),
        title: const Text('Add Food', style: AppText.h2),
        actions: [
          IconButton(
            tooltip: 'Admin portal',
            icon: const Icon(Icons.admin_panel_settings_rounded),
            onPressed: () => Navigator.of(context).pushNamed(
              state.isAdmin ? Routes.adminFood : Routes.adminLogin,
            ),
          ),
        ],
      ),
      body: Backdrop(
        child: Column(
          children: [
            // ---- Search ----
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
              child: TextField(
                controller: _search,
                onChanged: (value) => setState(() => _query = value),
                cursorColor: AppColors.neon,
                textInputAction: TextInputAction.search,
                decoration: InputDecoration(
                  hintText: 'Search foods…',
                  prefixIcon: const Icon(Icons.search_rounded),
                  suffixIcon: _query.isEmpty
                      ? null
                      : IconButton(
                          tooltip: 'Clear',
                          icon: const Icon(Icons.close_rounded),
                          onPressed: () {
                            _search.clear();
                            setState(() => _query = '');
                          },
                        ),
                ),
              ),
            ),

            // ---- Category chips ----
            SizedBox(
              height: 60,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                padding:
                    const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                itemCount: FoodCategories.filters.length,
                separatorBuilder: (_, __) => const SizedBox(width: 8),
                itemBuilder: (context, index) {
                  final category = FoodCategories.filters[index];
                  final selected = category == _category;
                  return ChoiceChip(
                    label: Text(category),
                    selected: selected,
                    showCheckmark: false,
                    onSelected: (_) => setState(() => _category = category),
                    backgroundColor: AppColors.surface,
                    selectedColor: AppColors.neon,
                    side: BorderSide(
                      color: selected ? AppColors.neon : AppColors.border,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(999),
                    ),
                    labelStyle: TextStyle(
                      fontWeight: FontWeight.w700,
                      color:
                          selected ? AppColors.onAccent : AppColors.textPrimary,
                    ),
                  );
                },
              ),
            ),

            if (state.isLoadingFoods)
              const LinearProgressIndicator(minHeight: 2),
            if (state.foodsLoadError case final error?)
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Could not sync foods: $error',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(color: AppColors.orange),
                      ),
                    ),
                    TextButton(
                      onPressed: state.isLoadingFoods
                          ? null
                          : () => unawaited(state.loadFoods(retry: true)),
                      child: const Text('Retry'),
                    ),
                  ],
                ),
              ),

            // ---- Results ----
            Expanded(
              child: foods.isEmpty
                  ? const _NoResults()
                  : ListView.separated(
                      padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
                      itemCount: foods.length + 1, // +1 = admin hint footer
                      separatorBuilder: (_, __) => const SizedBox(height: 12),
                      itemBuilder: (context, index) {
                        if (index == foods.length) {
                          return _AdminHint(isAdmin: state.isAdmin);
                        }
                        final food = foods[index];
                        return FoodCard(food: food, onTap: () => _pick(food));
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _NoResults extends StatelessWidget {
  const _NoResults();

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: Padding(
        padding: EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.search_off_rounded,
                size: 44, color: AppColors.textMuted),
            SizedBox(height: 12),
            Text('No foods found', style: AppText.title),
            SizedBox(height: 4),
            Text('Try another search or category.', style: AppText.caption),
          ],
        ),
      ),
    );
  }
}

class _AdminHint extends StatelessWidget {
  const _AdminHint({required this.isAdmin});

  final bool isAdmin;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      color: AppColors.surfaceAlt,
      onTap: () => Navigator.of(context)
          .pushNamed(isAdmin ? Routes.adminFood : Routes.adminLogin),
      child: const Row(
        children: [
          Icon(Icons.add_business_rounded, color: AppColors.orange),
          SizedBox(width: 12),
          Expanded(
            child: Text(
              "Can't find your food? An admin can add it to the database.",
              style: AppText.caption,
            ),
          ),
          Icon(Icons.chevron_right_rounded, color: AppColors.textMuted),
        ],
      ),
    );
  }
}
