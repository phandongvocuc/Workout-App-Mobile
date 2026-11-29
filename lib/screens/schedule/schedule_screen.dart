import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/strings.dart';
import '../../core/workout_rest_calculator.dart';
import '../../data/models/daily_goal_history.dart';
import '../../data/models/exercise.dart';
import '../../data/models/schedule_item.dart';
import '../../providers/daily_goal_provider.dart';
import '../../providers/exercise_provider.dart';
import '../../providers/notification_settings_provider.dart';
import '../../providers/schedule_provider.dart';
import '../../widgets/empty_state_view.dart';
import '../training/workout_session_screen.dart';
import 'schedule_form_dialog.dart';

class ScheduleScreen extends StatefulWidget {
  const ScheduleScreen({super.key});

  @override
  State<ScheduleScreen> createState() => _ScheduleScreenState();
}

class _ScheduleScreenState extends State<ScheduleScreen> {
  int _selectedSegment = 0; // 0 = Weekly Schedule, 1 = Weekly Goals (PostgreSQL read/check-in)

  static const List<Map<String, dynamic>> _daysInfo = [
    {'day': 1, 'name': 'Monday', 'short': 'MON'},
    {'day': 2, 'name': 'Tuesday', 'short': 'TUE'},
    {'day': 3, 'name': 'Wednesday', 'short': 'WED'},
    {'day': 4, 'name': 'Thursday', 'short': 'THU'},
    {'day': 5, 'name': 'Friday', 'short': 'FRI'},
    {'day': 6, 'name': 'Saturday', 'short': 'SAT'},
    {'day': 7, 'name': 'Sunday', 'short': 'SUN'},
  ];

  bool get _isOnCurrentOrFutureWeek {
    final selected = context.read<DailyGoalProvider>().selectedWeekStart;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final currentMonday = today.subtract(Duration(days: today.weekday - 1));
    return !selected.isBefore(currentMonday);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final scheduleProvider = context.watch<ScheduleProvider>();
    final notifSettings = context.watch<NotificationSettingsProvider>();
    final goalProvider = context.watch<DailyGoalProvider>();
    final exerciseCatalog = context.watch<ExerciseProvider>().exercises;

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              _selectedSegment == 0 ? AppStrings.scheduleTitle : 'Weekly Progress',
            ),
            Text(
              _selectedSegment == 0
                  ? 'Your personal workouts, exercises & alarms'
                  : 'Review past & current week progress (daily_goal_history)',
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.normal),
            ),
          ],
        ),
        actions: [
          if (_selectedSegment == 0) ...[
            IconButton(
              onPressed: () => scheduleProvider.loadSchedule(
                leadMinutes: notifSettings.reminderLeadMinutes,
                notificationsEnabled: notifSettings.notificationsEnabled,
              ),
              icon: const Icon(Icons.refresh),
              tooltip: 'Refresh Schedule',
            ),
            IconButton(
              onPressed: () => ScheduleFormDialog.show(context),
              icon: const Icon(Icons.add_circle_outline, size: 28),
              tooltip: AppStrings.addSchedule,
            ),
          ] else
            IconButton(
              onPressed: () => goalProvider.loadWeeklyGoals(),
              icon: const Icon(Icons.refresh),
              tooltip: 'Refresh Progress',
            ),
          const SizedBox(width: 8),
        ],
      ),
      floatingActionButton: _selectedSegment == 0
          ? FloatingActionButton.extended(
              onPressed: () => ScheduleFormDialog.show(context),
              icon: const Icon(Icons.add),
              label: const Text('Add Workout'),
            )
          : null,
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 6),
            child: SizedBox(
              width: double.infinity,
              child: SegmentedButton<int>(
                segments: const [
                  ButtonSegment(
                    value: 0,
                    label: Text('Weekly Schedule'),
                    icon: Icon(Icons.alarm, size: 18),
                  ),
                  ButtonSegment(
                    value: 1,
                    label: Text('Weekly Goals'),
                    icon: Icon(Icons.track_changes, size: 18),
                  ),
                ],
                selected: {_selectedSegment},
                onSelectionChanged: (sel) {
                  setState(() => _selectedSegment = sel.first);
                  if (sel.first == 1) {
                    context.read<DailyGoalProvider>().loadWeeklyGoals();
                  }
                },
              ),
            ),
          ),
          Expanded(
            child: _selectedSegment == 0
                ? _buildAlarmsTab(
                    context,
                    scheduleProvider,
                    notifSettings,
                    exerciseCatalog,
                    theme,
                    colorScheme,
                  )
                : _buildWeeklyGoalsTab(context, goalProvider, theme, colorScheme),
          ),
        ],
      ),
    );
  }

  Widget _buildAlarmsTab(
    BuildContext context,
    ScheduleProvider scheduleProvider,
    NotificationSettingsProvider notifSettings,
    List<Exercise> exerciseCatalog,
    ThemeData theme,
    ColorScheme colorScheme,
  ) {
    if (scheduleProvider.isLoading) {
      return const Center(child: CircularProgressIndicator());
    }
    return Column(
      children: [
        if (!notifSettings.isPermissionGranted || !notifSettings.notificationsEnabled)
          Container(
            margin: const EdgeInsets.fromLTRB(16, 8, 16, 4),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: Colors.amber.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.amber.withValues(alpha: 0.3)),
            ),
            child: Row(
              children: [
                const Icon(Icons.notifications_off_outlined, color: Colors.amber, size: 22),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    !notifSettings.isPermissionGranted
                        ? 'Notification permission disabled. Reminders won\'t ring.'
                        : 'Reminders are toggled OFF in HydroFit settings.',
                    style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500),
                  ),
                ),
                if (!notifSettings.isPermissionGranted)
                  TextButton(
                    onPressed: notifSettings.openSystemSettings,
                    style: TextButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    child: const Text('Enable', style: TextStyle(fontWeight: FontWeight.bold)),
                  ),
              ],
            ),
          ),
        Expanded(
          child: scheduleProvider.isEmpty
              ? EmptyStateView(
                  icon: Icons.calendar_today_outlined,
                  title: AppStrings.noScheduleTitle,
                  subtitle: AppStrings.noScheduleSubtitle,
                  actionLabel: AppStrings.addSchedule,
                  onAction: () => ScheduleFormDialog.show(context),
                )
              : RefreshIndicator(
                  onRefresh: () => scheduleProvider.loadSchedule(
                    leadMinutes: notifSettings.reminderLeadMinutes,
                    notificationsEnabled: notifSettings.notificationsEnabled,
                  ),
                  child: _buildGroupedScheduleList(
                    context,
                    scheduleProvider.groupedByDay,
                    exerciseCatalog,
                    theme,
                    colorScheme,
                  ),
                ),
        ),
      ],
    );
  }

  Widget _buildWeeklyGoalsTab(
    BuildContext context,
    DailyGoalProvider goalProvider,
    ThemeData theme,
    ColorScheme colorScheme,
  ) {
    final summary = goalProvider.summary;
    final weekStart = goalProvider.selectedWeekStart;
    final weekEnd = weekStart.add(const Duration(days: 6));
    final weekLabel =
        '${weekStart.month}/${weekStart.day} – ${weekEnd.month}/${weekEnd.day}/${weekEnd.year}';
    final disableNext = _isOnCurrentOrFutureWeek;

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
          child: Card(
            margin: EdgeInsets.zero,
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      IconButton(
                        onPressed: goalProvider.isLoading ? null : goalProvider.previousWeek,
                        icon: const Icon(Icons.chevron_left),
                        tooltip: 'Previous Week',
                      ),
                      Column(
                        children: [
                          Text(
                            'Week of $weekLabel',
                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                          ),
                          if (summary != null)
                            Text(
                              '${summary.completedGoals}/${summary.totalGoals} completed • ${summary.weeklyAdherencePercent}% adherence',
                              style: TextStyle(
                                fontSize: 12,
                                color: colorScheme.primary,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                        ],
                      ),
                      IconButton(
                        onPressed: (goalProvider.isLoading || disableNext)
                            ? null
                            : goalProvider.nextWeek,
                        icon: const Icon(Icons.chevron_right),
                        tooltip: disableNext ? 'Current week reached' : 'Next Week',
                      ),
                    ],
                  ),
                  if (summary != null) ...[
                    const SizedBox(height: 8),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(6),
                      child: LinearProgressIndicator(
                        value: (summary.weeklyAdherencePercent / 100.0).clamp(0.0, 1.0),
                        minHeight: 7,
                        backgroundColor: colorScheme.surfaceContainerHighest,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                      children: [
                        _MiniGoalStat('Done', '${summary.completedGoals}', Colors.green),
                        _MiniGoalStat('Partial', '${summary.partialGoals}', Colors.orange),
                        _MiniGoalStat('Planned', '${summary.plannedGoals}', colorScheme.primary),
                        _MiniGoalStat('Missed', '${summary.missedGoals}', colorScheme.error),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
        Expanded(
          child: goalProvider.isLoading && goalProvider.goals.isEmpty
              ? const Center(child: CircularProgressIndicator())
              : goalProvider.goals.isEmpty
                  ? const EmptyStateView(
                      icon: Icons.track_changes_outlined,
                      title: 'No workout progress recorded this week',
                      subtitle:
                          'Set up workouts in Weekly Schedule and complete sessions to see your progress up to today.',
                    )
                  : RefreshIndicator(
                      onRefresh: () => goalProvider.loadWeeklyGoals(),
                      child: ListView.builder(
                        padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
                        itemCount: goalProvider.goals.length,
                        itemBuilder: (context, index) {
                          final goal = goalProvider.goals[index];
                          return _DailyGoalCard(
                            goal: goal,
                            onMarkCompleted: () async {
                              await goalProvider.updateGoal(
                                id: goal.id,
                                weekStartDate: goal.weekStartDate,
                                dayOfWeek: goal.dayOfWeek,
                                goalTitle: goal.goalTitle,
                                targetDurationMin: goal.targetDurationMin,
                                targetExercises: goal.targetExercises,
                                completedExercises: goal.targetExercises,
                                intensityLevel: goal.intensityLevel,
                                status: 'COMPLETED',
                                notes: goal.notes,
                              );
                            },
                          );
                        },
                      ),
                    ),
        ),
      ],
    );
  }

  Widget _buildGroupedScheduleList(
    BuildContext context,
    Map<int, List<ScheduleItem>> grouped,
    List<Exercise> exerciseCatalog,
    ThemeData theme,
    ColorScheme colorScheme,
  ) {
    final currentDay = DateTime.now().weekday;

    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 88),
      itemCount: _daysInfo.length,
      itemBuilder: (context, index) {
        final dayData = _daysInfo[index];
        final dayNumber = dayData['day'] as int;
        final dayName = dayData['name'] as String;
        final dayShort = dayData['short'] as String;
        final items = grouped[dayNumber] ?? [];
        final isToday = dayNumber == currentDay;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: isToday
                          ? colorScheme.primary
                          : colorScheme.surfaceContainerHighest,
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      dayShort,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        color: isToday ? Colors.white : colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    dayName,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: isToday ? colorScheme.primary : null,
                    ),
                  ),
                  if (isToday) ...[
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: colorScheme.primary.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text(
                        'TODAY',
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                          color: colorScheme.primary,
                        ),
                      ),
                    ),
                  ],
                  const Spacer(),
                  Text(
                    '${items.length} ${items.length == 1 ? "workout" : "workouts"}',
                    style: TextStyle(
                      fontSize: 12,
                      color: colorScheme.onSurfaceVariant.withValues(alpha: 0.7),
                    ),
                  ),
                ],
              ),
            ),
            if (items.isEmpty)
              Padding(
                padding: const EdgeInsets.only(left: 8, bottom: 12, top: 2),
                child: Text(
                  'Rest day — no workouts scheduled',
                  style: TextStyle(
                    fontSize: 13,
                    fontStyle: FontStyle.italic,
                    color: colorScheme.onSurfaceVariant.withValues(alpha: 0.5),
                  ),
                ),
              )
            else
              ...items.map(
                (item) => _ScheduleItemCard(
                  item: item,
                  exerciseCatalog: exerciseCatalog,
                ),
              ),
            const SizedBox(height: 8),
          ],
        );
      },
    );
  }
}

class _MiniGoalStat extends StatelessWidget {
  final String label;
  final String count;
  final Color color;

  const _MiniGoalStat(this.label, this.count, this.color);

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          count,
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: color),
        ),
        Text(
          label,
          style: TextStyle(
            fontSize: 11,
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}

class _DailyGoalCard extends StatelessWidget {
  final DailyGoalEntry goal;
  final VoidCallback onMarkCompleted;

  const _DailyGoalCard({
    required this.goal,
    required this.onMarkCompleted,
  });

  Color _statusColor(ColorScheme colorScheme) {
    switch (goal.status.toUpperCase()) {
      case 'COMPLETED':
        return Colors.green.shade700;
      case 'PARTIAL':
        return Colors.orange.shade700;
      case 'MISSED':
        return colorScheme.error;
      default:
        return colorScheme.primary;
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final statusColor = _statusColor(colorScheme);

    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: colorScheme.primaryContainer,
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    goal.dayShortName,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      color: colorScheme.onPrimaryContainer,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    goal.goalTitle,
                    style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: statusColor.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    '${goal.status} (${goal.adherencePercent}%)',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      color: statusColor,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              '${goal.goalDate} • ${goal.targetDurationMin} min • ${goal.completedExercises}/${goal.targetExercises} exercises • Intensity: ${goal.intensityLevel}',
              style: TextStyle(
                fontSize: 12,
                color: colorScheme.onSurfaceVariant,
              ),
            ),
            if (goal.notes != null && goal.notes!.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(
                goal.notes!,
                style: TextStyle(
                  fontSize: 12,
                  fontStyle: FontStyle.italic,
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
            ],
            if (goal.status.toUpperCase() != 'COMPLETED') ...[
              const SizedBox(height: 8),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton.icon(
                  onPressed: onMarkCompleted,
                  icon: const Icon(Icons.check_circle_outline, size: 17),
                  label: const Text('Mark Completed'),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _ScheduleItemCard extends StatelessWidget {
  final ScheduleItem item;
  final List<Exercise> exerciseCatalog;

  const _ScheduleItemCard({
    required this.item,
    required this.exerciseCatalog,
  });

  List<Exercise> _resolveOrdered() {
    final map = {for (final e in exerciseCatalog) e.id: e};
    return item.exerciseIds.map((id) => map[id]).whereType<Exercise>().toList();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final ordered = _resolveOrdered();
    final rests = item.restSecondsList.length == (ordered.length - 1)
        ? item.restSecondsList
        : WorkoutRestCalculator.calculateRestBetweenExercises(ordered);
    final totalSec = WorkoutRestCalculator.totalSeconds(ordered, rests);

    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      elevation: 1,
      child: InkWell(
        onTap: ordered.isNotEmpty
            ? () => WorkoutSessionScreen.open(
                  context,
                  scheduleId: item.id,
                  workoutTitle: item.title,
                  orderedExercises: ordered,
                  restSecondsList: rests,
                )
            : () => ScheduleFormDialog.show(context, existingItem: item),
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(
                      color: colorScheme.primary.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.alarm, size: 16, color: colorScheme.primary),
                        const SizedBox(width: 6),
                        Text(
                          item.formattedTime,
                          style: TextStyle(
                            fontFamily: 'monospace',
                            fontSize: 15,
                            fontWeight: FontWeight.bold,
                            color: colorScheme.primary,
                            letterSpacing: 0.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          item.title,
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        if (item.description != null && item.description!.isNotEmpty) ...[
                          const SizedBox(height: 2),
                          Text(
                            item.description!,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 12.5,
                              color: colorScheme.onSurfaceVariant.withValues(alpha: 0.75),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'Edit or Delete Workout',
                    icon: Icon(
                      Icons.edit_outlined,
                      size: 20,
                      color: colorScheme.onSurfaceVariant,
                    ),
                    onPressed: () =>
                        ScheduleFormDialog.show(context, existingItem: item),
                  ),
                ],
              ),
              if (ordered.isNotEmpty) ...[
                const SizedBox(height: 10),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (var i = 0; i < ordered.length; i++)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: colorScheme.surfaceContainerHighest.withValues(alpha: 0.6),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          '${i + 1}. ${ordered[i].name}',
                          style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w500),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      '${ordered.length} exercises • Est. ${WorkoutRestCalculator.formatDuration(totalSec)}',
                      style: TextStyle(
                        fontSize: 12,
                        color: colorScheme.primary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    FilledButton.icon(
                      onPressed: () => WorkoutSessionScreen.open(
                        context,
                        scheduleId: item.id,
                        workoutTitle: item.title,
                        orderedExercises: ordered,
                        restSecondsList: rests,
                      ),
                      icon: const Icon(Icons.play_arrow, size: 18),
                      label: const Text('Start Session'),
                      style: FilledButton.styleFrom(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                        minimumSize: Size.zero,
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                    ),
                  ],
                ),
              ] else ...[
                const SizedBox(height: 6),
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton.icon(
                    onPressed: () =>
                        ScheduleFormDialog.show(context, existingItem: item),
                    icon: const Icon(Icons.playlist_add, size: 16),
                    label: const Text('Add Exercises', style: TextStyle(fontSize: 12)),
                    style: TextButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
