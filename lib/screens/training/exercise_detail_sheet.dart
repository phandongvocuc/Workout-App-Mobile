import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../core/strings.dart';
import '../../data/models/exercise.dart';
import '../../providers/water_provider.dart';
import '../../services/timer_service.dart';
import '../../widgets/exercise_image_view.dart';

class ExerciseDetailSheet extends StatefulWidget {
  final Exercise exercise;

  const ExerciseDetailSheet({super.key, required this.exercise});

  static Future<void> show(BuildContext context, Exercise exercise) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (context) => ExerciseDetailSheet(exercise: exercise),
    );
  }

  @override
  State<ExerciseDetailSheet> createState() => _ExerciseDetailSheetState();
}

class _ExerciseDetailSheetState extends State<ExerciseDetailSheet> {
  late int _selectedDuration;
  int _selectedRestWaterMl = 150;
  late final TimerService _timerService;
  WaterProvider? _waterProvider;

  @override
  void initState() {
    super.initState();
    _selectedDuration = widget.exercise.defaultDurationSec.clamp(10, 180);
    _timerService = TimerService();
    _timerService.setup(widget.exercise.name, _selectedDuration);
    _timerService.addListener(_syncWorkoutLockState);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _waterProvider = context.read<WaterProvider>();
  }

  void _syncWorkoutLockState() {
    final running = _timerService.isRunning;
    Future.microtask(() {
      _waterProvider?.setWorkoutActive(running);
    });
  }

  @override
  void dispose() {
    _timerService.removeListener(_syncWorkoutLockState);
    _waterProvider?.setWorkoutActive(false);
    _timerService.dispose();
    super.dispose();
  }

  Future<void> _logRestWater(WaterProvider waterProvider) async {
    try {
      await waterProvider.logWater(
        amountMl: _selectedRestWaterMl,
        drinkContext: 'WORKOUT_REST',
        exerciseName: widget.exercise.name,
        note: 'Rest sip during ${widget.exercise.name}',
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Logged +$_selectedRestWaterMl mL rest hydration (${waterProvider.todayTotalMl} / ${waterProvider.dailyTargetMl} mL today).',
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
    try {
      final launched = await launchUrl(
        uri,
        mode: LaunchMode.externalApplication,
      );
      if (!launched && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not open YouTube link.')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error opening link: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final waterProvider = context.watch<WaterProvider>();

    return ChangeNotifierProvider<TimerService>.value(
      value: _timerService,
      child: Consumer<TimerService>(
        builder: (context, timer, child) {
          final isTrainingActive = timer.isRunning;

          return Container(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.of(context).size.height * 0.92,
            ),
            decoration: BoxDecoration(
              color: theme.scaffoldBackgroundColor,
              borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Center(
                  child: Container(
                    margin: const EdgeInsets.only(top: 12, bottom: 8),
                    width: 44,
                    height: 5,
                    decoration: BoxDecoration(
                      color: colorScheme.onSurfaceVariant.withValues(alpha: 0.3),
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ),
                Flexible(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(16),
                          child: AspectRatio(
                            aspectRatio: 16 / 10,
                            child: ExerciseImageView(
                              assetPath: widget.exercise.gifAssetPath,
                              exerciseName: widget.exercise.name,
                              muscleGroup: widget.exercise.muscleGroup,
                              fit: BoxFit.contain,
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),

                        Text(
                          widget.exercise.name,
                          style: theme.textTheme.headlineSmall?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 10),

                        Wrap(
                          spacing: 8,
                          runSpacing: 6,
                          children: [
                            _buildMetaBadge(
                              label: widget.exercise.muscleGroup,
                              icon: Icons.fitness_center,
                              colorScheme: colorScheme,
                            ),
                            _buildMetaBadge(
                              label: widget.exercise.exerciseType,
                              icon: Icons.category,
                              colorScheme: colorScheme,
                            ),
                            _buildMetaBadge(
                              label: widget.exercise.equipment,
                              icon: Icons.build_circle_outlined,
                              colorScheme: colorScheme,
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),

                        Text(
                          AppStrings.instructions,
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.bold,
                            color: colorScheme.primary,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: colorScheme.surfaceContainerHighest.withValues(alpha: 0.35),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            widget.exercise.instructions,
                            style: theme.textTheme.bodyMedium?.copyWith(height: 1.45),
                          ),
                        ),
                        const SizedBox(height: 16),

                        if (widget.exercise.youtubeUrl != null &&
                            widget.exercise.youtubeUrl!.isNotEmpty) ...[
                          OutlinedButton.icon(
                            onPressed: () => _launchYouTube(widget.exercise.youtubeUrl!),
                            icon: const Icon(Icons.play_circle_fill, color: Colors.red),
                            label: const Text(AppStrings.watchOnYoutube),
                            style: OutlinedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(vertical: 12),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                          ),
                          const SizedBox(height: 16),
                        ],

                        // REST HYDRATION (100-200 mL; locked ONLY while active timer is running)
                        _buildRestHydrationCard(
                          context,
                          waterProvider,
                          isTrainingActive,
                          colorScheme,
                        ),
                        const SizedBox(height: 16),

                        // TIMER & WORKOUT SECTION
                        _buildTimerSection(context, timer, theme, colorScheme),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildRestHydrationCard(
    BuildContext context,
    WaterProvider waterProvider,
    bool isTrainingActive,
    ColorScheme colorScheme,
  ) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: isTrainingActive
            ? colorScheme.errorContainer.withValues(alpha: 0.35)
            : Colors.blue.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isTrainingActive
              ? colorScheme.error.withValues(alpha: 0.4)
              : Colors.blue.withValues(alpha: 0.3),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                isTrainingActive ? Icons.lock_outline : Icons.water_drop,
                size: 20,
                color: isTrainingActive ? colorScheme.error : Colors.blue.shade700,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Rest Break Hydration (100–200 mL)',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 13.5,
                    color: isTrainingActive ? colorScheme.error : Colors.blue.shade800,
                  ),
                ),
              ),
              Text(
                '${waterProvider.todayTotalMl}/${waterProvider.dailyTargetMl} mL',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            isTrainingActive
                ? 'Locked during active training! Pause or finish your set to take a small 100–200 mL sip.'
                : 'Take a smaller sip (100–200 mL) during rest breaks to avoid cramps & side stitches. Always unlocked even past daily target.',
            style: TextStyle(
              fontSize: 11.5,
              color: isTrainingActive
                  ? colorScheme.onErrorContainer
                  : colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: Wrap(
                  spacing: 6,
                  children: [100, 150, 200].map((ml) {
                    return ChoiceChip(
                      label: Text('$ml mL', style: const TextStyle(fontSize: 12)),
                      selected: _selectedRestWaterMl == ml,
                      onSelected: isTrainingActive
                          ? null
                          : (v) {
                              if (v) setState(() => _selectedRestWaterMl = ml);
                            },
                    );
                  }).toList(),
                ),
              ),
              FilledButton.icon(
                onPressed: isTrainingActive || waterProvider.isLogging
                    ? null
                    : () => _logRestWater(waterProvider),
                icon: Icon(
                  isTrainingActive ? Icons.lock : Icons.local_drink,
                  size: 16,
                ),
                label: Text(isTrainingActive ? 'Locked' : 'Drink'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildMetaBadge({
    required String label,
    required IconData icon,
    required ColorScheme colorScheme,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: colorScheme.primary.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: colorScheme.primary.withValues(alpha: 0.2),
          width: 1,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: colorScheme.primary),
          const SizedBox(width: 5),
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: colorScheme.primary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTimerSection(
    BuildContext context,
    TimerService timer,
    ThemeData theme,
    ColorScheme colorScheme,
  ) {
    if (timer.isCompleted) {
      return Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: Colors.green.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.green.withValues(alpha: 0.3)),
        ),
        child: Column(
          children: [
            const Icon(Icons.emoji_events, size: 56, color: Colors.amber),
            const SizedBox(height: 10),
            Text(
              AppStrings.exerciseComplete,
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.bold,
                color: Colors.green.shade800,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              '${AppStrings.exerciseCompleteMsg} ${widget.exercise.name}!',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium,
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () {
                      timer.reset();
                    },
                    child: const Text('Do Another Set'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: FilledButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text('Finish'),
                  ),
                ),
              ],
            ),
          ],
        ),
      );
    }

    if (timer.isRunning || timer.isPaused) {
      return Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: colorScheme.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: timer.isPaused
                ? Colors.amber.withValues(alpha: 0.5)
                : colorScheme.primary.withValues(alpha: 0.3),
            width: 1.5,
          ),
        ),
        child: Column(
          children: [
            Stack(
              alignment: Alignment.center,
              children: [
                SizedBox(
                  width: 130,
                  height: 130,
                  child: CircularProgressIndicator(
                    value: timer.progress,
                    strokeWidth: 8,
                    backgroundColor: colorScheme.surfaceContainerHighest,
                    valueColor: AlwaysStoppedAnimation<Color>(
                      timer.isPaused ? Colors.amber : colorScheme.primary,
                    ),
                  ),
                ),
                Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      timer.formattedRemaining,
                      style: const TextStyle(
                        fontFamily: 'monospace',
                        fontSize: 32,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 2,
                      ),
                    ),
                    Text(
                      timer.isPaused ? 'PAUSED (REST)' : 'TRAINING',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: timer.isPaused ? Colors.amber : colorScheme.primary,
                      ),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 20),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (timer.isRunning)
                  FilledButton.icon(
                    onPressed: () => timer.pause(),
                    icon: const Icon(Icons.pause),
                    label: const Text(AppStrings.pauseTraining),
                    style: FilledButton.styleFrom(
                      backgroundColor: Colors.amber.shade700,
                    ),
                  )
                else
                  FilledButton.icon(
                    onPressed: () => timer.resume(),
                    icon: const Icon(Icons.play_arrow),
                    label: const Text(AppStrings.resumeTraining),
                  ),
                const SizedBox(width: 12),
                OutlinedButton.icon(
                  onPressed: () => timer.cancel(),
                  icon: const Icon(Icons.stop),
                  label: const Text(AppStrings.cancelTraining),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: colorScheme.error,
                  ),
                ),
              ],
            ),
          ],
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Training Timer',
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            Text(
              '${_selectedDuration}s',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 16,
                color: colorScheme.primary,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [15, 30, 45, 60, 90].map((preset) {
            final isSelected = _selectedDuration == preset;
            return ChoiceChip(
              label: Text('${preset}s'),
              selected: isSelected,
              onSelected: (selected) {
                if (selected) {
                  setState(() {
                    _selectedDuration = preset;
                  });
                  timer.setup(widget.exercise.name, preset);
                }
              },
            );
          }).toList(),
        ),
        const SizedBox(height: 8),
        Slider(
          value: _selectedDuration.toDouble(),
          min: 10,
          max: 180,
          divisions: 34,
          label: '${_selectedDuration}s',
          onChanged: (value) {
            setState(() {
              _selectedDuration = value.round();
            });
            timer.setup(widget.exercise.name, _selectedDuration);
          },
        ),
        const SizedBox(height: 8),
        FilledButton.icon(
          onPressed: () {
            timer.start(widget.exercise.name, _selectedDuration);
          },
          icon: const Icon(Icons.timer),
          label: Text('${AppStrings.startTraining} (${_selectedDuration}s)'),
          style: FilledButton.styleFrom(
            padding: const EdgeInsets.symmetric(vertical: 16),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
          ),
        ),
      ],
    );
  }
}
