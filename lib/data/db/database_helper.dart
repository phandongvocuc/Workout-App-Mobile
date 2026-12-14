import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';
import '../seed/exercises.dart';

/// Singleton SQLite helper managing the 7-table HydroFit local database
/// (`hydrofit_local.db`) directly on the Android device.
class DatabaseHelper {
  DatabaseHelper._internal();
  static final DatabaseHelper instance = DatabaseHelper._internal();

  static const String dbName = 'hydrofit_local.db';
  static const int _dbVersion = 1;

  Database? _db;

  Future<Database> get database async {
    if (_db != null && _db!.isOpen) return _db!;
    _db = await _initDatabase();
    return _db!;
  }

  Future<Database> _initDatabase() async {
    final dbDir = await getDatabasesPath();
    final dbPath = p.join(dbDir, dbName);
    return openDatabase(
      dbPath,
      version: _dbVersion,
      onConfigure: (db) async {
        await db.execute('PRAGMA foreign_keys = ON');
      },
      onCreate: _onCreate,
    );
  }

  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE user (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        email TEXT NOT NULL UNIQUE COLLATE NOCASE,
        password TEXT NOT NULL,
        full_name TEXT NOT NULL,
        phone TEXT,
        fitness_goal TEXT DEFAULT 'General Fitness',
        membership_tier TEXT DEFAULT 'Standard',
        height_cm REAL,
        weight_kg REAL,
        age INTEGER,
        gender TEXT,
        daily_water_target_ml INTEGER NOT NULL DEFAULT 2000,
        role TEXT NOT NULL DEFAULT 'USER',
        active INTEGER NOT NULL DEFAULT 1,
        created_at TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE admin (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        user_id INTEGER UNIQUE REFERENCES user(id) ON DELETE SET NULL,
        email TEXT NOT NULL UNIQUE COLLATE NOCASE,
        password TEXT NOT NULL,
        full_name TEXT NOT NULL,
        phone TEXT,
        height_cm REAL,
        weight_kg REAL,
        age INTEGER,
        gender TEXT,
        daily_water_target_ml INTEGER NOT NULL DEFAULT 2000,
        role TEXT NOT NULL DEFAULT 'ADMIN',
        department TEXT DEFAULT 'System & Exercise Curation',
        can_manage_exercises INTEGER NOT NULL DEFAULT 1,
        can_manage_users INTEGER NOT NULL DEFAULT 1,
        active INTEGER NOT NULL DEFAULT 1,
        created_at TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE exercise (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        code TEXT NOT NULL UNIQUE COLLATE NOCASE,
        name TEXT NOT NULL,
        muscle_group TEXT NOT NULL,
        exercise_type TEXT NOT NULL,
        equipment TEXT NOT NULL,
        image_url TEXT NOT NULL,
        youtube_url TEXT,
        instructions TEXT NOT NULL,
        default_duration_sec INTEGER NOT NULL DEFAULT 30,
        calories_per_min REAL DEFAULT 6.5,
        created_by_admin_id INTEGER REFERENCES admin(id) ON DELETE SET NULL,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE weekly_schedule (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        user_id INTEGER REFERENCES user(id) ON DELETE CASCADE,
        admin_id INTEGER REFERENCES admin(id) ON DELETE CASCADE,
        day_of_week INTEGER NOT NULL,
        time_hour INTEGER NOT NULL,
        time_minute INTEGER NOT NULL,
        title TEXT NOT NULL,
        description TEXT,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE weekly_schedule_exercise (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        weekly_schedule_id INTEGER NOT NULL REFERENCES weekly_schedule(id) ON DELETE CASCADE,
        exercise_id INTEGER NOT NULL REFERENCES exercise(id) ON DELETE CASCADE,
        exercise_code TEXT NOT NULL,
        sort_order INTEGER NOT NULL,
        rest_seconds_after INTEGER NOT NULL DEFAULT 0
      )
    ''');

    await db.execute('''
      CREATE TABLE water_history (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        user_id INTEGER REFERENCES user(id) ON DELETE CASCADE,
        admin_id INTEGER REFERENCES admin(id) ON DELETE CASCADE,
        amount_ml INTEGER NOT NULL,
        drink_context TEXT NOT NULL DEFAULT 'NORMAL',
        daily_target_ml INTEGER NOT NULL DEFAULT 2000,
        exercise_name TEXT,
        note TEXT,
        recorded_at TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE daily_goal_history (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        user_id INTEGER REFERENCES user(id) ON DELETE CASCADE,
        admin_id INTEGER REFERENCES admin(id) ON DELETE CASCADE,
        weekly_schedule_id INTEGER REFERENCES weekly_schedule(id) ON DELETE SET NULL,
        week_start_date TEXT NOT NULL,
        day_of_week INTEGER NOT NULL,
        goal_date TEXT NOT NULL,
        goal_title TEXT NOT NULL,
        target_duration_min INTEGER NOT NULL DEFAULT 45,
        target_exercises INTEGER NOT NULL DEFAULT 5,
        completed_exercises INTEGER NOT NULL DEFAULT 0,
        intensity_level TEXT NOT NULL DEFAULT 'MEDIUM',
        status TEXT NOT NULL DEFAULT 'PLANNED',
        adherence_percent INTEGER NOT NULL DEFAULT 0,
        notes TEXT,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL
      )
    ''');

    await _seedInitialData(db);
  }

  static int computeWaterTarget(double? weightKg) {
    if (weightKg != null && weightKg > 0) {
      return (weightKg * 35).round();
    }
    return 2000;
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

  Future<void> _seedInitialData(Database db) async {
    final nowIso = DateTime.now().toUtc().toIso8601String();

    // 1. Seed Users
    final memberUsers = <Map<String, Object?>>[
      {
        'email': 'member@hydrofit.com',
        'password': '123456',
        'full_name': 'Alex Rivera',
        'phone': '+84 901-110-001',
        'fitness_goal': 'Muscle Gain',
        'membership_tier': 'HydroFit Pro',
        'height_cm': 178.0,
        'weight_kg': 75.5,
        'age': 25,
        'gender': 'Male',
        'daily_water_target_ml': computeWaterTarget(75.5),
        'role': 'USER',
        'active': 1,
        'created_at': nowIso,
      },
      {
        'email': 'linh.nguyen@hydrofit.com',
        'password': '123456',
        'full_name': 'Nguyen Thuy Linh',
        'phone': '+84 901-110-002',
        'fitness_goal': 'Fat Loss',
        'membership_tier': 'VIP',
        'height_cm': 162.0,
        'weight_kg': 54.0,
        'age': 23,
        'gender': 'Female',
        'daily_water_target_ml': computeWaterTarget(54.0),
        'role': 'USER',
        'active': 1,
        'created_at': nowIso,
      },
      {
        'email': 'vinhquang@g.com',
        'password': '123456',
        'full_name': 'quang',
        'phone': '6026838611',
        'fitness_goal': 'Endurance',
        'membership_tier': 'Standard',
        'height_cm': 170.0,
        'weight_kg': 65.0,
        'age': 26,
        'gender': 'Male',
        'daily_water_target_ml': computeWaterTarget(65.0),
        'role': 'USER',
        'active': 1,
        'created_at': nowIso,
      },
    ];

    final userIds = <int>[];
    for (final u in memberUsers) {
      userIds.add(await db.insert('user', u));
    }

    // 2. Seed Admins
    final adminUsers = <Map<String, Object?>>[
      {
        'email': 'admin@hydrofit.com',
        'password': 'admin123',
        'full_name': 'HydroFit Super Admin',
        'phone': '+84 909-000-001',
        'height_cm': 176.0,
        'weight_kg': 74.0,
        'age': 29,
        'gender': 'Male',
        'daily_water_target_ml': computeWaterTarget(74.0),
        'role': 'ADMIN',
        'department': 'System & Exercise Curation',
        'can_manage_exercises': 1,
        'can_manage_users': 1,
        'active': 1,
        'created_at': nowIso,
      },
      {
        'email': 'admin.quang@hydrofit.com',
        'password': 'admin123',
        'full_name': 'Nguyen Vinh Quang',
        'phone': '+84 909-000-002',
        'height_cm': 174.0,
        'weight_kg': 70.0,
        'age': 26,
        'gender': 'Male',
        'daily_water_target_ml': computeWaterTarget(70.0),
        'role': 'ADMIN',
        'department': 'Exercise Curation',
        'can_manage_exercises': 1,
        'can_manage_users': 1,
        'active': 1,
        'created_at': nowIso,
      },
    ];

    final adminIds = <int>[];
    for (final a in adminUsers) {
      adminIds.add(await db.insert('admin', a));
    }

    // 3. Seed Exercises from seedExercises
    final codeToExerciseId = <String, int>{};
    final defaultAdminId = adminIds.first;
    for (final ex in seedExercises) {
      final exId = await db.insert('exercise', {
        'code': ex.id,
        'name': ex.name,
        'muscle_group': ex.muscleGroup,
        'exercise_type': ex.exerciseType,
        'equipment': ex.equipment,
        'image_url': ex.gifAssetPath,
        'youtube_url': ex.youtubeUrl,
        'instructions': ex.instructions,
        'default_duration_sec': ex.defaultDurationSec,
        'calories_per_min': ex.caloriesPerMin ?? 6.5,
        'created_by_admin_id': defaultAdminId,
        'created_at': nowIso,
        'updated_at': nowIso,
      });
      codeToExerciseId[ex.id] = exId;
    }

    // 4. Seed sample schedules & daily goal history for the first demo member
    final demoUserId = userIds.first;
    final legCodes = ['legs_squat', 'legs_lunges', 'legs_leg_press']
        .where((c) => codeToExerciseId.containsKey(c))
        .toList();

    if (legCodes.isNotEmpty) {
      final monday = _mondayOf(DateTime.now());
      for (final day in [3, 4]) {
        final schedId = await db.insert('weekly_schedule', {
          'user_id': demoUserId,
          'admin_id': null,
          'day_of_week': day,
          'time_hour': 8,
          'time_minute': 30,
          'title': 'Leg Day',
          'description': 'Strength & lower body conditioning',
          'created_at': nowIso,
          'updated_at': nowIso,
        });

        for (var i = 0; i < legCodes.length; i++) {
          final code = legCodes[i];
          await db.insert('weekly_schedule_exercise', {
            'weekly_schedule_id': schedId,
            'exercise_id': codeToExerciseId[code]!,
            'exercise_code': code,
            'sort_order': i + 1,
            'rest_seconds_after': i < legCodes.length - 1 ? 60 : 0,
          });
        }

        final goalDate = monday.add(Duration(days: day - 1));
        final isCompleted = day == 3;
        await db.insert('daily_goal_history', {
          'user_id': demoUserId,
          'admin_id': null,
          'weekly_schedule_id': schedId,
          'week_start_date': _formatDate(monday),
          'day_of_week': day,
          'goal_date': _formatDate(goalDate),
          'goal_title': 'Leg Day',
          'target_duration_min': legCodes.length * 8,
          'target_exercises': legCodes.length,
          'completed_exercises': isCompleted ? legCodes.length : 0,
          'intensity_level': 'MEDIUM',
          'status': isCompleted ? 'COMPLETED' : 'PLANNED',
          'adherence_percent': isCompleted ? 100 : 0,
          'notes': 'Strength & lower body conditioning',
          'created_at': nowIso,
          'updated_at': nowIso,
        });
      }
    }
  }
}
