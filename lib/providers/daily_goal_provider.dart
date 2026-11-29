import 'package:flutter/foundation.dart';
import '../data/models/daily_goal_history.dart';
import '../providers/auth_provider.dart';

class DailyGoalProvider extends ChangeNotifier {
  final AuthProvider _authProvider;

  WeeklyGoalSummary? _summary;
  List<WeekOverview> _weeks = [];
  final Map<String, List<DailyGoalEntry>> _weekDetailsCache = {};
  final Set<String> _loadingWeeks = {};
  String? _expandedWeekStart;

  DateTime _selectedWeekStart = _mondayOf(DateTime.now());
  bool _isLoading = false;
  bool _isLoadingWeeks = false;
  String? _errorMessage;

  DailyGoalProvider(this._authProvider);

  WeeklyGoalSummary? get summary => _summary;
  List<DailyGoalEntry> get goals => _summary?.goals ?? const [];
  List<WeekOverview> get weeks => _weeks;
  String? get expandedWeekStart => _expandedWeekStart;
  DateTime get selectedWeekStart => _selectedWeekStart;
  bool get isLoading => _isLoading;
  bool get isLoadingWeeks => _isLoadingWeeks;
  String? get errorMessage => _errorMessage;

  bool isWeekLoading(String weekStart) => _loadingWeeks.contains(weekStart);
  List<DailyGoalEntry> goalsForWeek(String weekStart) =>
      _weekDetailsCache[weekStart] ?? const [];

  static DateTime _mondayOf(DateTime date) {
    final d = DateTime(date.year, date.month, date.day);
    return d.subtract(Duration(days: d.weekday - 1));
  }

  static String formatDate(DateTime d) {
    final y = d.year.toString().padLeft(4, '0');
    final m = d.month.toString().padLeft(2, '0');
    final day = d.day.toString().padLeft(2, '0');
    return '$y-$m-$day';
  }

  String get formattedWeekStart => formatDate(_selectedWeekStart);

  Future<void> loadWeeksOverview() async {
    final token = _authProvider.token;
    if (token == null) return;

    _isLoadingWeeks = true;
    _expandedWeekStart = null;
    _weekDetailsCache.clear();
    notifyListeners();

    try {
      _weeks = await _authProvider.apiService.fetchWeeksOverview(token);
      _isLoadingWeeks = false;
      notifyListeners();
    } catch (e) {
      _isLoadingWeeks = false;
      _errorMessage = e.toString();
      notifyListeners();
    }
  }

  /// Expands or collapses a week in Profile -> Weekly Workout History.
  /// Only fetches that week's sessions when the user taps on the week.
  Future<void> toggleWeekExpansion(String weekStart) async {
    if (_expandedWeekStart == weekStart) {
      _expandedWeekStart = null;
      notifyListeners();
      return;
    }

    _expandedWeekStart = weekStart;
    notifyListeners();

    if (!_weekDetailsCache.containsKey(weekStart)) {
      await fetchWeekDetails(weekStart);
    }
  }

  Future<void> fetchWeekDetails(String weekStart) async {
    final token = _authProvider.token;
    if (token == null) return;

    _loadingWeeks.add(weekStart);
    notifyListeners();

    try {
      final res = await _authProvider.apiService.fetchWeeklyGoals(
        token: token,
        weekStart: weekStart,
      );
      _weekDetailsCache[weekStart] = res.goals;
      _loadingWeeks.remove(weekStart);
      notifyListeners();
    } catch (e) {
      _loadingWeeks.remove(weekStart);
      _errorMessage = e.toString();
      notifyListeners();
    }
  }

  Future<void> loadWeeklyGoals({String? weekStart}) async {
    final token = _authProvider.token;
    if (token == null) return;

    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final targetWeek = weekStart ?? formattedWeekStart;
      final fetched = await _authProvider.apiService.fetchWeeklyGoals(
        token: token,
        weekStart: targetWeek,
      );
      _summary = fetched;
      _weekDetailsCache[fetched.weekStartDate] = fetched.goals;
      _isLoading = false;
      notifyListeners();
    } catch (e) {
      _isLoading = false;
      _errorMessage = e.toString();
      notifyListeners();
    }
  }

  Future<void> previousWeek() async {
    _selectedWeekStart = _selectedWeekStart.subtract(const Duration(days: 7));
    await loadWeeklyGoals(weekStart: formattedWeekStart);
  }

  Future<void> nextWeek() async {
    _selectedWeekStart = _selectedWeekStart.add(const Duration(days: 7));
    await loadWeeklyGoals(weekStart: formattedWeekStart);
  }

  Future<void> createGoal({
    required int dayOfWeek,
    required String goalTitle,
    required int targetDurationMin,
    required int targetExercises,
    int completedExercises = 0,
    String intensityLevel = 'MEDIUM',
    String status = 'PLANNED',
    String? notes,
  }) async {
    final token = _authProvider.token;
    if (token == null) return;

    await _authProvider.apiService.createDailyGoal(
      token: token,
      weekStartDate: formattedWeekStart,
      dayOfWeek: dayOfWeek,
      goalTitle: goalTitle,
      targetDurationMin: targetDurationMin,
      targetExercises: targetExercises,
      completedExercises: completedExercises,
      intensityLevel: intensityLevel,
      status: status,
      notes: notes,
    );
    await loadWeeklyGoals(weekStart: formattedWeekStart);
    await loadWeeksOverview();
  }

  Future<void> updateGoal({
    required int id,
    required String weekStartDate,
    required int dayOfWeek,
    required String goalTitle,
    required int targetDurationMin,
    required int targetExercises,
    required int completedExercises,
    required String intensityLevel,
    required String status,
    String? notes,
  }) async {
    final token = _authProvider.token;
    if (token == null) return;

    await _authProvider.apiService.updateDailyGoal(
      token: token,
      id: id,
      weekStartDate: weekStartDate,
      dayOfWeek: dayOfWeek,
      goalTitle: goalTitle,
      targetDurationMin: targetDurationMin,
      targetExercises: targetExercises,
      completedExercises: completedExercises,
      intensityLevel: intensityLevel,
      status: status,
      notes: notes,
    );
    await loadWeeklyGoals(weekStart: weekStartDate);
    await loadWeeksOverview();
  }

  Future<void> deleteGoal(int id) async {
    final token = _authProvider.token;
    if (token == null) return;
    await _authProvider.apiService.deleteDailyGoal(token: token, id: id);
    await loadWeeklyGoals(weekStart: formattedWeekStart);
    await loadWeeksOverview();
  }
}
