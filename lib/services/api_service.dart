import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import '../data/models/daily_goal_history.dart';
import '../data/models/exercise.dart';
import '../data/models/schedule_item.dart';
import '../data/models/user_model.dart';
import '../data/models/water_history.dart';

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

class ApiService {
  String _baseUrl;
  static const Duration _timeout = Duration(seconds: 15);

  ApiService(String baseUrl) : _baseUrl = _normalizeUrl(baseUrl);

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

  Map<String, String> _headers({String? token}) {
    return {
      'Content-Type': 'application/json',
      'Accept': 'application/json',
      if (token != null && token.isNotEmpty) 'Authorization': 'Bearer $token',
    };
  }

  Future<Map<String, dynamic>> checkHealth() async {
    final response = await _send(
      () => http.get(Uri.parse('$_baseUrl/api/auth/health'), headers: _headers()),
    );
    return _decodeMap(response);
  }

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
  }) async {
    final response = await _send(
      () => http.post(
        Uri.parse('$_baseUrl/api/auth/register'),
        headers: _headers(),
        body: jsonEncode({
          'email': email.trim(),
          'password': password,
          'fullName': fullName.trim(),
          'phone': phone?.trim(),
          'fitnessGoal': fitnessGoal,
          'heightCm': heightCm,
          'weightKg': weightKg,
          'age': age,
          'gender': gender,
        }),
      ),
    );

    final data = _decodeMap(response);
    return LoginResult(
      token: data['token'] as String,
      role: data['role'] as String,
      user: UserModel.fromJson(Map<String, dynamic>.from(data['user'] as Map)),
    );
  }

  Future<LoginResult> login({
    required String email,
    required String password,
  }) async {
    final response = await _send(
      () => http.post(
        Uri.parse('$_baseUrl/api/auth/login'),
        headers: _headers(),
        body: jsonEncode({'email': email.trim(), 'password': password}),
      ),
    );

    final data = _decodeMap(response);
    return LoginResult(
      token: data['token'] as String,
      role: data['role'] as String,
      user: UserModel.fromJson(Map<String, dynamic>.from(data['user'] as Map)),
    );
  }

  Future<void> logout(String token) async {
    try {
      await _send(
        () => http.post(
          Uri.parse('$_baseUrl/api/auth/logout'),
          headers: _headers(token: token),
        ),
      );
    } catch (_) {
      // Ignore network errors on logout so local session still clears
    }
  }

  Future<UserModel> fetchMe(String token) async {
    final response = await _send(
      () => http.get(
        Uri.parse('$_baseUrl/api/auth/me'),
        headers: _headers(token: token),
      ),
    );
    return UserModel.fromJson(_decodeMap(response));
  }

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
  }) async {
    final body = <String, dynamic>{
      'fullName': fullName.trim(),
      'phone': phone?.trim(),
      'fitnessGoal': fitnessGoal,
      'heightCm': heightCm,
      'weightKg': weightKg,
      'age': age,
      'gender': gender,
      if (dailyWaterTargetMl != null) 'dailyWaterTargetMl': dailyWaterTargetMl,
      if (password != null && password.isNotEmpty) 'password': password,
    };

    final response = await _send(
      () => http.put(
        Uri.parse('$_baseUrl/api/users/me'),
        headers: _headers(token: token),
        body: jsonEncode(body),
      ),
    );
    return UserModel.fromJson(_decodeMap(response));
  }

  // ==================== ADMIN USER CRUD ====================
  Future<List<UserModel>> adminListUsers(String token) async {
    final response = await _send(
      () => http.get(
        Uri.parse('$_baseUrl/api/admin/users'),
        headers: _headers(token: token),
      ),
    );
    final decoded = jsonDecode(response.body) as List<dynamic>;
    return decoded
        .map((e) => UserModel.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();
  }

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
  }) async {
    final response = await _send(
      () => http.post(
        Uri.parse('$_baseUrl/api/admin/users'),
        headers: _headers(token: token),
        body: jsonEncode({
          'email': email.trim(),
          'password': password,
          'fullName': fullName.trim(),
          'phone': phone?.trim(),
          'fitnessGoal': fitnessGoal,
          'membershipTier': membershipTier,
          'heightCm': heightCm,
          'weightKg': weightKg,
          'age': age,
          'gender': gender,
          'active': active,
        }),
      ),
    );
    return UserModel.fromJson(_decodeMap(response));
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
  }) async {
    final response = await _send(
      () => http.put(
        Uri.parse('$_baseUrl/api/admin/users/$id'),
        headers: _headers(token: token),
        body: jsonEncode({
          'email': email.trim(),
          if (password != null && password.isNotEmpty) 'password': password,
          'fullName': fullName.trim(),
          'phone': phone?.trim(),
          'fitnessGoal': fitnessGoal,
          'membershipTier': membershipTier,
          'heightCm': heightCm,
          'weightKg': weightKg,
          'age': age,
          'gender': gender,
          'active': active,
        }),
      ),
    );
    return UserModel.fromJson(_decodeMap(response));
  }

  Future<void> adminDeleteUser({
    required String token,
    required int id,
  }) async {
    await _send(
      () => http.delete(
        Uri.parse('$_baseUrl/api/admin/users/$id'),
        headers: _headers(token: token),
      ),
    );
  }

  // ==================== EXERCISES (USER READ-ONLY, ADMIN CRUD) ====================
  Future<List<Exercise>> fetchExercises({
    String? muscleGroup,
    String? equipment,
  }) async {
    final query = <String, String>{};
    if (muscleGroup != null && muscleGroup.isNotEmpty && muscleGroup != 'All') {
      query['muscleGroup'] = muscleGroup;
    }
    if (equipment != null && equipment.isNotEmpty && equipment != 'All') {
      query['equipment'] = equipment;
    }
    final uri = Uri.parse('$_baseUrl/api/exercises')
        .replace(queryParameters: query.isEmpty ? null : query);

    final response = await _send(() => http.get(uri, headers: _headers()));
    final decoded = jsonDecode(response.body) as List<dynamic>;
    return decoded
        .map((e) => Exercise.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();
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
  }) async {
    final response = await _send(
      () => http.post(
        Uri.parse('$_baseUrl/api/admin/exercises'),
        headers: _headers(token: token),
        body: jsonEncode({
          if (code != null && code.trim().isNotEmpty) 'code': code.trim(),
          'name': name.trim(),
          'muscleGroup': muscleGroup.trim(),
          'exerciseType': exerciseType.trim(),
          'equipment': equipment.trim(),
          'imageUrl': imageUrl.trim(),
          'youtubeUrl': youtubeUrl?.trim(),
          'instructions': instructions.trim(),
          'defaultDurationSec': defaultDurationSec,
          if (caloriesPerMin != null) 'caloriesPerMin': caloriesPerMin,
        }),
      ),
    );
    return Exercise.fromJson(_decodeMap(response));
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
  }) async {
    final response = await _send(
      () => http.put(
        Uri.parse('$_baseUrl/api/admin/exercises/$id'),
        headers: _headers(token: token),
        body: jsonEncode({
          if (code != null && code.trim().isNotEmpty) 'code': code.trim(),
          'name': name.trim(),
          'muscleGroup': muscleGroup.trim(),
          'exerciseType': exerciseType.trim(),
          'equipment': equipment.trim(),
          'imageUrl': imageUrl.trim(),
          'youtubeUrl': youtubeUrl?.trim(),
          'instructions': instructions.trim(),
          'defaultDurationSec': defaultDurationSec,
          if (caloriesPerMin != null) 'caloriesPerMin': caloriesPerMin,
        }),
      ),
    );
    return Exercise.fromJson(_decodeMap(response));
  }

  Future<void> adminDeleteExercise({
    required String token,
    required int id,
  }) async {
    await _send(
      () => http.delete(
        Uri.parse('$_baseUrl/api/admin/exercises/$id'),
        headers: _headers(token: token),
      ),
    );
  }

  // ==================== WATER HISTORY ====================
  Future<WaterSummary> fetchWaterHistory(String token) async {
    final response = await _send(
      () => http.get(
        Uri.parse('$_baseUrl/api/water-history'),
        headers: _headers(token: token),
      ),
    );
    return WaterSummary.fromJson(_decodeMap(response));
  }

  Future<WaterHistoryEntry> logWaterIntake({
    required String token,
    required int amountMl,
    required String drinkContext,
    String? exerciseName,
    String? note,
  }) async {
    final response = await _send(
      () => http.post(
        Uri.parse('$_baseUrl/api/water-history'),
        headers: _headers(token: token),
        body: jsonEncode({
          'amountMl': amountMl,
          'drinkContext': drinkContext,
          'exerciseName': exerciseName,
          'note': note,
        }),
      ),
    );
    return WaterHistoryEntry.fromJson(_decodeMap(response));
  }

  Future<void> deleteWaterLog({
    required String token,
    required int id,
  }) async {
    await _send(
      () => http.delete(
        Uri.parse('$_baseUrl/api/water-history/$id'),
        headers: _headers(token: token),
      ),
    );
  }

  // ==================== DAILY GOAL HISTORY (WEEKLY) ====================
  Future<List<WeekOverview>> fetchWeeksOverview(String token) async {
    final response = await _send(
      () => http.get(
        Uri.parse('$_baseUrl/api/daily-goals/weeks'),
        headers: _headers(token: token),
      ),
    );
    final decoded = jsonDecode(response.body) as List<dynamic>;
    return decoded
        .map((e) => WeekOverview.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();
  }

  Future<WeeklyGoalSummary> fetchWeeklyGoals({
    required String token,
    String? weekStart,
  }) async {
    final uri = Uri.parse('$_baseUrl/api/daily-goals').replace(
      queryParameters:
          (weekStart != null && weekStart.isNotEmpty) ? {'weekStart': weekStart} : null,
    );
    final response = await _send(
      () => http.get(uri, headers: _headers(token: token)),
    );
    return WeeklyGoalSummary.fromJson(_decodeMap(response));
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
  }) async {
    final response = await _send(
      () => http.post(
        Uri.parse('$_baseUrl/api/daily-goals'),
        headers: _headers(token: token),
        body: jsonEncode({
          'weekStartDate': weekStartDate,
          'dayOfWeek': dayOfWeek,
          'goalTitle': goalTitle.trim(),
          'targetDurationMin': targetDurationMin,
          'targetExercises': targetExercises,
          'completedExercises': completedExercises,
          'intensityLevel': intensityLevel,
          'status': status,
          'notes': notes?.trim(),
        }),
      ),
    );
    return DailyGoalEntry.fromJson(_decodeMap(response));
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
  }) async {
    final response = await _send(
      () => http.put(
        Uri.parse('$_baseUrl/api/daily-goals/$id'),
        headers: _headers(token: token),
        body: jsonEncode({
          'weekStartDate': weekStartDate,
          'dayOfWeek': dayOfWeek,
          'goalTitle': goalTitle.trim(),
          'targetDurationMin': targetDurationMin,
          'targetExercises': targetExercises,
          'completedExercises': completedExercises,
          'intensityLevel': intensityLevel,
          'status': status,
          'notes': notes?.trim(),
        }),
      ),
    );
    return DailyGoalEntry.fromJson(_decodeMap(response));
  }

  Future<void> deleteDailyGoal({
    required String token,
    required int id,
  }) async {
    await _send(
      () => http.delete(
        Uri.parse('$_baseUrl/api/daily-goals/$id'),
        headers: _headers(token: token),
      ),
    );
  }

  // ==================== WEEKLY SCHEDULE (PER-USER IN POSTGRESQL) ====================
  Future<List<ScheduleItem>> fetchWeeklySchedules(String token) async {
    final response = await _send(
      () => http.get(
        Uri.parse('$_baseUrl/api/weekly-schedules'),
        headers: _headers(token: token),
      ),
    );
    final decoded = jsonDecode(response.body) as List<dynamic>;
    return decoded
        .map((e) => ScheduleItem.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();
  }

  Future<ScheduleItem> createWeeklySchedule({
    required String token,
    required ScheduleItem item,
  }) async {
    final response = await _send(
      () => http.post(
        Uri.parse('$_baseUrl/api/weekly-schedules'),
        headers: _headers(token: token),
        body: jsonEncode({
          'dayOfWeek': item.dayOfWeek,
          'timeHour': item.timeHour,
          'timeMinute': item.timeMinute,
          'title': item.title,
          'description': item.description,
          'exerciseIds': item.exerciseIds,
          'restSecondsList': item.restSecondsList,
        }),
      ),
    );
    return ScheduleItem.fromJson(_decodeMap(response));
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
  }) async {
    final response = await _send(
      () => http.post(
        Uri.parse('$_baseUrl/api/weekly-schedules/batch'),
        headers: _headers(token: token),
        body: jsonEncode({
          'daysOfWeek': daysOfWeek,
          'timeHour': timeHour,
          'timeMinute': timeMinute,
          'title': title,
          'description': description,
          'exerciseIds': exerciseIds,
          'restSecondsList': restSecondsList,
        }),
      ),
    );
    final decoded = jsonDecode(response.body) as List<dynamic>;
    return decoded
        .map((e) => ScheduleItem.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();
  }

  Future<ScheduleItem> updateWeeklySchedule({
    required String token,
    required ScheduleItem item,
  }) async {
    final response = await _send(
      () => http.put(
        Uri.parse('$_baseUrl/api/weekly-schedules/${item.id}'),
        headers: _headers(token: token),
        body: jsonEncode({
          'dayOfWeek': item.dayOfWeek,
          'timeHour': item.timeHour,
          'timeMinute': item.timeMinute,
          'title': item.title,
          'description': item.description,
          'exerciseIds': item.exerciseIds,
          'restSecondsList': item.restSecondsList,
        }),
      ),
    );
    return ScheduleItem.fromJson(_decodeMap(response));
  }

  Future<void> deleteWeeklySchedule({
    required String token,
    required int id,
  }) async {
    await _send(
      () => http.delete(
        Uri.parse('$_baseUrl/api/weekly-schedules/$id'),
        headers: _headers(token: token),
      ),
    );
  }

  Future<void> completeWorkoutSessionProgress({
    required String token,
    required int scheduleId,
    required int completedExercises,
    required int totalExercises,
  }) async {
    await _send(
      () => http.post(
        Uri.parse('$_baseUrl/api/weekly-schedules/$scheduleId/complete-progress'),
        headers: _headers(token: token),
        body: jsonEncode({
          'completedExercises': completedExercises,
          'totalExercises': totalExercises,
        }),
      ),
    );
  }

  // ==================== HTTP HELPER ====================
  Future<http.Response> _send(Future<http.Response> Function() requestFn) async {
    try {
      final response = await requestFn().timeout(_timeout);
      if (response.statusCode >= 200 && response.statusCode < 300) {
        return response;
      }
      throw ApiException(
        _extractErrorMessage(response),
        statusCode: response.statusCode,
      );
    } on ApiException {
      rethrow;
    } on TimeoutException {
      throw ApiException(
        'Connection timed out. Make sure the HydroFit Spring Boot server is running at $_baseUrl.',
      );
    } on SocketException {
      throw ApiException(
        'Cannot reach server at $_baseUrl. Check your server URL and ensure Spring Boot is running.',
      );
    } on http.ClientException {
      throw ApiException(
        'Network error connecting to $_baseUrl. Check your server URL and Wi-Fi.',
      );
    } catch (e) {
      throw ApiException('Unexpected error: $e');
    }
  }

  Map<String, dynamic> _decodeMap(http.Response response) {
    if (response.body.isEmpty) return {};
    return Map<String, dynamic>.from(jsonDecode(response.body) as Map);
  }

  String _extractErrorMessage(http.Response response) {
    try {
      final decoded = jsonDecode(response.body);
      if (decoded is Map && decoded['message'] is String) {
        return decoded['message'] as String;
      }
    } catch (_) {}
    return 'Request failed (HTTP ${response.statusCode})';
  }
}
