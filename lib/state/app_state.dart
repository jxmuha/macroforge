import 'dart:async';
import 'dart:convert';

import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../api_services.dart';
import '../models/food_item.dart';
import '../models/log_entry.dart';
import '../models/user_profile.dart';
import '../utils/calorie_calculator.dart';

/// App-wide state. Foods and accounts use the API; the daily log stays local.
/// Screens read it through [AppScope] and rebuild on [notifyListeners].
class AppState extends ChangeNotifier with WidgetsBindingObserver {
  AppState({DateTime Function()? clock})
      : _foods = [],
        _clock = clock ?? DateTime.now,
        _currentDay = _dateKey((clock ?? DateTime.now)()) {
    WidgetsBinding.instance.addObserver(this);
    _scheduleDayReset();
  }

  static const String _dailyLogPrefix = 'macroforge.dailyLog.';
  static const String _weightPrefix = 'macroforge.userWeight.';
  final List<FoodItem> _foods;
  final List<LogEntry> _log = [];
  final DateTime Function() _clock;
  String _currentDay;
  String? _dailyLogKey;
  String? _dailyLogPersistenceError;
  String? _dailyLogSyncError;
  Future<void> _pendingDailyLogSave = Future<void>.value();
  Future<void> _pendingWeightUpdate = Future<void>.value();
  Timer? _dayResetTimer;
  int _nextLogId = 0;
  bool _isDisposed = false;
  bool _remoteDailyLogLoaded = false;
  bool _localDailyLogDirty = false;
  UserProfile? _user;
  bool _isAdmin = false;
  String? _adminToken;
  bool _isLoadingFoods = false;
  bool _foodsLoaded = false;
  String? _foodsLoadError;
  String? _weightSyncError;
  String? _weightPersistenceError;

  // ---------------------------------------------------------------- getters

  UserProfile? get user => _user;
  bool get isAdmin => _isAdmin;
  String? get adminToken => _adminToken;
  bool get isLoadingFoods => _isLoadingFoods;
  String? get foodsLoadError => _foodsLoadError;
  String? get dailyLogPersistenceError => _dailyLogPersistenceError;
  String? get dailyLogSyncError => _dailyLogSyncError;
  String? get weightSyncError => _weightSyncError;
  String? get weightPersistenceError => _weightPersistenceError;

  List<FoodItem> get foods => List<FoodItem>.unmodifiable(_foods);

  /// Today's log, newest first.
  List<LogEntry> get logEntries {
    _ensureCurrentDay();
    final copy = List<LogEntry>.of(_log);
    copy.sort((a, b) => b.loggedAt.compareTo(a.loggedAt));
    return copy;
  }

  double get totalCalories {
    _ensureCurrentDay();
    return _log.fold<double>(0, (sum, e) => sum + e.calories);
  }

  double get totalProtein {
    _ensureCurrentDay();
    return _log.fold<double>(0, (sum, e) => sum + e.protein);
  }

  double get totalCarbs {
    _ensureCurrentDay();
    return _log.fold<double>(0, (sum, e) => sum + e.carbs);
  }

  double get totalFat {
    _ensureCurrentDay();
    return _log.fold<double>(0, (sum, e) => sum + e.fat);
  }

  // ------------------------------------------------------------------- auth

  /// Sets the authenticated user.
  Future<void> signIn(UserProfile profile) async {
    _user = profile;
    _log.clear();
    _nextLogId = 0;
    _dailyLogPersistenceError = null;
    _dailyLogSyncError = null;
    _weightSyncError = null;
    _weightPersistenceError = null;
    _remoteDailyLogLoaded = profile.authToken == null;
    _localDailyLogDirty = false;
    _dailyLogKey =
        '$_dailyLogPrefix${Uri.encodeComponent(profile.email.toLowerCase())}';
    await _restorePendingWeight();
    await _loadDailyLog();
    await syncDailyLog();
    if (_isDisposed) return;
    notifyListeners();
  }

  void signOut() {
    _user = null;
    _isAdmin = false;
    _adminToken = null;
    _log.clear();
    _dailyLogKey = null;
    _remoteDailyLogLoaded = false;
    _localDailyLogDirty = false;
    _weightSyncError = null;
    _weightPersistenceError = null;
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

  Future<void> updateUserWeight(
    double newWeightKg, {
    bool recalculateTargets = false,
  }) async {
    final current = _user;
    if (current == null) return;
    if (!newWeightKg.isFinite || newWeightKg < 30 || newWeightKg > 350) {
      throw RangeError.range(newWeightKg, 30, 350, 'newWeightKg');
    }

    final weightKg = (newWeightKg * 10).round() / 10;
    final targets = recalculateTargets
        ? calculateCalorieTargets(
            goal: current.goal,
            heightCm: current.heightCm,
            weightKg: weightKg,
          )
        : null;
    final updated = current.copyWith(
      weightKg: weightKg,
      calorieTarget: targets?.calories,
      proteinTarget: targets?.protein,
      carbsTarget: targets?.carbs,
      fatTarget: targets?.fat,
    );
    _user = updated;
    _weightSyncError = null;
    _weightPersistenceError = null;
    notifyListeners();

    await _saveWeightCache(updated, syncPending: updated.authToken != null);

    final operation = _pendingWeightUpdate.then((_) async {
      final token = updated.authToken;
      if (token == null) return;

      try {
        final saved = await ApiService.updateUserWeight(
          userToken: token,
          weightKg: updated.weightKg,
          calorieTarget: targets?.calories,
          proteinTarget: targets?.protein,
          carbsTarget: targets?.carbs,
          fatTarget: targets?.fat,
        );
        if (_isCurrentWeightUpdate(updated)) {
          _user = saved;
          _weightSyncError = null;
          await _saveWeightCache(saved, syncPending: false);
        }
      } catch (error) {
        if (_isCurrentWeightUpdate(updated)) {
          _weightSyncError = error.toString();
        }
      }
      if (!_isDisposed) notifyListeners();
    });
    _pendingWeightUpdate = operation;
    await operation;
  }

  bool _isCurrentWeightUpdate(UserProfile expected) {
    final current = _user;
    return current != null &&
        current.email == expected.email &&
        current.authToken == expected.authToken &&
        current.weightKg == expected.weightKg &&
        current.calorieTarget == expected.calorieTarget &&
        current.proteinTarget == expected.proteinTarget &&
        current.carbsTarget == expected.carbsTarget &&
        current.fatTarget == expected.fatTarget;
  }

  String _weightCacheKey(String email) =>
      '$_weightPrefix${Uri.encodeComponent(email.toLowerCase())}';

  Future<void> _saveWeightCache(
    UserProfile profile, {
    required bool syncPending,
  }) async {
    try {
      final preferences = await SharedPreferences.getInstance();
      await preferences.setString(
        _weightCacheKey(profile.email),
        jsonEncode({
          'weight_kg': profile.weightKg,
          'target_calories': profile.calorieTarget,
          'target_protein': profile.proteinTarget,
          'target_carbs': profile.carbsTarget,
          'target_fat': profile.fatTarget,
          'sync_pending': syncPending,
        }),
      );
      _weightPersistenceError = null;
    } catch (error) {
      _weightPersistenceError = error.toString();
    }
    if (!_isDisposed) notifyListeners();
  }

  Future<void> _restorePendingWeight() async {
    final profile = _user;
    if (profile == null) return;
    try {
      final preferences = await SharedPreferences.getInstance();
      final stored = preferences.getString(_weightCacheKey(profile.email));
      if (stored == null) return;
      final decoded = jsonDecode(stored);
      if (decoded is! Map<String, dynamic> ||
          decoded['sync_pending'] != true ||
          decoded['weight_kg'] is! num) {
        return;
      }
      final weightKg = (decoded['weight_kg'] as num).toDouble();
      if (!weightKg.isFinite || weightKg < 30 || weightKg > 350) return;
      if (_user?.email != profile.email) return;
      _user = profile.copyWith(
        weightKg: weightKg,
        calorieTarget: (decoded['target_calories'] as num?)?.toInt(),
        proteinTarget: (decoded['target_protein'] as num?)?.toInt(),
        carbsTarget: (decoded['target_carbs'] as num?)?.toInt(),
        fatTarget: (decoded['target_fat'] as num?)?.toInt(),
      );
      _weightSyncError = 'A previous weight update could not be synced.';
    } catch (error) {
      _weightPersistenceError = error.toString();
    }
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

  Future<void> addLogEntry(FoodItem food, double servings,
      {DateTime? at}) async {
    await _prepareDailyLogMutation();
    _log.add(LogEntry(
      id: 'log_${_nextLogId++}',
      food: food,
      servings: servings,
      loggedAt: at ?? _clock(),
    ));
    _localDailyLogDirty = true;
    notifyListeners();
    await _saveDailyLog();
  }

  Future<void> updateLogServings(String id, double servings) async {
    await _prepareDailyLogMutation();
    final index = _log.indexWhere((e) => e.id == id);
    if (index == -1) return;
    _log[index] = _log[index].copyWith(servings: servings);
    _localDailyLogDirty = true;
    notifyListeners();
    await _saveDailyLog();
  }

  Future<void> removeLogEntry(String id) async {
    await _prepareDailyLogMutation();
    final oldLength = _log.length;
    _log.removeWhere((e) => e.id == id);
    if (_log.length == oldLength) return;
    _localDailyLogDirty = true;
    notifyListeners();
    await _saveDailyLog();
  }

  /// Puts a previously removed entry back (used by the "UNDO" snackbar).
  Future<void> restoreLogEntry(LogEntry entry) async {
    await _prepareDailyLogMutation();
    if (_log.any((e) => e.id == entry.id)) return;
    if (_dateKey(entry.loggedAt) != _currentDay) return;
    _log.add(entry);
    _localDailyLogDirty = true;
    notifyListeners();
    await _saveDailyLog();
  }

  Future<void> _loadDailyLog() async {
    _ensureCurrentDay();
    final key = _dailyLogKey;
    if (key == null) return;
    try {
      await _pendingDailyLogSave;
      final preferences = await SharedPreferences.getInstance();
      if (_isDisposed || _dailyLogKey != key || _user == null) return;
      if (_ensureCurrentDay()) return;
      final stored = preferences.getString(key);
      if (stored == null) return;

      final saved = jsonDecode(stored);
      if (saved is! Map<String, dynamic> ||
          saved['date'] != _currentDay ||
          saved['entries'] is! List) {
        await preferences.remove(key);
        return;
      }

      final entries = (saved['entries'] as List)
          .map((entry) =>
              LogEntry.fromJson(Map<String, dynamic>.from(entry as Map)))
          .where((entry) => _dateKey(entry.loggedAt) == _currentDay)
          .toList();
      if (_isDisposed) return;
      _log
        ..clear()
        ..addAll(entries);
      for (final entry in entries) {
        final id = int.tryParse(entry.id.replaceFirst('log_', ''));
        if (id != null && id >= _nextLogId) _nextLogId = id + 1;
      }
      _dailyLogPersistenceError = null;
    } catch (error) {
      _dailyLogPersistenceError = error.toString();
    }
  }

  Future<void> _prepareDailyLogMutation() async {
    _ensureCurrentDay();
    if (_user?.authToken != null && !_remoteDailyLogLoaded) {
      await syncDailyLog();
    }
  }

  Future<void> _saveDailyLog() async {
    await _saveLocalDailyLog();
    if (_remoteDailyLogLoaded) await _uploadDailyLog();
  }

  Future<void> _saveLocalDailyLog() {
    final key = _dailyLogKey;
    if (key == null) return Future<void>.value();

    final payload = jsonEncode({
      'date': _currentDay,
      'entries': _log.map((entry) => entry.toJson()).toList(),
    });
    final save = _pendingDailyLogSave.then((_) async {
      try {
        final preferences = await SharedPreferences.getInstance();
        await preferences.setString(key, payload);
        if (_dailyLogKey == key) _dailyLogPersistenceError = null;
      } catch (error) {
        if (_dailyLogKey == key) {
          _dailyLogPersistenceError = error.toString();
        }
      }
      if (!_isDisposed) notifyListeners();
    });
    _pendingDailyLogSave = save;
    return save;
  }

  bool _ensureCurrentDay() {
    final today = _dateKey(_clock());
    if (today == _currentDay) return false;

    _currentDay = today;
    _log.clear();
    _nextLogId = 0;
    _remoteDailyLogLoaded = _user?.authToken == null;
    _localDailyLogDirty = false;
    unawaited(_saveLocalDailyLog());
    return true;
  }

  Future<void> syncDailyLog() async {
    final user = _user;
    final token = user?.authToken;
    if (token == null) {
      _remoteDailyLogLoaded = true;
      return;
    }

    _ensureCurrentDay();
    final date = _currentDay;
    try {
      final response = await ApiService.getDailyLog(
        userToken: token,
        date: date,
      );
      if (_isDisposed || _user?.authToken != token) return;
      if (_ensureCurrentDay()) return;

      final rows = response['entries'];
      if (rows is! List) {
        throw const FormatException('The API returned an invalid daily log.');
      }

      if (response['exists'] == true) {
        if (_localDailyLogDirty) {
          await ApiService.saveDailyLog(
            userToken: token,
            date: date,
            entries: _log.map((entry) => entry.toJson()).toList(),
          );
          _localDailyLogDirty = false;
        } else {
          final entries = rows
              .map((entry) =>
                  LogEntry.fromJson(Map<String, dynamic>.from(entry as Map)))
              .where((entry) => _dateKey(entry.loggedAt) == date)
              .toList();
          _log
            ..clear()
            ..addAll(entries);
          _nextLogId = 0;
          for (final entry in entries) {
            final id = int.tryParse(entry.id.replaceFirst('log_', ''));
            if (id != null && id >= _nextLogId) _nextLogId = id + 1;
          }
          await _saveLocalDailyLog();
        }
      } else {
        await ApiService.saveDailyLog(
          userToken: token,
          date: date,
          entries: _log.map((entry) => entry.toJson()).toList(),
        );
        _localDailyLogDirty = false;
      }
      if (_isDisposed || _user?.authToken != token) return;
      _remoteDailyLogLoaded = true;
      _dailyLogSyncError = null;
    } catch (error) {
      if (_user?.authToken == token) {
        _remoteDailyLogLoaded = false;
        _dailyLogSyncError = error.toString();
      }
    }
    if (!_isDisposed) notifyListeners();
  }

  Future<void> _uploadDailyLog() async {
    final token = _user?.authToken;
    if (token == null) return;
    try {
      await ApiService.saveDailyLog(
        userToken: token,
        date: _currentDay,
        entries: _log.map((entry) => entry.toJson()).toList(),
      );
      if (_user?.authToken == token) {
        _dailyLogSyncError = null;
        _localDailyLogDirty = false;
      }
    } catch (error) {
      if (_user?.authToken == token) {
        _dailyLogSyncError = error.toString();
      }
    }
  }

  void _scheduleDayReset() {
    _dayResetTimer?.cancel();
    final now = _clock();
    final tomorrow = DateTime(now.year, now.month, now.day + 1);
    _dayResetTimer = Timer(tomorrow.difference(now), () {
      if (_isDisposed) return;
      final dayChanged = _ensureCurrentDay();
      notifyListeners();
      if (dayChanged) unawaited(syncDailyLog());
      _scheduleDayReset();
    });
  }

  static String _dateKey(DateTime date) =>
      '${date.year.toString().padLeft(4, '0')}-'
      '${date.month.toString().padLeft(2, '0')}-'
      '${date.day.toString().padLeft(2, '0')}';

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) return;
    final dayChanged = _ensureCurrentDay();
    if (dayChanged) {
      notifyListeners();
      unawaited(syncDailyLog());
    }
    _scheduleDayReset();
  }

  @override
  void dispose() {
    _isDisposed = true;
    _dayResetTimer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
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
