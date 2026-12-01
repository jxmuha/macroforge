import 'package:flutter/widgets.dart';

import '../api_services.dart';
import '../data/mock_foods.dart';
import '../models/food_item.dart';
import '../models/log_entry.dart';
import '../models/user_profile.dart';

/// App-wide state. Foods and accounts use the API; the daily log stays local.
/// Screens read it through [AppScope] and rebuild on [notifyListeners].
class AppState extends ChangeNotifier {
  AppState() : _foods = List<FoodItem>.of(mockFoods);

  /// Local-development admin credentials seeded in the XAMPP database.
  static const String adminId = 'ADMIN001';
  static const String adminPasscode = 'forge2026';

  final List<FoodItem> _foods;
  final List<LogEntry> _log = [];
  UserProfile? _user;
  bool _isAdmin = false;
  String? _adminToken;
  bool _isLoadingFoods = false;
  bool _foodsLoaded = false;
  String? _foodsLoadError;
  int _nextLogId = 0;

  // ---------------------------------------------------------------- getters

  UserProfile? get user => _user;
  bool get isAdmin => _isAdmin;
  String? get adminToken => _adminToken;
  bool get isLoadingFoods => _isLoadingFoods;
  String? get foodsLoadError => _foodsLoadError;

  List<FoodItem> get foods => List<FoodItem>.unmodifiable(_foods);

  /// Today's log, newest first.
  List<LogEntry> get logEntries {
    final copy = List<LogEntry>.of(_log);
    copy.sort((a, b) => b.loggedAt.compareTo(a.loggedAt));
    return copy;
  }

  double get totalCalories =>
      _log.fold<double>(0, (sum, e) => sum + e.calories);
  double get totalProtein => _log.fold<double>(0, (sum, e) => sum + e.protein);
  double get totalCarbs => _log.fold<double>(0, (sum, e) => sum + e.carbs);
  double get totalFat => _log.fold<double>(0, (sum, e) => sum + e.fat);

  // ------------------------------------------------------------------- auth

  /// Sets the authenticated user. Sample meals keep the demo dashboard populated.
  void signIn(UserProfile profile) {
    _user = profile;
    if (_log.isEmpty) _seedDemoLog();
    notifyListeners();
  }

  void signOut() {
    _user = null;
    _isAdmin = false;
    _adminToken = null;
    _log.clear();
    notifyListeners();
  }

  void adminLogin(String token) {
    _adminToken = token;
    _isAdmin = true;
    notifyListeners();
  }

  void adminLogout() {
    _isAdmin = false;
    _adminToken = null;
    notifyListeners();
  }

  // ------------------------------------------------------------------ foods

  /// Adds a food to the database; newest foods appear first in the list.
  void addFood(FoodItem food) {
    _foods.insert(0, food);
    notifyListeners();
  }

  Future<void> loadFoods({bool retry = false}) async {
    if (_isLoadingFoods || (_foodsLoaded && !retry)) return;

    _isLoadingFoods = true;
    _foodsLoadError = null;
    notifyListeners();

    try {
      final rows = await ApiService.getFoods();
      final loadedFoods = rows.map(FoodItem.fromJson).toList();
      _foods
        ..clear()
        ..addAll(loadedFoods);
      _foodsLoaded = true;
    } catch (error) {
      _foodsLoadError = error.toString();
    } finally {
      _isLoadingFoods = false;
      notifyListeners();
    }
  }

  // -------------------------------------------------------------------- log

  void addLogEntry(FoodItem food, double servings, {DateTime? at}) {
    _log.add(LogEntry(
      id: 'log_${_nextLogId++}',
      food: food,
      servings: servings,
      loggedAt: at ?? DateTime.now(),
    ));
    notifyListeners();
  }

  void updateLogServings(String id, double servings) {
    final index = _log.indexWhere((e) => e.id == id);
    if (index == -1) return;
    _log[index] = _log[index].copyWith(servings: servings);
    notifyListeners();
  }

  void removeLogEntry(String id) {
    _log.removeWhere((e) => e.id == id);
    notifyListeners();
  }

  /// Puts a previously removed entry back (used by the "UNDO" snackbar).
  void restoreLogEntry(LogEntry entry) {
    if (_log.any((e) => e.id == entry.id)) return;
    _log.add(entry);
    notifyListeners();
  }

  // ------------------------------------------------------------------- mock

  void _seedDemoLog() {
    final now = DateTime.now();
    DateTime today(int hour, int minute) =>
        DateTime(now.year, now.month, now.day, hour, minute);
    FoodItem food(String id) => _foods.firstWhere((f) => f.id == id);

    _log.addAll([
      LogEntry(
        id: 'log_${_nextLogId++}',
        food: food('oats'),
        servings: 1,
        loggedAt: today(7, 30),
      ),
      LogEntry(
        id: 'log_${_nextLogId++}',
        food: food('eggs'),
        servings: 3,
        loggedAt: today(7, 40),
      ),
      LogEntry(
        id: 'log_${_nextLogId++}',
        food: food('chicken'),
        servings: 1.5,
        loggedAt: today(12, 45),
      ),
      LogEntry(
        id: 'log_${_nextLogId++}',
        food: food('rice'),
        servings: 1,
        loggedAt: today(12, 50),
      ),
    ]);
  }
}

/// Makes [AppState] available to the widget tree.
class AppScope extends InheritedNotifier<AppState> {
  const AppScope({
    super.key,
    required AppState super.notifier,
    required super.child,
  });

  /// Use inside `build` – the widget rebuilds when the state changes.
  static AppState of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<AppScope>();
    assert(scope != null, 'No AppScope found above this context');
    return scope!.notifier!;
  }

  /// Use inside callbacks – reads the state without subscribing to changes.
  static AppState read(BuildContext context) {
    final scope = context.getInheritedWidgetOfExactType<AppScope>();
    assert(scope != null, 'No AppScope found above this context');
    return scope!.notifier!;
  }
}
