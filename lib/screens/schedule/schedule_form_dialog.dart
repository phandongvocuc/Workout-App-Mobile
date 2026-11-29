import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/strings.dart';
import '../../core/workout_rest_calculator.dart';
import '../../data/models/exercise.dart';
import '../../data/models/schedule_item.dart';
import '../../providers/exercise_provider.dart';
import '../../providers/notification_settings_provider.dart';
import '../../providers/schedule_provider.dart';
import '../../widgets/exercise_image_view.dart';

class ScheduleFormDialog extends StatefulWidget {
  final ScheduleItem? existingItem;

  const ScheduleFormDialog({super.key, this.existingItem});

  static Future<void> show(BuildContext context, {ScheduleItem? existingItem}) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (context) => ScheduleFormDialog(existingItem: existingItem),
    );
  }

  @override
  State<ScheduleFormDialog> createState() => _ScheduleFormDialogState();
}

class _ScheduleFormDialogState extends State<ScheduleFormDialog> {
  final _formKey = GlobalKey<FormState>();

  late int _editingDay; // Used when editing single existing item
  late Set<int> _selectedDays; // Multi-day selection when adding new workout
  late TimeOfDay _selectedTime;
  late final TextEditingController _titleController;
  late final TextEditingController _descriptionController;
  late List<String> _selectedExerciseIds; // Ordered: first picked -> first trained
  bool _isSaving = false;

  bool get _isEditing => widget.existingItem != null;

  static const List<Map<String, dynamic>> _daysOfWeek = [
    {'day': 1, 'name': 'Mon', 'fullName': 'Monday'},
    {'day': 2, 'name': 'Tue', 'fullName': 'Tuesday'},
    {'day': 3, 'name': 'Wed', 'fullName': 'Wednesday'},
    {'day': 4, 'name': 'Thu', 'fullName': 'Thursday'},
    {'day': 5, 'name': 'Fri', 'fullName': 'Friday'},
    {'day': 6, 'name': 'Sat', 'fullName': 'Saturday'},
    {'day': 7, 'name': 'Sun', 'fullName': 'Sunday'},
  ];

  @override
  void initState() {
    super.initState();
    final item = widget.existingItem;
    if (item != null) {
      _editingDay = item.dayOfWeek;
      _selectedDays = {item.dayOfWeek};
      _selectedTime = TimeOfDay(hour: item.timeHour, minute: item.timeMinute);
      _titleController = TextEditingController(text: item.title);
      _descriptionController = TextEditingController(text: item.description ?? '');
      _selectedExerciseIds = List<String>.from(item.exerciseIds);
    } else {
      final today = DateTime.now().weekday;
      _editingDay = today;
      _selectedDays = {today};
      _selectedTime = const TimeOfDay(hour: 7, minute: 0);
      _titleController = TextEditingController();
      _descriptionController = TextEditingController();
      _selectedExerciseIds = [];
    }

    WidgetsBinding.instance.addPostFrameCallback((_) {
      final exProvider = context.read<ExerciseProvider>();
      if (exProvider.exercises.isEmpty) {
        exProvider.loadExercises();
      }
    });
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  List<Exercise> _resolveOrderedExercises(List<Exercise> catalog) {
    final map = {for (final e in catalog) e.id: e};
    return _selectedExerciseIds
        .map((id) => map[id])
        .whereType<Exercise>()
        .toList();
  }

  Future<void> _pickTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _selectedTime,
    );
    if (picked != null) {
      setState(() {
        _selectedTime = picked;
      });
    }
  }

  Future<void> _openExercisePicker(List<Exercise> catalog) async {
    final result = await showModalBottomSheet<List<String>>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => _OrderedExercisePickerSheet(
        catalog: catalog,
        initialSelectedIds: _selectedExerciseIds,
      ),
    );
    if (result != null && mounted) {
      setState(() {
        _selectedExerciseIds = result;
      });
    }
  }

  void _moveExercise(int oldIndex, int newIndex) {
    setState(() {
      if (newIndex < 0 || newIndex >= _selectedExerciseIds.length) return;
      final item = _selectedExerciseIds.removeAt(oldIndex);
      _selectedExerciseIds.insert(newIndex, item);
    });
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    if (!_isEditing && _selectedDays.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select at least one day of the week.')),
      );
      return;
    }

    setState(() {
      _isSaving = true;
    });

    try {
      final scheduleProvider = context.read<ScheduleProvider>();
      final notifSettings = context.read<NotificationSettingsProvider>();
      final catalog = context.read<ExerciseProvider>().exercises;
      final ordered = _resolveOrderedExercises(catalog);
      final rests = WorkoutRestCalculator.calculateRestBetweenExercises(ordered);

      final desc = _descriptionController.text.trim().isEmpty
          ? null
          : _descriptionController.text.trim();

      if (_isEditing) {
        final itemToSave = ScheduleItem(
          id: widget.existingItem?.id,
          dayOfWeek: _editingDay,
          timeHour: _selectedTime.hour,
          timeMinute: _selectedTime.minute,
          title: _titleController.text.trim(),
          description: desc,
          createdAt: widget.existingItem?.createdAt ??
              DateTime.now().millisecondsSinceEpoch,
          exerciseIds: List<String>.from(_selectedExerciseIds),
          restSecondsList: rests,
        );
        await scheduleProvider.updateItem(
          item: itemToSave,
          leadMinutes: notifSettings.reminderLeadMinutes,
          notificationsEnabled: notifSettings.notificationsEnabled,
        );
      } else {
        await scheduleProvider.addItemsForDays(
          daysOfWeek: _selectedDays.toList(),
          timeHour: _selectedTime.hour,
          timeMinute: _selectedTime.minute,
          title: _titleController.text.trim(),
          description: desc,
          exerciseIds: List<String>.from(_selectedExerciseIds),
          restSecondsList: rests,
          leadMinutes: notifSettings.reminderLeadMinutes,
          notificationsEnabled: notifSettings.notificationsEnabled,
        );
      }

      if (mounted) {
        Navigator.of(context).pop();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              _isEditing
                  ? 'Workout updated (${ordered.length} exercises)!'
                  : 'Scheduled across ${_selectedDays.length} day(s)!',
            ),
            duration: const Duration(seconds: 2),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isSaving = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error saving workout: $e')),
        );
      }
    }
  }

  Future<void> _confirmDelete() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text(AppStrings.confirmDeleteTitle),
        content: const Text(AppStrings.confirmDeleteMsg),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text(AppStrings.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.error,
            ),
            child: const Text(AppStrings.delete),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      setState(() {
        _isSaving = true;
      });
      try {
        await context.read<ScheduleProvider>().deleteItem(widget.existingItem!.id!);
        if (mounted) {
          Navigator.of(context).pop();
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Workout deleted.')),
          );
        }
      } catch (e) {
        if (mounted) {
          setState(() {
            _isSaving = false;
          });
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Error deleting workout: $e')),
          );
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    final catalog = context.watch<ExerciseProvider>().exercises;
    final orderedExercises = _resolveOrderedExercises(catalog);
    final rests = WorkoutRestCalculator.calculateRestBetweenExercises(orderedExercises);
    final totalEstSec = WorkoutRestCalculator.totalSeconds(orderedExercises, rests);

    final hourStr = _selectedTime.hour.toString().padLeft(2, '0');
    final minuteStr = _selectedTime.minute.toString().padLeft(2, '0');
    final timeFormatted = '$hourStr:$minuteStr';

    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.92,
      ),
      decoration: BoxDecoration(
        color: theme.scaffoldBackgroundColor,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Padding(
        padding: EdgeInsets.only(bottom: bottomInset),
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
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Header
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            _isEditing
                                ? AppStrings.editSchedule
                                : AppStrings.addSchedule,
                            style: theme.textTheme.titleLarge?.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          if (_isEditing)
                            IconButton(
                              onPressed: _isSaving ? null : _confirmDelete,
                              icon: Icon(
                                Icons.delete_outline,
                                color: colorScheme.error,
                              ),
                              tooltip: AppStrings.deleteWorkout,
                            ),
                        ],
                      ),
                      const SizedBox(height: 12),

                      // Day(s) of week selector
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            _isEditing
                                ? AppStrings.dayLabel
                                : 'Days of the Week (Multi-select)',
                            style: theme.textTheme.labelMedium?.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          if (!_isEditing)
                            Wrap(
                              spacing: 6,
                              children: [
                                TextButton(
                                  style: TextButton.styleFrom(
                                    padding: const EdgeInsets.symmetric(horizontal: 6),
                                    minimumSize: Size.zero,
                                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                  ),
                                  onPressed: () {
                                    setState(() => _selectedDays = {1, 2, 3, 4, 5});
                                  },
                                  child: const Text('Mon–Fri', style: TextStyle(fontSize: 12)),
                                ),
                                TextButton(
                                  style: TextButton.styleFrom(
                                    padding: const EdgeInsets.symmetric(horizontal: 6),
                                    minimumSize: Size.zero,
                                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                  ),
                                  onPressed: () {
                                    setState(() => _selectedDays = {1, 2, 3, 4, 5, 6, 7});
                                  },
                                  child: const Text('All 7', style: TextStyle(fontSize: 12)),
                                ),
                              ],
                            ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: _daysOfWeek.map((dayData) {
                          final dayNum = dayData['day'] as int;
                          final label = dayData['name'] as String;
                          if (_isEditing) {
                            return ChoiceChip(
                              label: Text(label),
                              selected: _editingDay == dayNum,
                              onSelected: (selected) {
                                if (selected) setState(() => _editingDay = dayNum);
                              },
                            );
                          }
                          final checked = _selectedDays.contains(dayNum);
                          return FilterChip(
                            label: Text(label),
                            selected: checked,
                            onSelected: (selected) {
                              setState(() {
                                if (selected) {
                                  _selectedDays.add(dayNum);
                                } else {
                                  _selectedDays.remove(dayNum);
                                }
                              });
                            },
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: 16),

                      // Time selector
                      Text(
                        AppStrings.timeLabel,
                        style: theme.textTheme.labelMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 8),
                      InkWell(
                        onTap: _pickTime,
                        borderRadius: BorderRadius.circular(12),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 12,
                          ),
                          decoration: BoxDecoration(
                            color: colorScheme.surface,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: colorScheme.outlineVariant.withValues(alpha: 0.5),
                            ),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Row(
                                children: [
                                  Icon(
                                    Icons.access_time_filled,
                                    color: colorScheme.primary,
                                    size: 22,
                                  ),
                                  const SizedBox(width: 12),
                                  Text(
                                    timeFormatted,
                                    style: const TextStyle(
                                      fontFamily: 'monospace',
                                      fontSize: 20,
                                      fontWeight: FontWeight.bold,
                                      letterSpacing: 1,
                                    ),
                                  ),
                                ],
                              ),
                              Text(
                                'Change',
                                style: TextStyle(
                                  color: colorScheme.primary,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),

                      // Title textfield
                      TextFormField(
                        controller: _titleController,
                        decoration: InputDecoration(
                          labelText: AppStrings.workoutTitleLabel,
                          hintText: 'e.g. Chest & Triceps, Leg Day, Cardio',
                          prefixIcon: const Icon(Icons.fitness_center),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          filled: true,
                          fillColor: colorScheme.surface,
                        ),
                        validator: (value) {
                          if (value == null || value.trim().isEmpty) {
                            return AppStrings.requiredField;
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 14),

                      // Description textfield
                      TextFormField(
                        controller: _descriptionController,
                        maxLines: 2,
                        decoration: InputDecoration(
                          labelText: AppStrings.workoutNotesLabel,
                          hintText: 'e.g. Focus on controlled eccentric tempo',
                          alignLabelWithHint: true,
                          prefixIcon: const Icon(Icons.notes),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          filled: true,
                          fillColor: colorScheme.surface,
                        ),
                      ),
                      const SizedBox(height: 18),

                      // Linked Training Exercises Selector (Ordered + Auto Rest Calculation)
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Exercises (${orderedExercises.length} selected)',
                                  style: theme.textTheme.titleSmall?.copyWith(
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                Text(
                                  orderedExercises.isEmpty
                                      ? 'Pick exercises from Training in order'
                                      : 'Est. ${WorkoutRestCalculator.formatDuration(totalEstSec)} incl. rest & water breaks',
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    color: colorScheme.onSurfaceVariant,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          FilledButton.tonalIcon(
                            onPressed: () => _openExercisePicker(catalog),
                            icon: const Icon(Icons.playlist_add_check, size: 18),
                            label: Text(
                              orderedExercises.isEmpty ? 'Pick Exercises' : 'Edit List',
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),

                      if (orderedExercises.isNotEmpty)
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: colorScheme.surfaceContainerHighest.withValues(alpha: 0.35),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: colorScheme.outlineVariant.withValues(alpha: 0.4),
                            ),
                          ),
                          child: Column(
                            children: [
                              for (var i = 0; i < orderedExercises.length; i++) ...[
                                Row(
                                  children: [
                                    CircleAvatar(
                                      radius: 12,
                                      backgroundColor: colorScheme.primary,
                                      child: Text(
                                        '${i + 1}',
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 11,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Text(
                                        '${orderedExercises[i].name} (${orderedExercises[i].defaultDurationSec}s)',
                                        style: const TextStyle(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ),
                                    if (i > 0)
                                      IconButton(
                                        icon: const Icon(Icons.arrow_upward, size: 16),
                                        padding: EdgeInsets.zero,
                                        constraints: const BoxConstraints(minWidth: 28, minHeight: 28),
                                        onPressed: () => _moveExercise(i, i - 1),
                                      ),
                                    if (i < orderedExercises.length - 1)
                                      IconButton(
                                        icon: const Icon(Icons.arrow_downward, size: 16),
                                        padding: EdgeInsets.zero,
                                        constraints: const BoxConstraints(minWidth: 28, minHeight: 28),
                                        onPressed: () => _moveExercise(i, i + 1),
                                      ),
                                    IconButton(
                                      icon: Icon(Icons.close, size: 16, color: colorScheme.error),
                                      padding: EdgeInsets.zero,
                                      constraints: const BoxConstraints(minWidth: 28, minHeight: 28),
                                      onPressed: () {
                                        setState(() => _selectedExerciseIds.removeAt(i));
                                      },
                                    ),
                                  ],
                                ),
                                if (i < rests.length)
                                  Padding(
                                    padding: const EdgeInsets.only(left: 32, top: 2, bottom: 6),
                                    child: Row(
                                      children: [
                                        Icon(Icons.water_drop, size: 12, color: Colors.blue.shade600),
                                        const SizedBox(width: 4),
                                        Text(
                                          'Rest ${rests[i]}s • Sip 100–200 mL',
                                          style: TextStyle(
                                            fontSize: 11,
                                            color: Colors.teal.shade700,
                                            fontWeight: FontWeight.w500,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                              ],
                            ],
                          ),
                        ),
                      const SizedBox(height: 22),

                      // Save button
                      FilledButton.icon(
                        onPressed: _isSaving ? null : _save,
                        icon: _isSaving
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : const Icon(Icons.check),
                        label: Text(
                          _isSaving
                              ? 'Saving...'
                              : (_isEditing
                                  ? 'Save Changes'
                                  : 'Save Workout (${_selectedDays.length} day${_selectedDays.length == 1 ? "" : "s"})'),
                        ),
                        style: FilledButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                      ),

                      if (_isEditing) ...[
                        const SizedBox(height: 12),
                        OutlinedButton.icon(
                          onPressed: _isSaving ? null : _confirmDelete,
                          icon: Icon(Icons.delete_outline, color: colorScheme.error),
                          label: Text(
                            AppStrings.deleteWorkout,
                            style: TextStyle(color: colorScheme.error),
                          ),
                          style: OutlinedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            side: BorderSide(color: colorScheme.error.withValues(alpha: 0.5)),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _OrderedExercisePickerSheet extends StatefulWidget {
  final List<Exercise> catalog;
  final List<String> initialSelectedIds;

  const _OrderedExercisePickerSheet({
    required this.catalog,
    required this.initialSelectedIds,
  });

  @override
  State<_OrderedExercisePickerSheet> createState() =>
      _OrderedExercisePickerSheetState();
}

class _OrderedExercisePickerSheetState
    extends State<_OrderedExercisePickerSheet> {
  final TextEditingController _searchController = TextEditingController();
  late List<String> _orderedSelectedIds;
  String _searchQuery = '';
  String _selectedMuscle = 'All';

  static const List<String> _muscles = [
    'All',
    'Chest',
    'Back',
    'Legs',
    'Shoulders',
    'Arms',
    'Core',
    'Full Body',
  ];

  @override
  void initState() {
    super.initState();
    _orderedSelectedIds = List<String>.from(widget.initialSelectedIds);
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _toggleExercise(String id) {
    setState(() {
      if (_orderedSelectedIds.contains(id)) {
        _orderedSelectedIds.remove(id);
      } else {
        // Appends to end: first ticked = index 0 = trained first!
        _orderedSelectedIds.add(id);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final q = _searchQuery.trim().toLowerCase();

    final filtered = widget.catalog.where((ex) {
      final matchSearch = q.isEmpty ||
          ex.name.toLowerCase().contains(q) ||
          ex.muscleGroup.toLowerCase().contains(q) ||
          ex.equipment.toLowerCase().contains(q);
      final matchMuscle = _selectedMuscle == 'All' ||
          ex.muscleGroup.toLowerCase() == _selectedMuscle.toLowerCase();
      return matchSearch && matchMuscle;
    }).toList();

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Select Exercises (${_orderedSelectedIds.length})'),
            const Text(
              'First selected will be trained first',
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.normal),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => setState(() => _orderedSelectedIds.clear()),
            child: const Text('Clear'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, _orderedSelectedIds),
            child: const Text('Done'),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 6),
            child: TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: 'Search exercises...',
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
              onChanged: (v) => setState(() => _searchQuery = v),
            ),
          ),
          SizedBox(
            height: 42,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: _muscles.length,
              separatorBuilder: (_, __) => const SizedBox(width: 8),
              itemBuilder: (_, idx) {
                final m = _muscles[idx];
                return ChoiceChip(
                  label: Text(m),
                  selected: _selectedMuscle == m,
                  onSelected: (sel) {
                    if (sel) setState(() => _selectedMuscle = m);
                  },
                );
              },
            ),
          ),
          const Divider(height: 1),
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.all(12),
              itemCount: filtered.length,
              itemBuilder: (_, index) {
                final ex = filtered[index];
                final orderIdx = _orderedSelectedIds.indexOf(ex.id);
                final isSelected = orderIdx != -1;

                return Card(
                  margin: const EdgeInsets.only(bottom: 8),
                  color: isSelected
                      ? colorScheme.primaryContainer.withValues(alpha: 0.35)
                      : null,
                  child: ListTile(
                    onTap: () => _toggleExercise(ex.id),
                    leading: ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: SizedBox(
                        width: 52,
                        height: 52,
                        child: ExerciseImageView(
                          assetPath: ex.gifAssetPath,
                          exerciseName: ex.name,
                          muscleGroup: ex.muscleGroup,
                          fit: BoxFit.cover,
                        ),
                      ),
                    ),
                    title: Text(
                      ex.name,
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    subtitle: Text(
                      '${ex.muscleGroup} • ${ex.equipment} • ${ex.defaultDurationSec}s',
                    ),
                    trailing: isSelected
                        ? CircleAvatar(
                            radius: 14,
                            backgroundColor: colorScheme.primary,
                            child: Text(
                              '${orderIdx + 1}',
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                                fontSize: 12,
                              ),
                            ),
                          )
                        : const Icon(Icons.check_box_outline_blank),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
