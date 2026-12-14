import '../data/models/daily_goal_history.dart';
import '../data/models/exercise.dart';
import '../data/models/schedule_item.dart';
import '../data/models/user_model.dart';
import '../data/models/water_history.dart';
import 'local_database_service.dart';

class ApiException implements Exception {
  final String message;
  final int? statusCode;

  ApiException(this.message, {this.statusCode});

  @override
  String toString() => message;
}

class LoginResult {
  final String token;
  final String role;
  final UserModel user;

  const LoginResult({
    required this.token,
    required this.role,
    required this.user,
  });
}

/// Facade backed 100% by local SQLite ([LocalDatabaseService]) on the device,
/// so the APK works completely standalone without any backend server.
class ApiService {
  String _baseUrl;
  final LocalDatabaseService _localDb = LocalDatabaseService.instance;

  ApiService([String baseUrl = 'sqlite://hydrofit_local.db'])
      : _baseUrl = _normalizeUrl(baseUrl);

  String get baseUrl => _baseUrl;

  void updateBaseUrl(String newUrl) {
    _baseUrl = _normalizeUrl(newUrl);
  }

  static String _normalizeUrl(String url) {
    var trimmed = url.trim();
    if (trimmed.endsWith('/')) {
      trimmed = trimmed.substring(0, trimmed.length - 1);
    }
    return trimmed;
  }

  Future<Map<String, dynamic>> checkHealth() => _localDb.checkHealth();

  Future<LoginResult> register({
    required String email,
    required String password,
    required String fullName,
    String? phone,
    String? fitnessGoal,
    double? heightCm,
    double? weightKg,
    int? age,
    String? gender,
  }) {
    return _localDb.register(
      email: email,
      password: password,
      fullName: fullName,
      phone: phone,
      fitnessGoal: fitnessGoal,
      heightCm: heightCm,
      weightKg: weightKg,
      age: age,
      gender: gender,
    );
  }

  Future<LoginResult> login({
    required String email,
    required String password,
  }) {
    return _localDb.login(email: email, password: password);
  }

  Future<void> logout(String token) async {}

  Future<UserModel> fetchMe(String token) => _localDb.fetchMe(token);

  Future<UserModel> updateMyProfile({
    required String token,
    required String fullName,
    String? phone,
    String? fitnessGoal,
    double? heightCm,
    double? weightKg,
    int? age,
    String? gender,
    int? dailyWaterTargetMl,
    String? password,
  }) {
    return _localDb.updateMyProfile(
      token: token,
      fullName: fullName,
      phone: phone,
      fitnessGoal: fitnessGoal,
      heightCm: heightCm,
      weightKg: weightKg,
      age: age,
      gender: gender,
      dailyWaterTargetMl: dailyWaterTargetMl,
      password: password,
    );
  }

  // ==================== ADMIN USER CRUD ====================
  Future<List<UserModel>> adminListUsers(String token) =>
      _localDb.adminListUsers(token);

  Future<UserModel> adminCreateUser({
    required String token,
    required String email,
    required String password,
    required String fullName,
    String? phone,
    String? fitnessGoal,
    String? membershipTier,
    double? heightCm,
    double? weightKg,
    int? age,
    String? gender,
    bool active = true,
  }) {
    return _localDb.adminCreateUser(
      token: token,
      email: email,
      password: password,
      fullName: fullName,
      phone: phone,
      fitnessGoal: fitnessGoal,
      membershipTier: membershipTier,
      heightCm: heightCm,
      weightKg: weightKg,
      age: age,
      gender: gender,
      active: active,
    );
  }

  Future<UserModel> adminUpdateUser({
    required String token,
    required int id,
    required String email,
    String? password,
    required String fullName,
    String? phone,
    String? fitnessGoal,
    String? membershipTier,
    double? heightCm,
    double? weightKg,
    int? age,
    String? gender,
    required bool active,
  }) {
    return _localDb.adminUpdateUser(
      token: token,
      id: id,
      email: email,
      password: password,
      fullName: fullName,
      phone: phone,
      fitnessGoal: fitnessGoal,
      membershipTier: membershipTier,
      heightCm: heightCm,
      weightKg: weightKg,
      age: age,
      gender: gender,
      active: active,
    );
  }

  Future<void> adminDeleteUser({
    required String token,
    required int id,
  }) {
    return _localDb.adminDeleteUser(token: token, id: id);
  }

  // ==================== EXERCISES ====================
  Future<List<Exercise>> fetchExercises({
    String? muscleGroup,
    String? equipment,
  }) {
    return _localDb.fetchExercises(
      muscleGroup: muscleGroup,
      equipment: equipment,
    );
  }

  Future<Exercise> adminCreateExercise({
    required String token,
    String? code,
    required String name,
    required String muscleGroup,
    required String exerciseType,
    required String equipment,
    required String imageUrl,
    String? youtubeUrl,
    required String instructions,
    int defaultDurationSec = 30,
    double? caloriesPerMin,
  }) {
    return _localDb.adminCreateExercise(
      token: token,
      code: code,
      name: name,
      muscleGroup: muscleGroup,
      exerciseType: exerciseType,
      equipment: equipment,
      imageUrl: imageUrl,
      youtubeUrl: youtubeUrl,
      instructions: instructions,
      defaultDurationSec: defaultDurationSec,
      caloriesPerMin: caloriesPerMin,
    );
  }

  Future<Exercise> adminUpdateExercise({
    required String token,
    required int id,
    String? code,
    required String name,
    required String muscleGroup,
    required String exerciseType,
    required String equipment,
    required String imageUrl,
    String? youtubeUrl,
    required String instructions,
    int defaultDurationSec = 30,
    double? caloriesPerMin,
  }) {
    return _localDb.adminUpdateExercise(
      token: token,
      id: id,
      code: code,
      name: name,
      muscleGroup: muscleGroup,
      exerciseType: exerciseType,
      equipment: equipment,
      imageUrl: imageUrl,
      youtubeUrl: youtubeUrl,
      instructions: instructions,
      defaultDurationSec: defaultDurationSec,
      caloriesPerMin: caloriesPerMin,
    );
  }

  Future<void> adminDeleteExercise({
    required String token,
    required int id,
  }) {
    return _localDb.adminDeleteExercise(token: token, id: id);
  }

  // ==================== WATER HISTORY ====================
  Future<WaterSummary> fetchWaterHistory(String token) =>
      _localDb.fetchWaterHistory(token);

  Future<WaterHistoryEntry> logWaterIntake({
    required String token,
    required int amountMl,
    required String drinkContext,
    String? exerciseName,
    String? note,
  }) {
    return _localDb.logWaterIntake(
      token: token,
      amountMl: amountMl,
      drinkContext: drinkContext,
      exerciseName: exerciseName,
      note: note,
    );
  }

  Future<void> deleteWaterLog({
    required String token,
    required int id,
  }) {
    return _localDb.deleteWaterLog(token: token, id: id);
  }

  // ==================== DAILY GOAL HISTORY ====================
  Future<List<WeekOverview>> fetchWeeksOverview(String token) =>
      _localDb.fetchWeeksOverview(token);

  Future<WeeklyGoalSummary> fetchWeeklyGoals({
    required String token,
    String? weekStart,
  }) {
    return _localDb.fetchWeeklyGoals(token: token, weekStart: weekStart);
  }

  Future<DailyGoalEntry> createDailyGoal({
    required String token,
    required String weekStartDate,
    required int dayOfWeek,
    required String goalTitle,
    required int targetDurationMin,
    required int targetExercises,
    int completedExercises = 0,
    String intensityLevel = 'MEDIUM',
    String status = 'PLANNED',
    String? notes,
  }) {
    return _localDb.createDailyGoal(
      token: token,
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
  }

  Future<DailyGoalEntry> updateDailyGoal({
    required String token,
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
  }) {
    return _localDb.updateDailyGoal(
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
  }

  Future<void> deleteDailyGoal({
    required String token,
    required int id,
  }) {
    return _localDb.deleteDailyGoal(token: token, id: id);
  }

  // ==================== WEEKLY SCHEDULE ====================
  Future<List<ScheduleItem>> fetchWeeklySchedules(String token) =>
      _localDb.fetchWeeklySchedules(token);

  Future<ScheduleItem> createWeeklySchedule({
    required String token,
    required ScheduleItem item,
  }) {
    return _localDb.createWeeklySchedule(token: token, item: item);
  }

  Future<List<ScheduleItem>> createWeeklyScheduleBatch({
    required String token,
    required List<int> daysOfWeek,
    required int timeHour,
    required int timeMinute,
    required String title,
    String? description,
    required List<String> exerciseIds,
    required List<int> restSecondsList,
  }) {
    return _localDb.createWeeklyScheduleBatch(
      token: token,
      daysOfWeek: daysOfWeek,
      timeHour: timeHour,
      timeMinute: timeMinute,
      title: title,
      description: description,
      exerciseIds: exerciseIds,
      restSecondsList: restSecondsList,
    );
  }

  Future<ScheduleItem> updateWeeklySchedule({
    required String token,
    required ScheduleItem item,
  }) {
    return _localDb.updateWeeklySchedule(token: token, item: item);
  }

  Future<void> deleteWeeklySchedule({
    required String token,
    required int id,
  }) {
    return _localDb.deleteWeeklySchedule(token: token, id: id);
  }

  Future<void> completeWorkoutSessionProgress({
    required String token,
    required int scheduleId,
    required int completedExercises,
    required int totalExercises,
  }) {
    return _localDb.completeWorkoutSessionProgress(
      token: token,
      scheduleId: scheduleId,
      completedExercises: completedExercises,
      totalExercises: totalExercises,
    );
  }
}
