import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../core/strings.dart';
import '../../core/workout_rest_calculator.dart';
import '../../data/models/exercise.dart';
import '../../providers/daily_goal_provider.dart';
import '../../providers/schedule_provider.dart';
import '../../providers/water_provider.dart';
import '../../services/timer_service.dart';
import '../../widgets/exercise_image_view.dart';

class WorkoutSessionScreen extends StatefulWidget {
  final int? scheduleId;
  final String workoutTitle;
  final List<Exercise> orderedExercises;
  final List<int> restSecondsList;

  const WorkoutSessionScreen({
    super.key,
    this.scheduleId,
    required this.workoutTitle,
    required this.orderedExercises,
    required this.restSecondsList,
  });

  static Future<void> open(
    BuildContext context, {
    int? scheduleId,
    required String workoutTitle,
    required List<Exercise> orderedExercises,
    required List<int> restSecondsList,
  }) {
    return Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => WorkoutSessionScreen(
          scheduleId: scheduleId,
          workoutTitle: workoutTitle,
          orderedExercises: orderedExercises,
          restSecondsList: restSecondsList,
        ),
      ),
    );
  }

  @override
  State<WorkoutSessionScreen> createState() => _WorkoutSessionScreenState();
}

class _WorkoutSessionScreenState extends State<WorkoutSessionScreen> {
  late final List<int> _customDurations;
  late final Set<int> _completedIndices;
  late final TimerService _timerService;

  int? _activeExerciseIndex;
  int? _activeRestAfterIndex;
  int _restRemainingSeconds = 0;
  int _restTotalSeconds = 0;
  Timer? _restTimer;
  int _selectedRestWaterMl = 150;
  WaterProvider? _waterProvider;

  @override
  void initState() {
    super.initState();
    _customDurations = widget.orderedExercises
        .map((e) => e.defaultDurationSec.clamp(10, 180))
        .toList();
    _completedIndices = {};
    _timerService = TimerService();
    _timerService.addListener(_onTimerChanged);
    _restoreCompletedIndices();
  }

  String get _completedStorageKey {
    final now = DateTime.now();
    final dateStr =
        '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
    return 'completed_ex_${widget.scheduleId ?? widget.workoutTitle}_$dateStr';
  }

  Future<void> _restoreCompletedIndices() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getStringList(_completedStorageKey) ?? const [];
      if (saved.isNotEmpty && mounted) {
        setState(() {
          for (final s in saved) {
            final idx = int.tryParse(s);
            if (idx != null && idx >= 0 && idx < widget.orderedExercises.length) {
              _completedIndices.add(idx);
            }
          }
        });
      }
    } catch (_) {}
  }

  Future<void> _persistCompletedIndices() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setStringList(
        _completedStorageKey,
        _completedIndices.map((e) => e.toString()).toList(),
      );
    } catch (_) {}
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _waterProvider = context.read<WaterProvider>();
  }

  void _onTimerChanged() {
    final running = _timerService.isRunning;
    Future.microtask(() {
      _waterProvider?.setWorkoutActive(running);
    });

    if (_timerService.isCompleted && _activeExerciseIndex != null) {
      final finishedIdx = _activeExerciseIndex!;
      final newlyAdded = _completedIndices.add(finishedIdx);
      _persistCompletedIndices();

      if (newlyAdded && mounted) {
        final exName = widget.orderedExercises[finishedIdx].name;
        if (widget.scheduleId != null) {
          _saveProgressToServer(exName);
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Completed "$exName"!')),
          );
        }
      }
    }
    if (mounted) setState(() {});
  }

  Future<void> _saveProgressToServer(String exName) async {
    try {
      await context.read<ScheduleProvider>().recordSessionProgress(
            scheduleId: widget.scheduleId!,
            completedExercises: _completedIndices.length,
            totalExercises: widget.orderedExercises.length,
          );
      if (mounted) {
        await context.read<DailyGoalProvider>().loadWeeklyGoals();
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                'Completed "$exName" (${_completedIndices.length}/${widget.orderedExercises.length}) • Progress saved!',
              ),
            ),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Completed "$exName" locally (sync error: $e)')),
        );
      }
    }
  }

  @override
  void dispose() {
    _restTimer?.cancel();
    _timerService.removeListener(_onTimerChanged);
    _waterProvider?.setWorkoutActive(false);
    _timerService.dispose();
    super.dispose();
  }

  void _startExercise(int index) {
    _stopRestTimer();
    setState(() {
      _activeExerciseIndex = index;
    });
    _timerService.start(
      widget.orderedExercises[index].name,
      _customDurations[index],
    );
  }

  void _startRestTimer(int afterIndex, int restSeconds) {
    if (_timerService.isRunning) {
      _timerService.pause();
    }
    _restTimer?.cancel();
    setState(() {
      _activeRestAfterIndex = afterIndex;
      _restTotalSeconds = restSeconds;
      _restRemainingSeconds = restSeconds;
    });

    _restTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_restRemainingSeconds > 1) {
        if (mounted) {
          setState(() => _restRemainingSeconds--);
        }
      } else {
        timer.cancel();
        _restTimer = null;
        if (mounted) {
          setState(() {
            _restRemainingSeconds = 0;
            _activeRestAfterIndex = null;
          });
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                'Rest complete! Ready for #${afterIndex + 2}: ${widget.orderedExercises[afterIndex + 1].name}',
              ),
            ),
          );
        }
      }
    });
  }

  void _stopRestTimer() {
    _restTimer?.cancel();
    _restTimer = null;
    if (mounted) {
      setState(() {
        _activeRestAfterIndex = null;
        _restRemainingSeconds = 0;
      });
    }
  }

  Future<void> _logRestWater(
    WaterProvider waterProvider,
    int ml,
    String exerciseName,
  ) async {
    try {
      await waterProvider.logWater(
        amountMl: ml,
        drinkContext: 'WORKOUT_REST',
        exerciseName: exerciseName,
        note: 'Rest break between consecutive exercises',
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Logged +$ml mL rest hydration (${waterProvider.todayTotalMl} / ${waterProvider.dailyTargetMl} mL today).',
            ),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not log water: $e')),
        );
      }
    }
  }

  Future<void> _launchYouTube(String url) async {
    final uri = Uri.parse(url);
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final waterProvider = context.watch<WaterProvider>();
    final exercises = widget.orderedExercises;

    final calculatedRests = widget.restSecondsList.length == (exercises.length - 1)
        ? widget.restSecondsList
        : WorkoutRestCalculator.calculateRestBetweenExercises(exercises);

    final totalSec = WorkoutRestCalculator.totalSeconds(
      List.generate(
        exercises.length,
        (i) => Exercise(
          id: exercises[i].id,
          name: exercises[i].name,
          muscleGroup: exercises[i].muscleGroup,
          exerciseType: exercises[i].exerciseType,
          equipment: exercises[i].equipment,
          gifAssetPath: exercises[i].gifAssetPath,
          instructions: exercises[i].instructions,
          defaultDurationSec: _customDurations[i],
        ),
      ),
      calculatedRests,
    );

    final isTrainingLocked = _timerService.isRunning;

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(widget.workoutTitle),
            Text(
              '${exercises.length} consecutive exercises • Est. ${WorkoutRestCalculator.formatDuration(totalSec)}',
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.normal),
            ),
          ],
        ),
      ),
      body: Column(
        children: [
          // Top Session Progress & Hydration Status Bar
          Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
            color: colorScheme.surfaceContainerHighest.withValues(alpha: 0.35),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    'Completed: ${_completedIndices.length}/${exercises.length} exercises',
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                  ),
                ),
                Icon(
                  isTrainingLocked ? Icons.lock_outline : Icons.water_drop,
                  size: 16,
                  color: isTrainingLocked ? colorScheme.error : Colors.blue.shade700,
                ),
                const SizedBox(width: 4),
                Text(
                  '${waterProvider.todayTotalMl}/${waterProvider.dailyTargetMl} mL',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: isTrainingLocked ? colorScheme.error : Colors.blue.shade700,
                  ),
                ),
              ],
            ),
          ),

          // Sequential Exercises List with Rest & Hydration Cards in between
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 40),
              itemCount: exercises.length,
              itemBuilder: (context, index) {
                final ex = exercises[index];
                final isActiveCard = _activeExerciseIndex == index;
                final isCompleted = _completedIndices.contains(index);
                final durationSec = _customDurations[index];

                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Exercise Card #index+1
                    Card(
                      margin: EdgeInsets.zero,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                        side: BorderSide(
                          color: isActiveCard
                              ? colorScheme.primary
                              : isCompleted
                                  ? Colors.green.withValues(alpha: 0.5)
                                  : colorScheme.outlineVariant.withValues(alpha: 0.4),
                          width: isActiveCard ? 2 : 1,
                        ),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            // Header: Order badge + Name + Status
                            Row(
                              children: [
                                CircleAvatar(
                                  radius: 15,
                                  backgroundColor: isCompleted
                                      ? Colors.green.shade600
                                      : colorScheme.primary,
                                  child: isCompleted
                                      ? const Icon(Icons.check, size: 16, color: Colors.white)
                                      : Text(
                                          '${index + 1}',
                                          style: const TextStyle(
                                            color: Colors.white,
                                            fontWeight: FontWeight.bold,
                                            fontSize: 13,
                                          ),
                                        ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        ex.name,
                                        style: theme.textTheme.titleMedium?.copyWith(
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                      Text(
                                        '${ex.muscleGroup} • ${ex.equipment} • ${ex.exerciseType}',
                                        style: TextStyle(
                                          fontSize: 12,
                                          color: colorScheme.onSurfaceVariant,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                if (ex.youtubeUrl != null && ex.youtubeUrl!.isNotEmpty)
                                  IconButton(
                                    tooltip: AppStrings.watchOnYoutube,
                                    icon: const Icon(Icons.play_circle_fill, color: Colors.red),
                                    onPressed: () => _launchYouTube(ex.youtubeUrl!),
                                  ),
                              ],
                            ),
                            const SizedBox(height: 10),

                            // Exercise Visual & Instructions
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(12),
                                  child: SizedBox(
                                    width: 96,
                                    height: 96,
                                    child: ExerciseImageView(
                                      assetPath: ex.gifAssetPath,
                                      exerciseName: ex.name,
                                      muscleGroup: ex.muscleGroup,
                                      fit: BoxFit.cover,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Text(
                                    ex.instructions,
                                    style: theme.textTheme.bodySmall?.copyWith(height: 1.4),
                                    maxLines: 5,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),

                            // Active Timer UI for THIS exercise
                            if (isActiveCard &&
                                (_timerService.isRunning || _timerService.isPaused)) ...[
                              Container(
                                padding: const EdgeInsets.all(14),
                                decoration: BoxDecoration(
                                  color: colorScheme.primary.withValues(alpha: 0.08),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Column(
                                  children: [
                                    Text(
                                      _timerService.formattedRemaining,
                                      style: const TextStyle(
                                        fontFamily: 'monospace',
                                        fontSize: 32,
                                        fontWeight: FontWeight.bold,
                                        letterSpacing: 2,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    LinearProgressIndicator(value: _timerService.progress),
                                    const SizedBox(height: 10),
                                    Row(
                                      mainAxisAlignment: MainAxisAlignment.center,
                                      children: [
                                        if (_timerService.isRunning)
                                          FilledButton.icon(
                                            onPressed: () => _timerService.pause(),
                                            icon: const Icon(Icons.pause, size: 18),
                                            label: const Text(AppStrings.pauseTraining),
                                            style: FilledButton.styleFrom(
                                              backgroundColor: Colors.amber.shade700,
                                            ),
                                          )
                                        else
                                          FilledButton.icon(
                                            onPressed: () => _timerService.resume(),
                                            icon: const Icon(Icons.play_arrow, size: 18),
                                            label: const Text(AppStrings.resumeTraining),
                                          ),
                                        const SizedBox(width: 10),
                                        OutlinedButton.icon(
                                          onPressed: () {
                                            _timerService.cancel();
                                            setState(() => _activeExerciseIndex = null);
                                          },
                                          icon: const Icon(Icons.stop, size: 18),
                                          label: const Text('Stop'),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            ] else ...[
                              // Duration customizer + Start Training button for EVERY exercise
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  const Text(
                                    'Customize Duration:',
                                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                                  ),
                                  Text(
                                    '${durationSec}s',
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      color: colorScheme.primary,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 6),
                              Wrap(
                                spacing: 6,
                                children: [15, 30, 45, 60, 90].map((preset) {
                                  return ChoiceChip(
                                    label: Text('${preset}s', style: const TextStyle(fontSize: 11.5)),
                                    selected: durationSec == preset,
                                    onSelected: (sel) {
                                      if (sel) {
                                        setState(() => _customDurations[index] = preset);
                                      }
                                    },
                                  );
                                }).toList(),
                              ),
                              Slider(
                                value: durationSec.toDouble(),
                                min: 10,
                                max: 180,
                                divisions: 34,
                                label: '${durationSec}s',
                                onChanged: (val) {
                                  setState(() => _customDurations[index] = val.round());
                                },
                              ),
                              FilledButton.icon(
                                onPressed: () => _startExercise(index),
                                icon: const Icon(Icons.play_arrow),
                                label: Text(
                                  isCompleted
                                      ? 'Repeat Training (${durationSec}s)'
                                      : '${AppStrings.startTraining} (${durationSec}s)',
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),

                    // Consecutive Rest & Hydration Card between Exercise[index] and Exercise[index+1]
                    if (index < exercises.length - 1) ...[
                      _buildRestBetweenCard(
                        context,
                        afterIndex: index,
                        restSeconds: calculatedRests[index],
                        nextExerciseName: exercises[index + 1].name,
                        waterProvider: waterProvider,
                        isTrainingLocked: isTrainingLocked,
                        colorScheme: colorScheme,
                      ),
                    ],
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRestBetweenCard(
    BuildContext context, {
    required int afterIndex,
    required int restSeconds,
    required String nextExerciseName,
    required WaterProvider waterProvider,
    required bool isTrainingLocked,
    required ColorScheme colorScheme,
  }) {
    final isRestingHere = _activeRestAfterIndex == afterIndex;

    return Container(
      margin: const EdgeInsets.symmetric(vertical: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: isRestingHere
            ? Colors.teal.withValues(alpha: 0.12)
            : Colors.blue.withValues(alpha: 0.07),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isRestingHere
              ? Colors.teal.withValues(alpha: 0.5)
              : Colors.blue.withValues(alpha: 0.25),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.hourglass_bottom_rounded,
                size: 18,
                color: Colors.teal.shade700,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  isRestingHere
                      ? 'Resting: $_restRemainingSeconds / ${_restTotalSeconds}s'
                      : 'Recommended Rest: ${restSeconds}s before "$nextExerciseName"',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 13,
                    color: Colors.teal.shade800,
                  ),
                ),
              ),
              if (isRestingHere)
                TextButton(
                  onPressed: _stopRestTimer,
                  child: const Text('Skip'),
                )
              else
                OutlinedButton(
                  onPressed: () => _startRestTimer(afterIndex, restSeconds),
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  child: Text('Start ${restSeconds}s Rest', style: const TextStyle(fontSize: 12)),
                ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            isTrainingLocked
                ? 'Water intake locked while exercise timer is running.'
                : 'Hydrate 100–200 mL during rest to prevent cramps & side stitches:',
            style: TextStyle(
              fontSize: 11.5,
              color: isTrainingLocked ? colorScheme.error : colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: Wrap(
                  spacing: 6,
                  children: [100, 150, 200].map((ml) {
                    return ChoiceChip(
                      label: Text('$ml mL', style: const TextStyle(fontSize: 11.5)),
                      selected: _selectedRestWaterMl == ml,
                      onSelected: isTrainingLocked
                          ? null
                          : (v) {
                              if (v) setState(() => _selectedRestWaterMl = ml);
                            },
                    );
                  }).toList(),
                ),
              ),
              FilledButton.tonalIcon(
                onPressed: isTrainingLocked || waterProvider.isLogging
                    ? null
                    : () => _logRestWater(
                          waterProvider,
                          _selectedRestWaterMl,
                          nextExerciseName,
                        ),
                icon: Icon(
                  isTrainingLocked ? Icons.lock_outline : Icons.local_drink,
                  size: 16,
                ),
                label: Text(isTrainingLocked ? 'Locked' : 'Sip $_selectedRestWaterMl mL'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
