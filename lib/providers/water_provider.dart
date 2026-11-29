import 'package:flutter/foundation.dart';
import '../data/models/water_history.dart';
import '../providers/auth_provider.dart';

class WaterProvider extends ChangeNotifier {
  final AuthProvider _authProvider;

  WaterSummary? _summary;
  bool _isLoading = false;
  bool _isLogging = false;
  bool _isWorkoutActive = false;
  String? _errorMessage;

  WaterProvider(this._authProvider);

  WaterSummary? get summary => _summary;
  int get todayTotalMl => _summary?.todayTotalMl ?? 0;
  int get dailyTargetMl =>
      _summary?.dailyTargetMl ??
      (_authProvider.currentUser?.dailyWaterTargetMl ?? 2000);
  int get remainingMl => _summary?.remainingMl ?? (dailyTargetMl - todayTotalMl).clamp(0, dailyTargetMl);
  int get exceededMl => _summary?.exceededMl ?? (todayTotalMl > dailyTargetMl ? todayTotalMl - dailyTargetMl : 0);
  bool get targetReached => todayTotalMl >= dailyTargetMl;
  List<WaterHistoryEntry> get records => _summary?.records ?? const [];

  bool get isLoading => _isLoading;
  bool get isLogging => _isLogging;
  /// True ONLY when an exercise countdown/training session is actively running.
  /// Water drinking button is locked ONLY when [isWorkoutActive] is true.
  bool get isWorkoutActive => _isWorkoutActive;
  String? get errorMessage => _errorMessage;

  void setWorkoutActive(bool active) {
    if (_isWorkoutActive != active) {
      _isWorkoutActive = active;
      notifyListeners();
    }
  }

  Future<void> loadWaterHistory() async {
    final token = _authProvider.token;
    if (token == null) return;

    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _summary = await _authProvider.apiService.fetchWaterHistory(token);
      _isLoading = false;
      notifyListeners();
    } catch (e) {
      _isLoading = false;
      _errorMessage = e.toString();
      notifyListeners();
    }
  }

  Future<WaterHistoryEntry?> logWater({
    required int amountMl,
    required String drinkContext,
    String? exerciseName,
    String? note,
  }) async {
    final token = _authProvider.token;
    if (token == null) {
      throw Exception('Please sign in first.');
    }
    if (_isWorkoutActive) {
      throw Exception('Water intake is locked while active workout timer is running.');
    }

    _isLogging = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final entry = await _authProvider.apiService.logWaterIntake(
        token: token,
        amountMl: amountMl,
        drinkContext: drinkContext,
        exerciseName: exerciseName,
        note: note,
      );
      await loadWaterHistory();
      _isLogging = false;
      notifyListeners();
      return entry;
    } catch (e) {
      _isLogging = false;
      _errorMessage = e.toString();
      notifyListeners();
      rethrow;
    }
  }

  Future<void> deleteWaterLog(int id) async {
    final token = _authProvider.token;
    if (token == null) return;
    await _authProvider.apiService.deleteWaterLog(token: token, id: id);
    await loadWaterHistory();
  }
}
