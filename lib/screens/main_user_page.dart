import 'package:flutter/material.dart';

import '../models/log_entry.dart';
import '../models/user_profile.dart';
import '../routes.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../utils/format.dart';
import '../widgets/app_card.dart';
import '../widgets/backdrop.dart';
import '../widgets/calorie_ring.dart';
import '../widgets/gradient_button.dart';
import '../widgets/food_image.dart';
import '../widgets/macro_bar.dart';
import '../widgets/macro_pill.dart';
import '../widgets/serving_sheet.dart';

/// Dashboard: greeting, calorie ring + macro bars, "Add Food" and today's log.
class MainUserPage extends StatelessWidget {
  const MainUserPage({super.key});

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context); // rebuilds whenever the log changes
    final user = state.user;
    // Briefly true while signing out, before the route is replaced.
    if (user == null) return const Scaffold(body: SizedBox.shrink());

    final entries = state.logEntries;

    return Scaffold(
      body: Backdrop(
        child: SafeArea(
          child: CustomScrollView(
            slivers: [
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
                  child: _Header(user: user, state: state),
                ),
              ),
              if (state.dailyLogPersistenceError case final error?)
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
                    child: Text(
                      'Could not save today’s log on this device: $error',
                      style: const TextStyle(color: AppColors.orange),
                    ),
                  ),
                ),
              if (state.dailyLogSyncError case final error?)
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            'Could not sync today’s log: $error',
                            style: const TextStyle(color: AppColors.orange),
                          ),
                        ),
                        TextButton(
                          onPressed: () async => state.syncDailyLog(),
                          child: const Text('Retry'),
                        ),
                      ],
                    ),
                  ),
                ),
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
                  child: _SummaryCard(user: user, state: state),
                ),
              ),
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
                  child: GradientButton(
                    label: 'Add Food',
                    icon: Icons.add_rounded,
                    onPressed: () =>
                        Navigator.of(context).pushNamed(Routes.food),
                  ),
                ),
              ),
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 28, 20, 12),
                  child: Row(
                    children: [
                      const Text("TODAY'S LOG", style: AppText.label),
                      const Spacer(),
                      Text(
                        '${entries.length} ${entries.length == 1 ? 'item' : 'items'}',
                        style: AppText.caption,
                      ),
                    ],
                  ),
                ),
              ),
              if (entries.isEmpty)
                const SliverToBoxAdapter(child: _EmptyLog())
              else
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 32),
                  sliver: SliverList.separated(
                    itemCount: entries.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 12),
                    itemBuilder: (context, index) =>
                        _LogTile(entry: entries[index]),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

// ----------------------------------------------------------------- header

class _Header extends StatelessWidget {
  const _Header({required this.user, required this.state});

  final UserProfile user;
  final AppState state;

  @override
  Widget build(BuildContext context) {
    final percent = user.calorieTarget <= 0
        ? 0
        : (state.totalCalories / user.calorieTarget * 100).round();
    final over = percent > 100;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(fmtDate(DateTime.now()), style: AppText.caption),
                  const SizedBox(height: 4),
                  Text('Welcome back, ${user.firstName}!', style: AppText.h1),
                ],
              ),
            ),
            PopupMenuButton<String>(
              tooltip: 'Menu',
              color: AppColors.surfaceAlt,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppRadius.card),
              ),
              icon: const Icon(Icons.more_vert_rounded),
              onSelected: (value) {
                final nav = Navigator.of(context);
                if (value == 'admin') {
                  nav.pushNamed(
                    state.isAdmin ? Routes.adminFood : Routes.adminLogin,
                  );
                } else if (value == 'signout') {
                  // Navigate first, then clear state.
                  nav.pushNamedAndRemoveUntil(Routes.signUp, (r) => false);
                  state.signOut();
                }
              },
              itemBuilder: (context) => const [
                PopupMenuItem(
                  value: 'admin',
                  child: ListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    leading: Icon(Icons.admin_panel_settings_rounded),
                    title: Text('Admin portal'),
                  ),
                ),
                PopupMenuItem(
                  value: 'signout',
                  child: ListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    leading: Icon(Icons.logout_rounded),
                    title: Text('Sign out'),
                  ),
                ),
              ],
            ),
          ],
        ),
        const SizedBox(height: 14),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            _Pill(
              icon: over
                  ? Icons.warning_amber_rounded
                  : Icons.track_changes_rounded,
              label: over ? 'Over target' : '$percent% of goal',
              color: over ? AppColors.danger : AppColors.neon,
            ),
          ],
        ),
      ],
    );
  }
}

class _Pill extends StatelessWidget {
  const _Pill({required this.icon, required this.label, required this.color});

  final IconData icon;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: color),
          const SizedBox(width: 6),
          Text(
            label,
            style: TextStyle(
              color: color,
              fontSize: 13,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

// ----------------------------------------------------------- summary card

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({required this.user, required this.state});

  final UserProfile user;
  final AppState state;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 22),
      gradient: const LinearGradient(
        colors: [AppColors.surfaceAlt, AppColors.surface],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ),
      child: Column(
        children: [
          CalorieRing(
            consumed: state.totalCalories,
            target: user.calorieTarget,
            size: 176,
          ),
          const SizedBox(height: 24),
          MacroBar(
            label: 'Protein',
            current: state.totalProtein,
            target: user.proteinTarget,
            color: AppColors.protein,
          ),
          const SizedBox(height: 16),
          MacroBar(
            label: 'Carbs',
            current: state.totalCarbs,
            target: user.carbsTarget,
            color: AppColors.carbs,
          ),
          const SizedBox(height: 16),
          MacroBar(
            label: 'Fat',
            current: state.totalFat,
            target: user.fatTarget,
            color: AppColors.fat,
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------- log list

class _EmptyLog extends StatelessWidget {
  const _EmptyLog();

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.fromLTRB(20, 8, 20, 40),
      child: AppCard(
        padding: EdgeInsets.symmetric(vertical: 32, horizontal: 20),
        child: SizedBox(
          width: double.infinity,
          child: Column(
            children: [
              Icon(Icons.restaurant_menu_rounded,
                  size: 40, color: AppColors.textMuted),
              SizedBox(height: 12),
              Text('Nothing logged yet', style: AppText.title),
              SizedBox(height: 4),
              Text('Tap "Add Food" to log your first meal.',
                  style: AppText.caption),
            ],
          ),
        ),
      ),
    );
  }
}

class _LogTile extends StatelessWidget {
  const _LogTile({required this.entry});

  final LogEntry entry;

  /// Opens the quantity sheet pre-filled with the current servings.
  Future<void> _edit(BuildContext context) async {
    final state = AppScope.read(context);
    final servings = await showServingSheet(
      context,
      food: entry.food,
      initialServings: entry.servings,
      confirmLabel: 'Save changes',
    );
    if (servings != null) {
      await state.updateLogServings(entry.id, servings);
    }
  }

  /// Removes the entry and offers an UNDO.
  Future<void> _delete(BuildContext context) async {
    final state = AppScope.read(context);
    final messenger = ScaffoldMessenger.of(context);
    await state.removeLogEntry(entry.id);
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text('Removed ${entry.food.name}'),
          action: SnackBarAction(
            label: 'UNDO',
            onPressed: () async => state.restoreLogEntry(entry),
          ),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final food = entry.food;

    return AppCard(
      padding: const EdgeInsets.fromLTRB(14, 14, 6, 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          FoodImage(food: food, size: 44),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  food.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.title,
                ),
                const SizedBox(height: 2),
                Text(
                  '${fmtNum(entry.servings)} × ${food.servingSize} · '
                  '${fmtTime(entry.loggedAt)}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.caption,
                ),
                const SizedBox(height: 8),
                MacroPillRow(
                  protein: entry.protein,
                  carbs: entry.carbs,
                  fat: entry.fat,
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: Text(
                  '${fmtInt(entry.calories)} kcal',
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              const SizedBox(height: 4),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    tooltip: 'Edit',
                    visualDensity: VisualDensity.compact,
                    icon: const Icon(Icons.edit_rounded, size: 20),
                    color: AppColors.textMuted,
                    onPressed: () => _edit(context),
                  ),
                  IconButton(
                    tooltip: 'Delete',
                    visualDensity: VisualDensity.compact,
                    icon: const Icon(Icons.delete_rounded, size: 20),
                    color: AppColors.danger,
                    onPressed: () => _delete(context),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }
}
