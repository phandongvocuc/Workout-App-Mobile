import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/strings.dart';
import '../../data/models/exercise.dart';
import '../../providers/auth_provider.dart';
import '../../providers/exercise_provider.dart';
import '../../providers/water_provider.dart';
import '../../widgets/empty_state_view.dart';
import '../../widgets/exercise_image_view.dart';
import 'exercise_detail_sheet.dart';
import 'exercise_form_dialog.dart';

class TrainingScreen extends StatefulWidget {
  const TrainingScreen({super.key});

  @override
  State<TrainingScreen> createState() => _TrainingScreenState();
}

class _TrainingScreenState extends State<TrainingScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  String _selectedMuscle = AppStrings.allFilter;
  String _selectedEquipment = AppStrings.allFilter;

  static const List<String> muscleGroups = [
    AppStrings.allFilter,
    'Chest',
    'Back',
    'Legs',
    'Shoulders',
    'Arms',
    'Core',
    'Full Body',
  ];

  static const List<String> equipmentList = [
    AppStrings.allFilter,
    'Bodyweight',
    'Dumbbell',
    'Barbell',
    'Machine',
  ];

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<Exercise> _filterExercises(List<Exercise> all) {
    final q = _searchQuery.trim().toLowerCase();
    return all.where((ex) {
      final matchesSearch = q.isEmpty ||
          ex.name.toLowerCase().contains(q) ||
          ex.muscleGroup.toLowerCase().contains(q) ||
          ex.equipment.toLowerCase().contains(q) ||
          ex.exerciseType.toLowerCase().contains(q);
      final matchesMuscle = _selectedMuscle == AppStrings.allFilter ||
          ex.muscleGroup.toLowerCase() == _selectedMuscle.toLowerCase();
      final matchesEquipment = _selectedEquipment == AppStrings.allFilter ||
          ex.equipment.toLowerCase() == _selectedEquipment.toLowerCase();
      return matchesSearch && matchesMuscle && matchesEquipment;
    }).toList();
  }

  void _resetFilters() {
    _searchController.clear();
    setState(() {
      _searchQuery = '';
      _selectedMuscle = AppStrings.allFilter;
      _selectedEquipment = AppStrings.allFilter;
    });
  }

  Future<void> _openAdminExerciseForm({Exercise? existing}) async {
    final saved = await ExerciseFormDialog.show(context, existing: existing);
    if (saved == true && mounted) {
      await context.read<ExerciseProvider>().loadExercises();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(existing == null ? 'Exercise created!' : 'Exercise updated!'),
          ),
        );
      }
    }
  }

  Future<void> _deleteExercise(Exercise ex) async {
    if (ex.dbId == null) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Exercise?'),
        content: Text('Remove "${ex.name}" from the system exercise library?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text(AppStrings.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(ctx).colorScheme.error,
            ),
            child: const Text(AppStrings.delete),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      try {
        await context.read<AuthProvider>().adminDeleteExercise(ex.dbId!);
        if (mounted) {
          await context.read<ExerciseProvider>().loadExercises();
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text('Deleted ${ex.name}')),
            );
          }
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Delete failed: $e')),
          );
        }
      }
    }
  }

  Future<void> _openNormalDrinkSheet() async {
    final waterProvider = context.read<WaterProvider>();
    if (waterProvider.isWorkoutActive) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Water button is locked while workout timer is running.'),
        ),
      );
      return;
    }

    int selectedMl = 350;
    final noteController = TextEditingController();

    final confirmed = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => Padding(
          padding: EdgeInsets.fromLTRB(
            20,
            20,
            20,
            MediaQuery.of(ctx).viewInsets.bottom + 24,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Icon(Icons.water_drop, color: Colors.blue.shade600),
                  const SizedBox(width: 8),
                  const Text(
                    'Daily Water Intake (300–500 mL)',
                    style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                'Normal daytime hydration: 300–500 mL. You can continue drinking even after exceeding your daily target.',
                style: TextStyle(
                  fontSize: 12.5,
                  color: Theme.of(ctx).colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [300, 350, 400, 500].map((ml) {
                  final selected = selectedMl == ml;
                  return ChoiceChip(
                    label: Text('$ml mL'),
                    selected: selected,
                    onSelected: (v) {
                      if (v) setModalState(() => selectedMl = ml);
                    },
                  );
                }).toList(),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: noteController,
                decoration: const InputDecoration(
                  labelText: 'Note (optional)',
                  hintText: 'e.g. Morning hydration, post-lunch...',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: () => Navigator.pop(ctx, true),
                icon: const Icon(Icons.local_drink),
                label: Text('Drink $selectedMl mL'),
              ),
            ],
          ),
        ),
      ),
    );

    if (confirmed == true && mounted) {
      try {
        await waterProvider.logWater(
          amountMl: selectedMl,
          drinkContext: 'NORMAL',
          note: noteController.text.trim().isEmpty
              ? 'Daily normal hydration'
              : noteController.text.trim(),
        );
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Logged +$selectedMl mL water intake!')),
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
    noteController.dispose();
  }

  Future<void> _showWaterHistoryDialog() async {
    final waterProvider = context.read<WaterProvider>();
    await waterProvider.loadWaterHistory();
    if (!mounted) return;

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) {
        final records = waterProvider.records;
        return DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.6,
          maxChildSize: 0.9,
          builder: (_, scrollController) => Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
                child: Row(
                  children: [
                    Icon(Icons.history, color: Colors.blue.shade600),
                    const SizedBox(width: 8),
                    const Expanded(
                      child: Text(
                        'Water Intake History',
                        style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
                      ),
                    ),
                    Text(
                      '${waterProvider.todayTotalMl} / ${waterProvider.dailyTargetMl} mL',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: Colors.blue.shade700,
                      ),
                    ),
                  ],
                ),
              ),
              const Divider(height: 1),
              Expanded(
                child: records.isEmpty
                    ? const Center(child: Text('No water intake records yet.'))
                    : ListView.builder(
                        controller: scrollController,
                        padding: const EdgeInsets.all(12),
                        itemCount: records.length,
                        itemBuilder: (_, index) {
                          final item = records[index];
                          final timeStr =
                              '${item.recordedAt.month}/${item.recordedAt.day} '
                              '${item.recordedAt.hour.toString().padLeft(2, '0')}:'
                              '${item.recordedAt.minute.toString().padLeft(2, '0')}';
                          return Card(
                            margin: const EdgeInsets.only(bottom: 8),
                            child: ListTile(
                              leading: CircleAvatar(
                                backgroundColor: item.isWorkoutRest
                                    ? Colors.teal.withValues(alpha: 0.15)
                                    : Colors.blue.withValues(alpha: 0.15),
                                child: Icon(
                                  item.isWorkoutRest
                                      ? Icons.fitness_center
                                      : Icons.water_drop,
                                  color: item.isWorkoutRest
                                      ? Colors.teal
                                      : Colors.blue,
                                  size: 20,
                                ),
                              ),
                              title: Text(
                                '+${item.amountMl} mL • ${item.isWorkoutRest ? "Workout Rest" : "Normal"}',
                                style: const TextStyle(fontWeight: FontWeight.w600),
                              ),
                              subtitle: Text(
                                [
                                  timeStr,
                                  if (item.exerciseName != null) item.exerciseName!,
                                  if (item.note != null) item.note!,
                                ].join(' • '),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          );
                        },
                      ),
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final auth = context.watch<AuthProvider>();
    final isAdmin = auth.isAdmin;
    final exerciseProvider = context.watch<ExerciseProvider>();
    final waterProvider = context.watch<WaterProvider>();
    final exercises = _filterExercises(exerciseProvider.exercises);

    final progress = waterProvider.dailyTargetMl > 0
        ? (waterProvider.todayTotalMl / waterProvider.dailyTargetMl).clamp(0.0, 1.0)
        : 0.0;

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Text(AppStrings.trainingTitle),
                if (isAdmin) ...[
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(
                      color: colorScheme.primaryContainer,
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      'ADMIN CRUD',
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                        color: colorScheme.onPrimaryContainer,
                      ),
                    ),
                  ),
                ],
              ],
            ),
            Text(
              isAdmin
                  ? 'Train or manage system gym exercises'
                  : 'Search & select an exercise to start training',
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.normal),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Water History',
            icon: const Icon(Icons.water_drop_outlined),
            onPressed: _showWaterHistoryDialog,
          ),
          IconButton(
            tooltip: 'Refresh Exercises',
            icon: const Icon(Icons.refresh),
            onPressed: () {
              exerciseProvider.loadExercises();
              waterProvider.loadWaterHistory();
            },
          ),
        ],
      ),
      floatingActionButton: isAdmin
          ? FloatingActionButton.extended(
              onPressed: () => _openAdminExerciseForm(),
              icon: const Icon(Icons.add),
              label: const Text('Add Exercise'),
            )
          : null,
      body: Column(
        children: [
          // Daily Hydration Card
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 6),
            child: Card(
              margin: EdgeInsets.zero,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.water_drop, color: Colors.blue.shade600, size: 20),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Today Hydration: ${waterProvider.todayTotalMl} / ${waterProvider.dailyTargetMl} mL',
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 13.5,
                                ),
                              ),
                              Text(
                                waterProvider.isWorkoutActive
                                    ? 'Locked during active exercise timer'
                                    : waterProvider.targetReached
                                        ? 'Target reached (+${waterProvider.exceededMl} mL extra allowed)'
                                        : '${waterProvider.remainingMl} mL remaining to daily target',
                                style: TextStyle(
                                  fontSize: 11.5,
                                  color: waterProvider.isWorkoutActive
                                      ? colorScheme.error
                                      : waterProvider.targetReached
                                          ? Colors.green.shade700
                                          : colorScheme.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                        ),
                        FilledButton.tonalIcon(
                          onPressed: waterProvider.isWorkoutActive || waterProvider.isLogging
                              ? null
                              : _openNormalDrinkSheet,
                          icon: Icon(
                            waterProvider.isWorkoutActive
                                ? Icons.lock_outline
                                : Icons.local_drink_outlined,
                            size: 16,
                          ),
                          label: Text(
                            waterProvider.isWorkoutActive ? 'Locked' : 'Drink Water',
                            style: const TextStyle(fontSize: 12),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(6),
                      child: LinearProgressIndicator(
                        value: progress,
                        minHeight: 6,
                        backgroundColor: colorScheme.surfaceContainerHighest,
                        valueColor: AlwaysStoppedAnimation<Color>(
                          waterProvider.targetReached
                              ? Colors.green.shade600
                              : Colors.blue.shade600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),

          // Exercise Search Bar
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
            child: TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: 'Search exercises by name, muscle, or equipment...',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _searchQuery.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: () {
                          _searchController.clear();
                          setState(() => _searchQuery = '');
                        },
                      )
                    : null,
                isDense: true,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              onChanged: (val) => setState(() => _searchQuery = val),
            ),
          ),

          // Filter chips
          Container(
            color: theme.scaffoldBackgroundColor,
            padding: const EdgeInsets.only(top: 4, bottom: 4),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  height: 40,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    itemCount: muscleGroups.length,
                    separatorBuilder: (_, __) => const SizedBox(width: 8),
                    itemBuilder: (context, index) {
                      final muscle = muscleGroups[index];
                      final isSelected = _selectedMuscle == muscle;
                      return ChoiceChip(
                        label: Text(muscle),
                        selected: isSelected,
                        onSelected: (selected) {
                          if (selected) {
                            setState(() {
                              _selectedMuscle = muscle;
                            });
                          }
                        },
                      );
                    },
                  ),
                ),
                const SizedBox(height: 4),
                SizedBox(
                  height: 36,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    itemCount: equipmentList.length,
                    separatorBuilder: (_, __) => const SizedBox(width: 8),
                    itemBuilder: (context, index) {
                      final equip = equipmentList[index];
                      final isSelected = _selectedEquipment == equip;
                      return FilterChip(
                        label: Text(
                          equip,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                          ),
                        ),
                        selected: isSelected,
                        onSelected: (selected) {
                          setState(() {
                            _selectedEquipment = selected ? equip : AppStrings.allFilter;
                          });
                        },
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
          const Divider(height: 1),

          // Exercise List (Admin sees Edit/Delete menu; User sees read-only)
          Expanded(
            child: exerciseProvider.isLoading && exerciseProvider.exercises.isEmpty
                ? const Center(child: CircularProgressIndicator())
                : exercises.isEmpty
                    ? EmptyStateView(
                        icon: Icons.fitness_center_outlined,
                        title: AppStrings.noExercisesFound,
                        subtitle: 'Try adjusting your search or muscle/equipment filter.',
                        actionLabel: AppStrings.resetFilters,
                        onAction: _resetFilters,
                      )
                    : RefreshIndicator(
                        onRefresh: exerciseProvider.loadExercises,
                        child: ListView.builder(
                          padding: const EdgeInsets.fromLTRB(16, 12, 16, 88),
                          itemCount: exercises.length,
                          itemBuilder: (context, index) {
                            final exercise = exercises[index];
                            return _ExerciseCard(
                              exercise: exercise,
                              isAdmin: isAdmin,
                              onTap: () => ExerciseDetailSheet.show(context, exercise),
                              onEdit: () => _openAdminExerciseForm(existing: exercise),
                              onDelete: () => _deleteExercise(exercise),
                            );
                          },
                        ),
                      ),
          ),
        ],
      ),
    );
  }
}

class _ExerciseCard extends StatelessWidget {
  final Exercise exercise;
  final bool isAdmin;
  final VoidCallback onTap;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const _ExerciseCard({
    required this.exercise,
    required this.isAdmin,
    required this.onTap,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: SizedBox(
                  width: 88,
                  height: 88,
                  child: ExerciseImageView(
                    assetPath: exercise.gifAssetPath,
                    exerciseName: exercise.name,
                    muscleGroup: exercise.muscleGroup,
                    fit: BoxFit.cover,
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      exercise.name,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      children: [
                        _buildSmallChip(
                          exercise.muscleGroup,
                          colorScheme.primaryContainer,
                          colorScheme.onPrimaryContainer,
                        ),
                        _buildSmallChip(
                          exercise.equipment,
                          colorScheme.surfaceContainerHighest,
                          colorScheme.onSurfaceVariant,
                        ),
                        _buildSmallChip(
                          exercise.exerciseType,
                          colorScheme.tertiaryContainer,
                          colorScheme.onTertiaryContainer,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 4),
              if (isAdmin && exercise.dbId != null)
                PopupMenuButton<String>(
                  onSelected: (action) {
                    if (action == 'edit') {
                      onEdit();
                    } else if (action == 'delete') {
                      onDelete();
                    }
                  },
                  itemBuilder: (_) => const [
                    PopupMenuItem(
                      value: 'edit',
                      child: Row(
                        children: [
                          Icon(Icons.edit_outlined, size: 18),
                          SizedBox(width: 8),
                          Text('Edit'),
                        ],
                      ),
                    ),
                    PopupMenuItem(
                      value: 'delete',
                      child: Row(
                        children: [
                          Icon(Icons.delete_outline, size: 18, color: Colors.red),
                          SizedBox(width: 8),
                          Text('Delete', style: TextStyle(color: Colors.red)),
                        ],
                      ),
                    ),
                  ],
                )
              else
                Icon(
                  Icons.chevron_right,
                  color: colorScheme.onSurfaceVariant.withValues(alpha: 0.5),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSmallChip(String label, Color bgColor, Color textColor) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: textColor,
        ),
      ),
    );
  }
}
