import '../db/database_helper.dart';
import '../models/schedule_item.dart';

/// Direct SQLite repository for `weekly_schedule` & `weekly_schedule_exercise`.
class ScheduleRepository {
  Future<int> insert(ScheduleItem item, {int userId = 1}) async {
    final db = await DatabaseHelper.instance.database;
    final nowIso = DateTime.now().toUtc().toIso8601String();
    return db.transaction((txn) async {
      final schedId = await txn.insert('weekly_schedule', {
        'user_id': userId,
        'admin_id': null,
        'day_of_week': item.dayOfWeek,
        'time_hour': item.timeHour,
        'time_minute': item.timeMinute,
        'title': item.title,
        'description': item.description,
        'created_at': nowIso,
        'updated_at': nowIso,
      });

      for (var i = 0; i < item.exerciseIds.length; i++) {
        final code = item.exerciseIds[i];
        final exRows = await txn.query(
          'exercise',
          columns: ['id', 'code'],
          where: 'LOWER(code) = ?',
          whereArgs: [code.toLowerCase()],
          limit: 1,
        );
        if (exRows.isEmpty) continue;
        final rest = i < item.restSecondsList.length
            ? item.restSecondsList[i]
            : (i < item.exerciseIds.length - 1 ? 60 : 0);
        await txn.insert('weekly_schedule_exercise', {
          'weekly_schedule_id': schedId,
          'exercise_id': (exRows.first['id'] as num).toInt(),
          'exercise_code': exRows.first['code'] as String,
          'sort_order': i + 1,
          'rest_seconds_after': rest,
        });
      }
      return schedId;
    });
  }

  Future<int> update(ScheduleItem item) async {
    if (item.id == null) {
      throw ArgumentError('ScheduleItem must have an id to be updated.');
    }
    final db = await DatabaseHelper.instance.database;
    final nowIso = DateTime.now().toUtc().toIso8601String();
    return db.transaction((txn) async {
      final count = await txn.update(
        'weekly_schedule',
        {
          'day_of_week': item.dayOfWeek,
          'time_hour': item.timeHour,
          'time_minute': item.timeMinute,
          'title': item.title,
          'description': item.description,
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
      for (var i = 0; i < item.exerciseIds.length; i++) {
        final code = item.exerciseIds[i];
        final exRows = await txn.query(
          'exercise',
          columns: ['id', 'code'],
          where: 'LOWER(code) = ?',
          whereArgs: [code.toLowerCase()],
          limit: 1,
        );
        if (exRows.isEmpty) continue;
        final rest = i < item.restSecondsList.length
            ? item.restSecondsList[i]
            : (i < item.exerciseIds.length - 1 ? 60 : 0);
        await txn.insert('weekly_schedule_exercise', {
          'weekly_schedule_id': item.id,
          'exercise_id': (exRows.first['id'] as num).toInt(),
          'exercise_code': exRows.first['code'] as String,
          'sort_order': i + 1,
          'rest_seconds_after': rest,
        });
      }
      return count;
    });
  }

  Future<int> delete(int id) async {
    final db = await DatabaseHelper.instance.database;
    return db.delete('weekly_schedule', where: 'id = ?', whereArgs: [id]);
  }

  Future<List<ScheduleItem>> getAll({int? userId}) async {
    final db = await DatabaseHelper.instance.database;
    final rows = await db.query(
      'weekly_schedule',
      where: userId != null ? 'user_id = ?' : null,
      whereArgs: userId != null ? [userId] : null,
      orderBy: 'day_of_week ASC, time_hour ASC, time_minute ASC, id ASC',
    );
    final items = <ScheduleItem>[];
    for (final row in rows) {
      final schedId = (row['id'] as num).toInt();
      final links = await db.query(
        'weekly_schedule_exercise',
        where: 'weekly_schedule_id = ?',
        whereArgs: [schedId],
        orderBy: 'sort_order ASC, id ASC',
      );
      final createdIso = row['created_at'] as String?;
      final createdMs = createdIso != null
          ? (DateTime.tryParse(createdIso)?.millisecondsSinceEpoch ??
              DateTime.now().millisecondsSinceEpoch)
          : DateTime.now().millisecondsSinceEpoch;
      items.add(ScheduleItem(
        id: schedId,
        dayOfWeek: (row['day_of_week'] as num).toInt(),
        timeHour: (row['time_hour'] as num).toInt(),
        timeMinute: (row['time_minute'] as num).toInt(),
        title: row['title'] as String,
        description: row['description'] as String?,
        createdAt: createdMs,
        exerciseIds: links.map((l) => l['exercise_code'] as String).toList(),
        restSecondsList:
            links.map((l) => (l['rest_seconds_after'] as num).toInt()).toList(),
      ));
    }
    return items;
  }

  Future<List<ScheduleItem>> getByDay(int dayOfWeek, {int? userId}) async {
    final items = await getAll(userId: userId);
    return items.where((item) => item.dayOfWeek == dayOfWeek).toList();
  }
}
