import 'package:sqflite/sqflite.dart';
import '../data/db/database_helper.dart';
import '../data/models/daily_goal_history.dart';
import '../data/models/exercise.dart';
import '../data/models/schedule_item.dart';
import '../data/models/user_model.dart';
import '../data/models/water_history.dart';
import 'api_service.dart';

class _LocalSession {
  final String role; // 'USER' or 'ADMIN'
  final int ownerId;
  const _LocalSession(this.role, this.ownerId);

  bool get isAdmin => role == 'ADMIN';
  String get ownerColumn => isAdmin ? 'admin_id' : 'user_id';
}

/// 100% local SQLite implementation of all HydroFit features
/// (Authentication, Profile, Admin CRUD, Exercises, Schedules, Water & Goals).
class LocalDatabaseService {
  LocalDatabaseService._internal();
  static final LocalDatabaseService instance = LocalDatabaseService._internal();

  Future<Database> get _db => DatabaseHelper.instance.database;

  _LocalSession _requireSession(String token) {
    final parts = token.split(':');
    if (parts.length == 3 && parts[0] == 'local') {
      final role = parts[1].toUpperCase();
      final id = int.tryParse(parts[2]);
      if ((role == 'USER' || role == 'ADMIN') && id != null && id > 0) {
        return _LocalSession(role, id);
      }
    }
    throw ApiException('Session expired. Please sign in again.', statusCode: 401);
  }

  void _requireAdmin(_LocalSession session) {
    if (!session.isAdmin) {
      throw ApiException('Administrator permission required.', statusCode: 403);
    }
  }

  static String _formatDate(DateTime d) {
    final y = d.year.toString().padLeft(4, '0');
    final m = d.month.toString().padLeft(2, '0');
    final day = d.day.toString().padLeft(2, '0');
    return '$y-$m-$day';
  }

  static DateTime _mondayOf(DateTime date) {
    final d = DateTime(date.year, date.month, date.day);
    return d.subtract(Duration(days: d.weekday - 1));
  }

  static String? _blankToNull(String? v) {
    if (v == null || v.trim().isEmpty) return null;
    return v.trim();
  }

  UserModel _userFromRow(Map<String, Object?> row, {required String role}) {
    return UserModel(
      id: (row['id'] as num).toInt(),
      email: row['email'] as String,
      fullName: row['full_name'] as String,
      phone: row['phone'] as String?,
      fitnessGoal: row['fitness_goal'] as String? ??
          (role == 'ADMIN' ? 'System & Exercise Curation' : 'General Fitness'),
      membershipTier: row['membership_tier'] as String? ??
          (role == 'ADMIN' ? 'Admin' : 'Standard'),
      heightCm: (row['height_cm'] as num?)?.toDouble(),
      weightKg: (row['weight_kg'] as num?)?.toDouble(),
      age: (row['age'] as num?)?.toInt(),
      gender: row['gender'] as String?,
      dailyWaterTargetMl: (row['daily_water_target_ml'] as num?)?.toInt() ?? 2000,
      role: role == 'ADMIN' ? 'ADMIN' : ((row['role'] as String?) ?? 'USER'),
      active: ((row['active'] as num?)?.toInt() ?? 1) == 1,
      createdAt: row['created_at'] as String?,
    );
  }

  Exercise _exerciseFromRow(Map<String, Object?> row) {
    return Exercise(
      dbId: (row['id'] as num).toInt(),
      id: row['code'] as String,
      name: row['name'] as String,
      muscleGroup: row['muscle_group'] as String,
      exerciseType: row['exercise_type'] as String,
      equipment: row['equipment'] as String,
      gifAssetPath: row['image_url'] as String,
      youtubeUrl: row['youtube_url'] as String?,
      instructions: row['instructions'] as String,
      defaultDurationSec: (row['default_duration_sec'] as num?)?.toInt() ?? 30,
      caloriesPerMin: (row['calories_per_min'] as num?)?.toDouble(),
    );
  }

  // ==================== HEALTH / DB STATUS ====================
  Future<Map<String, dynamic>> checkHealth() async {
    final db = await _db;
    final userCount = Sqflite.firstIntValue(
          await db.rawQuery('SELECT COUNT(*) FROM user'),
        ) ??
        0;
    final adminCount = Sqflite.firstIntValue(
          await db.rawQuery('SELECT COUNT(*) FROM admin'),
        ) ??
        0;
    final exerciseCount = Sqflite.firstIntValue(
          await db.rawQuery('SELECT COUNT(*) FROM exercise'),
        ) ??
        0;
    return {
      'status': 'UP',
      'database': '${DatabaseHelper.dbName} (SQLite Local)',
      'users': userCount,
      'admins': adminCount,
      'exercises': exerciseCount,
    };
  }

  // ==================== AUTH ====================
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
    final db = await _db;
    final cleanEmail = email.trim().toLowerCase();
    if (cleanEmail.isEmpty || !cleanEmail.contains('@')) {
      throw ApiException('Enter a valid email address.', statusCode: 400);
    }
    if (password.length < 4) {
      throw ApiException('Password must be at least 4 characters.', statusCode: 400);
    }
    if (fullName.trim().isEmpty) {
      throw ApiException('Full name is required.', statusCode: 400);
    }

    final existingAdmin = await db.query(
      'admin',
      where: 'LOWER(email) = ?',
      whereArgs: [cleanEmail],
      limit: 1,
    );
    if (existingAdmin.isNotEmpty) {
      throw ApiException('This email is reserved for administrators.', statusCode: 400);
    }

    final existingUser = await db.query(
      'user',
      where: 'LOWER(email) = ?',
      whereArgs: [cleanEmail],
      limit: 1,
    );
    if (existingUser.isNotEmpty) {
      throw ApiException('An account with this email already exists.', statusCode: 409);
    }

    final nowIso = DateTime.now().toUtc().toIso8601String();
    final targetWater = DatabaseHelper.computeWaterTarget(weightKg);
    final id = await db.insert('user', {
      'email': cleanEmail,
      'password': password,
      'full_name': fullName.trim(),
      'phone': _blankToNull(phone),
      'fitness_goal': _blankToNull(fitnessGoal) ?? 'General Fitness',
      'membership_tier': 'Standard',
      'height_cm': heightCm,
      'weight_kg': weightKg,
      'age': age,
      'gender': _blankToNull(gender),
      'daily_water_target_ml': targetWater,
      'role': 'USER',
      'active': 1,
      'created_at': nowIso,
    });

    final createdRows = await db.query('user', where: 'id = ?', whereArgs: [id]);
    final user = _userFromRow(createdRows.first, role: 'USER');
    return LoginResult(
      token: 'local:USER:$id',
      role: 'USER',
      user: user,
    );
  }

  Future<LoginResult> login({
    required String email,
    required String password,
  }) async {
    final db = await _db;
    final cleanEmail = email.trim().toLowerCase();

    // 1. Check admin table first
    final admins = await db.query(
      'admin',
      where: 'LOWER(email) = ?',
      whereArgs: [cleanEmail],
      limit: 1,
    );
    if (admins.isNotEmpty) {
      final row = admins.first;
      if (row['password'] != password) {
        throw ApiException('Invalid admin email or password.', statusCode: 401);
      }
      if (((row['active'] as num?)?.toInt() ?? 1) != 1) {
        throw ApiException('This admin account is inactive.', statusCode: 403);
      }
      final user = _userFromRow(row, role: 'ADMIN');
      return LoginResult(
        token: 'local:ADMIN:${user.id}',
        role: 'ADMIN',
        user: user,
      );
    }

    // 2. Check user table
    final users = await db.query(
      'user',
      where: 'LOWER(email) = ?',
      whereArgs: [cleanEmail],
      limit: 1,
    );
    if (users.isEmpty || users.first['password'] != password) {
      throw ApiException('Invalid email or password.', statusCode: 401);
    }
    final row = users.first;
    if (((row['active'] as num?)?.toInt() ?? 1) != 1) {
      throw ApiException(
        'Your HydroFit membership account is inactive. Please contact Admin.',
        statusCode: 403,
      );
    }
    final user = _userFromRow(row, role: 'USER');
    return LoginResult(
      token: 'local:USER:${user.id}',
      role: 'USER',
      user: user,
    );
  }

  Future<UserModel> fetchMe(String token) async {
    final session = _requireSession(token);
    final db = await _db;
    final table = session.isAdmin ? 'admin' : 'user';
    final rows = await db.query(
      table,
      where: 'id = ?',
      whereArgs: [session.ownerId],
      limit: 1,
    );
    if (rows.isEmpty) {
      throw ApiException('Account not found.', statusCode: 401);
    }
    return _userFromRow(rows.first, role: session.role);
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
    final session = _requireSession(token);
    final db = await _db;
    final table = session.isAdmin ? 'admin' : 'user';

    final existingRows = await db.query(
      table,
      where: 'id = ?',
      whereArgs: [session.ownerId],
      limit: 1,
    );
    if (existingRows.isEmpty) {
      throw ApiException('Account not found.', statusCode: 404);
    }

    final resolvedWater = dailyWaterTargetMl ??
        (weightKg != null && weightKg > 0
            ? DatabaseHelper.computeWaterTarget(weightKg)
            : (existingRows.first['daily_water_target_ml'] as num?)?.toInt() ?? 2000);

    final values = <String, Object?>{
      'full_name': fullName.trim(),
      'phone': _blankToNull(phone),
      'height_cm': heightCm,
      'weight_kg': weightKg,
      'age': age,
      'gender': _blankToNull(gender),
      'daily_water_target_ml': resolvedWater,
    };
    if (!session.isAdmin && fitnessGoal != null) {
      values['fitness_goal'] = _blankToNull(fitnessGoal) ?? 'General Fitness';
    }
    if (password != null && password.isNotEmpty) {
      if (password.length < 4) {
        throw ApiException('Password must be at least 4 characters.', statusCode: 400);
      }
      values['password'] = password;
    }

    await db.update(table, values, where: 'id = ?', whereArgs: [session.ownerId]);
    final updatedRows = await db.query(table, where: 'id = ?', whereArgs: [session.ownerId]);
    return _userFromRow(updatedRows.first, role: session.role);
  }

  // ==================== ADMIN USER CRUD ====================
  Future<List<UserModel>> adminListUsers(String token) async {
    final session = _requireSession(token);
    _requireAdmin(session);
    final db = await _db;
    final rows = await db.query('user', orderBy: 'id ASC');
    return rows.map((r) => _userFromRow(r, role: 'USER')).toList();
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
    final session = _requireSession(token);
    _requireAdmin(session);
    final db = await _db;
    final cleanEmail = email.trim().toLowerCase();

    final dup = await db.query(
      'user',
      where: 'LOWER(email) = ?',
      whereArgs: [cleanEmail],
      limit: 1,
    );
    if (dup.isNotEmpty) {
      throw ApiException('An account with this email already exists.', statusCode: 409);
    }

    final id = await db.insert('user', {
      'email': cleanEmail,
      'password': password,
      'full_name': fullName.trim(),
      'phone': _blankToNull(phone),
      'fitness_goal': _blankToNull(fitnessGoal) ?? 'General Fitness',
      'membership_tier': _blankToNull(membershipTier) ?? 'Standard',
      'height_cm': heightCm,
      'weight_kg': weightKg,
      'age': age,
      'gender': _blankToNull(gender),
      'daily_water_target_ml': DatabaseHelper.computeWaterTarget(weightKg),
      'role': 'USER',
      'active': active ? 1 : 0,
      'created_at': DateTime.now().toUtc().toIso8601String(),
    });
    final rows = await db.query('user', where: 'id = ?', whereArgs: [id]);
    return _userFromRow(rows.first, role: 'USER');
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
    final session = _requireSession(token);
    _requireAdmin(session);
    final db = await _db;
    final cleanEmail = email.trim().toLowerCase();

    final dup = await db.query(
      'user',
      where: 'LOWER(email) = ? AND id != ?',
      whereArgs: [cleanEmail, id],
      limit: 1,
    );
    if (dup.isNotEmpty) {
      throw ApiException('Another user already uses this email.', statusCode: 409);
    }

    final existing = await db.query('user', where: 'id = ?', whereArgs: [id]);
    if (existing.isEmpty) {
      throw ApiException('User not found.', statusCode: 404);
    }

    final values = <String, Object?>{
      'email': cleanEmail,
      'full_name': fullName.trim(),
      'phone': _blankToNull(phone),
      'fitness_goal': _blankToNull(fitnessGoal) ?? 'General Fitness',
      'membership_tier': _blankToNull(membershipTier) ?? 'Standard',
      'height_cm': heightCm,
      'weight_kg': weightKg,
      'age': age,
      'gender': _blankToNull(gender),
      'daily_water_target_ml': weightKg != null && weightKg > 0
          ? DatabaseHelper.computeWaterTarget(weightKg)
          : (existing.first['daily_water_target_ml'] as num?)?.toInt() ?? 2000,
      'active': active ? 1 : 0,
    };
    if (password != null && password.isNotEmpty) {
      values['password'] = password;
    }

    await db.update('user', values, where: 'id = ?', whereArgs: [id]);
    final rows = await db.query('user', where: 'id = ?', whereArgs: [id]);
    return _userFromRow(rows.first, role: 'USER');
  }

  Future<void> adminDeleteUser({
    required String token,
    required int id,
  }) async {
    final session = _requireSession(token);
    _requireAdmin(session);
    final db = await _db;
    await db.delete('user', where: 'id = ?', whereArgs: [id]);
  }

  // ==================== EXERCISES ====================
  Future<List<Exercise>> fetchExercises({
    String? muscleGroup,
    String? equipment,
  }) async {
    final db = await _db;
    final whereParts = <String>[];
    final args = <Object?>[];

    if (muscleGroup != null && muscleGroup.isNotEmpty && muscleGroup != 'All') {
      whereParts.add('LOWER(muscle_group) = ?');
      args.add(muscleGroup.toLowerCase());
    }
    if (equipment != null && equipment.isNotEmpty && equipment != 'All') {
      whereParts.add('LOWER(equipment) = ?');
      args.add(equipment.toLowerCase());
    }

    final rows = await db.query(
      'exercise',
      where: whereParts.isEmpty ? null : whereParts.join(' AND '),
      whereArgs: args.isEmpty ? null : args,
      orderBy: 'id ASC',
    );
    return rows.map(_exerciseFromRow).toList();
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
    final session = _requireSession(token);
    _requireAdmin(session);
    final db = await _db;
    final nowIso = DateTime.now().toUtc().toIso8601String();
    final generatedCode = (code != null && code.trim().isNotEmpty)
        ? code.trim()
        : '${muscleGroup.toLowerCase().replaceAll(' ', '_')}_${DateTime.now().millisecondsSinceEpoch}';

    final dup = await db.query(
      'exercise',
      where: 'LOWER(code) = ?',
      whereArgs: [generatedCode.toLowerCase()],
      limit: 1,
    );
    if (dup.isNotEmpty) {
      throw ApiException('Exercise code "$generatedCode" already exists.', statusCode: 409);
    }

    final id = await db.insert('exercise', {
      'code': generatedCode,
      'name': name.trim(),
      'muscle_group': muscleGroup.trim(),
      'exercise_type': exerciseType.trim(),
      'equipment': equipment.trim(),
      'image_url': imageUrl.trim(),
      'youtube_url': _blankToNull(youtubeUrl),
      'instructions': instructions.trim(),
      'default_duration_sec': defaultDurationSec,
      'calories_per_min': caloriesPerMin ?? 6.5,
      'created_by_admin_id': session.ownerId,
      'created_at': nowIso,
      'updated_at': nowIso,
    });
    final rows = await db.query('exercise', where: 'id = ?', whereArgs: [id]);
    return _exerciseFromRow(rows.first);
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
    final session = _requireSession(token);
    _requireAdmin(session);
    final db = await _db;
    final nowIso = DateTime.now().toUtc().toIso8601String();

    final existing = await db.query('exercise', where: 'id = ?', whereArgs: [id]);
    if (existing.isEmpty) {
      throw ApiException('Exercise not found.', statusCode: 404);
    }

    final resolvedCode = (code != null && code.trim().isNotEmpty)
        ? code.trim()
        : (existing.first['code'] as String);

    await db.update(
      'exercise',
      {
        'code': resolvedCode,
        'name': name.trim(),
        'muscle_group': muscleGroup.trim(),
        'exercise_type': exerciseType.trim(),
        'equipment': equipment.trim(),
        'image_url': imageUrl.trim(),
        'youtube_url': _blankToNull(youtubeUrl),
        'instructions': instructions.trim(),
        'default_duration_sec': defaultDurationSec,
        'calories_per_min': caloriesPerMin ?? existing.first['calories_per_min'] ?? 6.5,
        'updated_at': nowIso,
      },
      where: 'id = ?',
      whereArgs: [id],
    );
    final rows = await db.query('exercise', where: 'id = ?', whereArgs: [id]);
    return _exerciseFromRow(rows.first);
  }

  Future<void> adminDeleteExercise({
    required String token,
    required int id,
  }) async {
    final session = _requireSession(token);
    _requireAdmin(session);
    final db = await _db;
    await db.delete('exercise', where: 'id = ?', whereArgs: [id]);
  }

  // ==================== WATER HISTORY ====================
  Future<int> _resolveDailyTarget(_LocalSession session) async {
    final db = await _db;
    final table = session.isAdmin ? 'admin' : 'user';
    final rows = await db.query(
      table,
      columns: ['daily_water_target_ml'],
      where: 'id = ?',
      whereArgs: [session.ownerId],
      limit: 1,
    );
    if (rows.isEmpty) return 2000;
    return (rows.first['daily_water_target_ml'] as num?)?.toInt() ?? 2000;
  }

  WaterHistoryEntry _waterFromRow(Map<String, Object?> row) {
    final ownerId = (row['user_id'] as num?)?.toInt() ??
        (row['admin_id'] as num?)?.toInt() ??
        0;
    return WaterHistoryEntry(
      id: (row['id'] as num).toInt(),
      userId: ownerId,
      amountMl: (row['amount_ml'] as num).toInt(),
      drinkContext: (row['drink_context'] as String?) ?? 'NORMAL',
      dailyTargetMl: (row['daily_target_ml'] as num?)?.toInt() ?? 2000,
      exerciseName: row['exercise_name'] as String?,
      note: row['note'] as String?,
      recordedAt:
          DateTime.tryParse((row['recorded_at'] as String?) ?? '')?.toLocal() ??
              DateTime.now(),
    );
  }

  Future<WaterSummary> fetchWaterHistory(String token) async {
    final session = _requireSession(token);
    final db = await _db;
    final dailyTargetMl = await _resolveDailyTarget(session);

    final rows = await db.query(
      'water_history',
      where: '${session.ownerColumn} = ?',
      whereArgs: [session.ownerId],
      orderBy: 'recorded_at DESC, id DESC',
    );
    final entries = rows.map(_waterFromRow).toList();

    final now = DateTime.now();
    final todayTotal = entries
        .where((e) =>
            e.recordedAt.year == now.year &&
            e.recordedAt.month == now.month &&
            e.recordedAt.day == now.day)
        .fold<int>(0, (sum, e) => sum + e.amountMl);

    final remaining = (dailyTargetMl - todayTotal).clamp(0, dailyTargetMl);
    final exceeded = todayTotal > dailyTargetMl ? (todayTotal - dailyTargetMl) : 0;

    return WaterSummary(
      todayTotalMl: todayTotal,
      dailyTargetMl: dailyTargetMl,
      remainingMl: remaining,
      exceededMl: exceeded,
      targetReached: todayTotal >= dailyTargetMl,
      records: entries,
    );
  }

  Future<WaterHistoryEntry> logWaterIntake({
    required String token,
    required int amountMl,
    required String drinkContext,
    String? exerciseName,
    String? note,
  }) async {
    final session = _requireSession(token);
    final context = drinkContext.trim().toUpperCase();
    if (context != 'WORKOUT_REST' && context != 'NORMAL') {
      throw ApiException('drinkContext must be WORKOUT_REST or NORMAL.', statusCode: 400);
    }
    if (context == 'WORKOUT_REST' && (amountMl < 100 || amountMl > 200)) {
      throw ApiException(
        'During workout rest breaks, water intake must be between 100 and 200 mL to avoid cramps.',
        statusCode: 400,
      );
    }
    if (context == 'NORMAL' && (amountMl < 300 || amountMl > 500)) {
      throw ApiException(
        'Normal daily water intake should be between 300 and 500 mL.',
        statusCode: 400,
      );
    }

    final db = await _db;
    final dailyTargetMl = await _resolveDailyTarget(session);
    final id = await db.insert('water_history', {
      'user_id': session.isAdmin ? null : session.ownerId,
      'admin_id': session.isAdmin ? session.ownerId : null,
      'amount_ml': amountMl,
      'drink_context': context,
      'daily_target_ml': dailyTargetMl,
      'exercise_name': _blankToNull(exerciseName),
      'note': _blankToNull(note),
      'recorded_at': DateTime.now().toUtc().toIso8601String(),
    });
    final rows = await db.query('water_history', where: 'id = ?', whereArgs: [id]);
    return _waterFromRow(rows.first);
  }

  Future<void> deleteWaterLog({
    required String token,
    required int id,
  }) async {
    final session = _requireSession(token);
    final db = await _db;
    await db.delete(
      'water_history',
      where: 'id = ? AND ${session.ownerColumn} = ?',
      whereArgs: [id, session.ownerId],
    );
  }

  // ==================== WEEKLY SCHEDULE ====================
  Future<ScheduleItem> _hydrateSchedule(Database db, Map<String, Object?> row) async {
    final schedId = (row['id'] as num).toInt();
    final linkRows = await db.query(
      'weekly_schedule_exercise',
      where: 'weekly_schedule_id = ?',
      whereArgs: [schedId],
      orderBy: 'sort_order ASC, id ASC',
    );
    final exIds = linkRows.map((l) => l['exercise_code'] as String).toList();
    final rests = linkRows.map((l) => (l['rest_seconds_after'] as num).toInt()).toList();
    final createdIso = row['created_at'] as String?;
    final createdMs = createdIso != null
        ? (DateTime.tryParse(createdIso)?.millisecondsSinceEpoch ??
            DateTime.now().millisecondsSinceEpoch)
        : DateTime.now().millisecondsSinceEpoch;

    return ScheduleItem(
      id: schedId,
      dayOfWeek: (row['day_of_week'] as num).toInt(),
      timeHour: (row['time_hour'] as num).toInt(),
      timeMinute: (row['time_minute'] as num).toInt(),
      title: row['title'] as String,
      description: row['description'] as String?,
      createdAt: createdMs,
      exerciseIds: exIds,
      restSecondsList: rests,
    );
  }

  Future<List<ScheduleItem>> fetchWeeklySchedules(String token) async {
    final session = _requireSession(token);
    final db = await _db;
    final rows = await db.query(
      'weekly_schedule',
      where: '${session.ownerColumn} = ?',
      whereArgs: [session.ownerId],
      orderBy: 'day_of_week ASC, time_hour ASC, time_minute ASC, id ASC',
    );
    final result = <ScheduleItem>[];
    for (final row in rows) {
      result.add(await _hydrateSchedule(db, row));
    }
    return result;
  }

  Future<void> _attachOrderedExercises(
    Transaction txn,
    int scheduleId,
    List<String> exerciseCodes,
    List<int> restSecondsList,
  ) async {
    for (var i = 0; i < exerciseCodes.length; i++) {
      final code = exerciseCodes[i];
      final exRows = await txn.query(
        'exercise',
        columns: ['id', 'code'],
        where: 'LOWER(code) = ?',
        whereArgs: [code.toLowerCase()],
        limit: 1,
      );
      if (exRows.isEmpty) continue;
      final exId = (exRows.first['id'] as num).toInt();
      final resolvedCode = exRows.first['code'] as String;
      final restAfter = i < restSecondsList.length
          ? restSecondsList[i]
          : (i < exerciseCodes.length - 1 ? 60 : 0);

      await txn.insert('weekly_schedule_exercise', {
        'weekly_schedule_id': scheduleId,
        'exercise_id': exId,
        'exercise_code': resolvedCode,
        'sort_order': i + 1,
        'rest_seconds_after': restAfter,
      });
    }
  }

  Future<void> _syncCurrentWeekGoal(
    Transaction txn,
    _LocalSession session,
    int scheduleId,
    int dayOfWeek,
    String title,
    String? description,
    int exerciseCount,
  ) async {
    final monday = _mondayOf(DateTime.now());
    final weekStartStr = _formatDate(monday);
    final goalDateStr = _formatDate(monday.add(Duration(days: dayOfWeek - 1)));
    final count = exerciseCount > 0 ? exerciseCount : 1;
    final estMin = (count * 8) < 15 ? 15 : (count * 8);
    final intensity = count >= 5 ? 'HIGH' : (count >= 3 ? 'MEDIUM' : 'LOW');
    final nowIso = DateTime.now().toUtc().toIso8601String();

    final existing = await txn.query(
      'daily_goal_history',
      where: 'weekly_schedule_id = ? AND week_start_date = ?',
      whereArgs: [scheduleId, weekStartStr],
      limit: 1,
    );

    if (existing.isEmpty) {
      await txn.insert('daily_goal_history', {
        'user_id': session.isAdmin ? null : session.ownerId,
        'admin_id': session.isAdmin ? session.ownerId : null,
        'weekly_schedule_id': scheduleId,
        'week_start_date': weekStartStr,
        'day_of_week': dayOfWeek,
        'goal_date': goalDateStr,
        'goal_title': title,
        'target_duration_min': estMin,
        'target_exercises': count,
        'completed_exercises': 0,
        'intensity_level': intensity,
        'status': 'PLANNED',
        'adherence_percent': 0,
        'notes': description,
        'created_at': nowIso,
        'updated_at': nowIso,
      });
    } else {
      await txn.update(
        'daily_goal_history',
        {
          'day_of_week': dayOfWeek,
          'goal_date': goalDateStr,
          'goal_title': title,
          'target_duration_min': estMin,
          'target_exercises': count,
          'intensity_level': intensity,
          'notes': description,
          'updated_at': nowIso,
        },
        where: 'id = ?',
        whereArgs: [existing.first['id']],
      );
    }
  }

  Future<ScheduleItem> createWeeklySchedule({
    required String token,
    required ScheduleItem item,
  }) async {
    final list = await createWeeklyScheduleBatch(
      token: token,
      daysOfWeek: [item.dayOfWeek],
      timeHour: item.timeHour,
      timeMinute: item.timeMinute,
      title: item.title,
      description: item.description,
      exerciseIds: item.exerciseIds,
      restSecondsList: item.restSecondsList,
    );
    return list.first;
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
    final session = _requireSession(token);
    final uniqueDays = daysOfWeek.where((d) => d >= 1 && d <= 7).toSet().toList()..sort();
    if (uniqueDays.isEmpty) {
      throw ApiException('Select at least one day.', statusCode: 400);
    }

    final db = await _db;
    final createdIds = <int>[];
    final nowIso = DateTime.now().toUtc().toIso8601String();
    final cleanTitle = title.trim();
    final cleanDesc = _blankToNull(description);

    await db.transaction((txn) async {
      for (final day in uniqueDays) {
        final schedId = await txn.insert('weekly_schedule', {
          'user_id': session.isAdmin ? null : session.ownerId,
          'admin_id': session.isAdmin ? session.ownerId : null,
          'day_of_week': day,
          'time_hour': timeHour,
          'time_minute': timeMinute,
          'title': cleanTitle,
          'description': cleanDesc,
          'created_at': nowIso,
          'updated_at': nowIso,
        });
        await _attachOrderedExercises(txn, schedId, exerciseIds, restSecondsList);
        await _syncCurrentWeekGoal(
          txn,
          session,
          schedId,
          day,
          cleanTitle,
          cleanDesc,
          exerciseIds.length,
        );
        createdIds.add(schedId);
      }
    });

    final result = <ScheduleItem>[];
    for (final id in createdIds) {
      final rows = await db.query('weekly_schedule', where: 'id = ?', whereArgs: [id]);
      result.add(await _hydrateSchedule(db, rows.first));
    }
    return result;
  }

  Future<ScheduleItem> updateWeeklySchedule({
    required String token,
    required ScheduleItem item,
  }) async {
    final session = _requireSession(token);
    if (item.id == null) {
      throw ApiException('Schedule ID is required.', statusCode: 400);
    }
    final db = await _db;
    final existing = await db.query(
      'weekly_schedule',
      where: 'id = ? AND ${session.ownerColumn} = ?',
      whereArgs: [item.id, session.ownerId],
      limit: 1,
    );
    if (existing.isEmpty) {
      throw ApiException('Schedule not found.', statusCode: 404);
    }

    final cleanTitle = item.title.trim();
    final cleanDesc = _blankToNull(item.description);
    final nowIso = DateTime.now().toUtc().toIso8601String();

    await db.transaction((txn) async {
      await txn.update(
        'weekly_schedule',
        {
          'day_of_week': item.dayOfWeek,
          'time_hour': item.timeHour,
          'time_minute': item.timeMinute,
          'title': cleanTitle,
          'description': cleanDesc,
          'updated_at': nowIso,
        },
        where: 'id = ?',
        whereArgs: [item.id],
      );
      await txn.delete(
        'weekly_schedule_exercise',
        where: 'weekly_schedule_id = ?',
        whereArgs: [item.id],
      );
      await _attachOrderedExercises(
        txn,
        item.id!,
        item.exerciseIds,
        item.restSecondsList,
      );
      await _syncCurrentWeekGoal(
        txn,
        session,
        item.id!,
        item.dayOfWeek,
        cleanTitle,
        cleanDesc,
        item.exerciseIds.length,
      );
    });

    final rows = await db.query('weekly_schedule', where: 'id = ?', whereArgs: [item.id]);
    return _hydrateSchedule(db, rows.first);
  }

  Future<void> deleteWeeklySchedule({
    required String token,
    required int id,
  }) async {
    final session = _requireSession(token);
    final db = await _db;
    final mondayStr = _formatDate(_mondayOf(DateTime.now()));

    await db.transaction((txn) async {
      final rows = await txn.query(
        'weekly_schedule',
        where: 'id = ? AND ${session.ownerColumn} = ?',
        whereArgs: [id, session.ownerId],
        limit: 1,
      );
      if (rows.isEmpty) {
        throw ApiException('Schedule not found.', statusCode: 404);
      }

      final goals = await txn.query(
        'daily_goal_history',
        where: 'weekly_schedule_id = ? AND week_start_date = ?',
        whereArgs: [id, mondayStr],
      );
      for (final g in goals) {
        if ((g['status'] as String?)?.toUpperCase() == 'PLANNED') {
          await txn.delete('daily_goal_history', where: 'id = ?', whereArgs: [g['id']]);
        } else {
          await txn.update(
            'daily_goal_history',
            {'weekly_schedule_id': null},
            where: 'id = ?',
            whereArgs: [g['id']],
          );
        }
      }

      await txn.delete('weekly_schedule', where: 'id = ?', whereArgs: [id]);
    });
  }

  Future<void> completeWorkoutSessionProgress({
    required String token,
    required int scheduleId,
    required int completedExercises,
    required int totalExercises,
  }) async {
    final session = _requireSession(token);
    final db = await _db;

    await db.transaction((txn) async {
      final schedRows = await txn.query(
        'weekly_schedule',
        where: 'id = ? AND ${session.ownerColumn} = ?',
        whereArgs: [scheduleId, session.ownerId],
        limit: 1,
      );
      if (schedRows.isEmpty) return;

      final sched = schedRows.first;
      final exRows = await txn.query(
        'weekly_schedule_exercise',
        where: 'weekly_schedule_id = ?',
        whereArgs: [scheduleId],
      );

      final targetEx = totalExercises > 0
          ? totalExercises
          : (exRows.isNotEmpty ? exRows.length : 1);
      final doneEx = completedExercises.clamp(0, targetEx);
      final adherence = ((doneEx * 100.0) / targetEx).round();
      final status = doneEx >= targetEx
          ? 'COMPLETED'
          : (doneEx > 0 ? 'PARTIAL' : 'PLANNED');

      await _syncCurrentWeekGoal(
        txn,
        session,
        scheduleId,
        (sched['day_of_week'] as num).toInt(),
        sched['title'] as String,
        sched['description'] as String?,
        targetEx,
      );

      final mondayStr = _formatDate(_mondayOf(DateTime.now()));
      await txn.update(
        'daily_goal_history',
        {
          'target_exercises': targetEx,
          'completed_exercises': doneEx,
          'adherence_percent': adherence,
          'status': status,
          'updated_at': DateTime.now().toUtc().toIso8601String(),
        },
        where: 'weekly_schedule_id = ? AND week_start_date = ?',
        whereArgs: [scheduleId, mondayStr],
      );
    });
  }

  // ==================== DAILY GOAL HISTORY ====================
  DailyGoalEntry _goalFromRow(Map<String, Object?> row) {
    final ownerId = (row['user_id'] as num?)?.toInt() ??
        (row['admin_id'] as num?)?.toInt() ??
        0;
    return DailyGoalEntry(
      id: (row['id'] as num).toInt(),
      userId: ownerId,
      weekStartDate: row['week_start_date'] as String,
      dayOfWeek: (row['day_of_week'] as num).toInt(),
      goalDate: row['goal_date'] as String,
      goalTitle: row['goal_title'] as String,
      targetDurationMin: (row['target_duration_min'] as num).toInt(),
      targetExercises: (row['target_exercises'] as num).toInt(),
      completedExercises: (row['completed_exercises'] as num).toInt(),
      intensityLevel: row['intensity_level'] as String,
      status: row['status'] as String,
      adherencePercent: (row['adherence_percent'] as num).toInt(),
      notes: row['notes'] as String?,
    );
  }

  Future<List<WeekOverview>> fetchWeeksOverview(String token) async {
    final session = _requireSession(token);
    final db = await _db;
    final todayStr = _formatDate(DateTime.now());

    final rows = await db.query(
      'daily_goal_history',
      where: '${session.ownerColumn} = ? AND goal_date <= ?',
      whereArgs: [session.ownerId, todayStr],
      orderBy: 'week_start_date DESC, day_of_week ASC, id ASC',
    );

    final byWeek = <String, List<DailyGoalEntry>>{};
    for (final r in rows) {
      final entry = _goalFromRow(r);
      byWeek.putIfAbsent(entry.weekStartDate, () => []).add(entry);
    }

    return byWeek.entries.map((e) {
      final start = DateTime.tryParse(e.key) ?? DateTime.now();
      final endStr = _formatDate(start.add(const Duration(days: 6)));
      final items = e.value;
      final total = items.length;
      final completed = items.where((g) => g.status.toUpperCase() == 'COMPLETED').length;
      final partial = items.where((g) => g.status.toUpperCase() == 'PARTIAL').length;
      final missed = items.where((g) => g.status.toUpperCase() == 'MISSED').length;
      final planned = items.where((g) => g.status.toUpperCase() == 'PLANNED').length;
      final adherence = total == 0
          ? 0
          : (items.fold<int>(0, (s, g) => s + g.adherencePercent) / total).round();
      final high = items.where((g) => g.intensityLevel.toUpperCase() == 'HIGH').length;
      final med = items.where((g) => g.intensityLevel.toUpperCase() == 'MEDIUM').length;
      final low = items.where((g) => g.intensityLevel.toUpperCase() == 'LOW').length;
      final totalMin = items.fold<int>(0, (s, g) => s + g.targetDurationMin);

      return WeekOverview(
        weekStartDate: e.key,
        weekEndDate: endStr,
        totalSessions: total,
        completedSessions: completed,
        partialSessions: partial,
        missedSessions: missed,
        plannedSessions: planned,
        weeklyAdherencePercent: adherence,
        highIntensityCount: high,
        mediumIntensityCount: med,
        lowIntensityCount: low,
        totalDurationMin: totalMin,
      );
    }).toList();
  }

  Future<WeeklyGoalSummary> fetchWeeklyGoals({
    required String token,
    String? weekStart,
  }) async {
    final session = _requireSession(token);
    final db = await _db;
    final now = DateTime.now();
    final todayStr = _formatDate(now);
    final monday = (weekStart != null && weekStart.trim().isNotEmpty)
        ? _mondayOf(DateTime.tryParse(weekStart.trim()) ?? now)
        : _mondayOf(now);
    final weekStartStr = _formatDate(monday);

    final rows = await db.query(
      'daily_goal_history',
      where: '${session.ownerColumn} = ? AND week_start_date = ? AND goal_date <= ?',
      whereArgs: [session.ownerId, weekStartStr, todayStr],
      orderBy: 'day_of_week ASC, id ASC',
    );
    final goals = rows.map(_goalFromRow).toList();
    final total = goals.length;
    final completed = goals.where((g) => g.status.toUpperCase() == 'COMPLETED').length;
    final partial = goals.where((g) => g.status.toUpperCase() == 'PARTIAL').length;
    final missed = goals.where((g) => g.status.toUpperCase() == 'MISSED').length;
    final planned = goals.where((g) => g.status.toUpperCase() == 'PLANNED').length;
    final adherence = total == 0
        ? 0
        : (goals.fold<int>(0, (s, g) => s + g.adherencePercent) / total).round();

    return WeeklyGoalSummary(
      weekStartDate: weekStartStr,
      totalGoals: total,
      completedGoals: completed,
      partialGoals: partial,
      missedGoals: missed,
      plannedGoals: planned,
      weeklyAdherencePercent: adherence,
      goals: goals,
    );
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
    final session = _requireSession(token);
    final db = await _db;
    final monday = _mondayOf(DateTime.tryParse(weekStartDate) ?? DateTime.now());
    final weekStr = _formatDate(monday);
    final goalDateStr = _formatDate(monday.add(Duration(days: dayOfWeek - 1)));
    final adherence = targetExercises > 0
        ? ((completedExercises.clamp(0, targetExercises) * 100.0) / targetExercises).round()
        : 0;
    final nowIso = DateTime.now().toUtc().toIso8601String();

    final id = await db.insert('daily_goal_history', {
      'user_id': session.isAdmin ? null : session.ownerId,
      'admin_id': session.isAdmin ? session.ownerId : null,
      'weekly_schedule_id': null,
      'week_start_date': weekStr,
      'day_of_week': dayOfWeek,
      'goal_date': goalDateStr,
      'goal_title': goalTitle.trim(),
      'target_duration_min': targetDurationMin,
      'target_exercises': targetExercises,
      'completed_exercises': completedExercises,
      'intensity_level': intensityLevel.toUpperCase(),
      'status': status.toUpperCase(),
      'adherence_percent': adherence,
      'notes': _blankToNull(notes),
      'created_at': nowIso,
      'updated_at': nowIso,
    });
    final rows = await db.query('daily_goal_history', where: 'id = ?', whereArgs: [id]);
    return _goalFromRow(rows.first);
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
    final session = _requireSession(token);
    final db = await _db;
    final monday = _mondayOf(DateTime.tryParse(weekStartDate) ?? DateTime.now());
    final weekStr = _formatDate(monday);
    final goalDateStr = _formatDate(monday.add(Duration(days: dayOfWeek - 1)));
    final adherence = status.toUpperCase() == 'COMPLETED'
        ? 100
        : (targetExercises > 0
            ? ((completedExercises.clamp(0, targetExercises) * 100.0) / targetExercises).round()
            : 0);

    await db.update(
      'daily_goal_history',
      {
        'week_start_date': weekStr,
        'day_of_week': dayOfWeek,
        'goal_date': goalDateStr,
        'goal_title': goalTitle.trim(),
        'target_duration_min': targetDurationMin,
        'target_exercises': targetExercises,
        'completed_exercises': completedExercises,
        'intensity_level': intensityLevel.toUpperCase(),
        'status': status.toUpperCase(),
        'adherence_percent': adherence,
        'notes': _blankToNull(notes),
        'updated_at': DateTime.now().toUtc().toIso8601String(),
      },
      where: 'id = ? AND ${session.ownerColumn} = ?',
      whereArgs: [id, session.ownerId],
    );
    final rows = await db.query('daily_goal_history', where: 'id = ?', whereArgs: [id]);
    return _goalFromRow(rows.first);
  }

  Future<void> deleteDailyGoal({
    required String token,
    required int id,
  }) async {
    final session = _requireSession(token);
    final db = await _db;
    await db.delete(
      'daily_goal_history',
      where: 'id = ? AND ${session.ownerColumn} = ?',
      whereArgs: [id, session.ownerId],
    );
  }
}
