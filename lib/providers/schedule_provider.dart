import 'package:flutter/foundation.dart';
import '../data/models/schedule_item.dart';
import '../providers/auth_provider.dart';
import '../services/notification_service.dart';

class ScheduleProvider extends ChangeNotifier {
  final AuthProvider _authProvider;
  final NotificationService _notificationService = NotificationService();

  List<ScheduleItem> _items = [];
  bool _isLoading = false;
  String? _errorMessage;

  ScheduleProvider(this._authProvider);

  List<ScheduleItem> get items => _items;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  bool get isEmpty => _items.isEmpty;

  Map<int, List<ScheduleItem>> get groupedByDay {
    final Map<int, List<ScheduleItem>> map = {
      1: [],
      2: [],
      3: [],
      4: [],
      5: [],
      6: [],
      7: [],
    };

    for (final item in _items) {
      map.putIfAbsent(item.dayOfWeek, () => []).add(item);
    }

    for (final list in map.values) {
      list.sort((a, b) {
        final timeA = a.timeHour * 60 + a.timeMinute;
        final timeB = b.timeHour * 60 + b.timeMinute;
        return timeA.compareTo(timeB);
      });
    }

    return map;
  }

  void clear() {
    _items = [];
    _errorMessage = null;
    notifyListeners();
  }

  Future<void> loadSchedule({
    int leadMinutes = 60,
    bool notificationsEnabled = true,
  }) async {
    final token = _authProvider.token;
    if (token == null) {
      clear();
      return;
    }

    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _items = await _authProvider.apiService.fetchWeeklySchedules(token);
      _isLoading = false;
      notifyListeners();

      await _notificationService.resyncAllReminders(
        items: _items,
        leadMinutes: leadMinutes,
        notificationsEnabled: notificationsEnabled,
      );
    } catch (e) {
      _isLoading = false;
      _errorMessage = 'Failed to load schedule: $e';
      notifyListeners();
    }
  }

  Future<void> addItem({
    required ScheduleItem item,
    required int leadMinutes,
    required bool notificationsEnabled,
  }) async {
    final token = _authProvider.token;
    if (token == null) throw Exception('Authentication required.');

    final created = await _authProvider.apiService.createWeeklySchedule(
      token: token,
      item: item,
    );
    _items.add(created);
    notifyListeners();

    await _notificationService.scheduleWorkoutReminder(
      item: created,
      leadMinutes: leadMinutes,
      notificationsEnabled: notificationsEnabled,
    );
  }

  Future<void> addItemsForDays({
    required List<int> daysOfWeek,
    required int timeHour,
    required int timeMinute,
    required String title,
    String? description,
    required List<String> exerciseIds,
    required List<int> restSecondsList,
    required int leadMinutes,
    required bool notificationsEnabled,
  }) async {
    final token = _authProvider.token;
    if (token == null) throw Exception('Authentication required.');

    final createdList = await _authProvider.apiService.createWeeklyScheduleBatch(
      token: token,
      daysOfWeek: daysOfWeek,
      timeHour: timeHour,
      timeMinute: timeMinute,
      title: title,
      description: description,
      exerciseIds: exerciseIds,
      restSecondsList: restSecondsList,
    );

    _items.addAll(createdList);
    notifyListeners();

    for (final created in createdList) {
      await _notificationService.scheduleWorkoutReminder(
        item: created,
        leadMinutes: leadMinutes,
        notificationsEnabled: notificationsEnabled,
      );
    }
  }

  Future<void> updateItem({
    required ScheduleItem item,
    required int leadMinutes,
    required bool notificationsEnabled,
  }) async {
    if (item.id == null) return;
    final token = _authProvider.token;
    if (token == null) throw Exception('Authentication required.');

    final updated = await _authProvider.apiService.updateWeeklySchedule(
      token: token,
      item: item,
    );
    final index = _items.indexWhere((e) => e.id == updated.id);
    if (index != -1) {
      _items[index] = updated;
    }
    notifyListeners();

    await _notificationService.cancelWorkoutReminder(updated.id!);
    await _notificationService.scheduleWorkoutReminder(
      item: updated,
      leadMinutes: leadMinutes,
      notificationsEnabled: notificationsEnabled,
    );
  }

  Future<void> deleteItem(int id) async {
    final token = _authProvider.token;
    if (token == null) throw Exception('Authentication required.');

    await _authProvider.apiService.deleteWeeklySchedule(token: token, id: id);
    _items.removeWhere((e) => e.id == id);
    notifyListeners();

    await _notificationService.cancelWorkoutReminder(id);
  }

  Future<void> recordSessionProgress({
    required int scheduleId,
    required int completedExercises,
    required int totalExercises,
  }) async {
    final token = _authProvider.token;
    if (token == null) return;
    await _authProvider.apiService.completeWorkoutSessionProgress(
      token: token,
      scheduleId: scheduleId,
      completedExercises: completedExercises,
      totalExercises: totalExercises,
    );
  }

  Future<void> resyncNotifications({
    required int leadMinutes,
    required bool notificationsEnabled,
  }) async {
    await _notificationService.resyncAllReminders(
      items: _items,
      leadMinutes: leadMinutes,
      notificationsEnabled: notificationsEnabled,
    );
  }
}
