import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/strings.dart';
import '../../data/models/exercise.dart';
import '../../providers/auth_provider.dart';
import '../../widgets/exercise_image_view.dart';

class ExerciseFormDialog extends StatefulWidget {
  final Exercise? existing;

  const ExerciseFormDialog({super.key, this.existing});

  static Future<bool?> show(BuildContext context, {Exercise? existing}) {
    return showDialog<bool>(
      context: context,
      builder: (_) => ExerciseFormDialog(existing: existing),
    );
  }

  @override
  State<ExerciseFormDialog> createState() => _ExerciseFormDialogState();
}

class _ExerciseFormDialogState extends State<ExerciseFormDialog> {
  static const List<String> _muscles = [
    'Chest',
    'Back',
    'Legs',
    'Shoulders',
    'Arms',
    'Core',
    'Full Body',
  ];
  static const List<String> _types = ['Gym', 'Bodyweight', 'Cardio', 'Stretching'];
  static const List<String> _equipments = ['Bodyweight', 'Dumbbell', 'Barbell', 'Machine'];

  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _imageController;
  late final TextEditingController _youtubeController;
  late final TextEditingController _durationController;
  late final TextEditingController _instructionsController;

  late String _muscleGroup;
  late String _exerciseType;
  late String _equipment;
  bool _isSaving = false;
  String? _error;

  bool get _isEditing => widget.existing != null;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _nameController = TextEditingController(text: e?.name ?? '');
    _imageController = TextEditingController(
      text: e?.gifAssetPath ?? 'assets/gifs/push_up.gif',
    );
    _youtubeController = TextEditingController(text: e?.youtubeUrl ?? '');
    _durationController = TextEditingController(
      text: (e?.defaultDurationSec ?? 30).toString(),
    );
    _instructionsController = TextEditingController(text: e?.instructions ?? '');

    _muscleGroup = (e != null && _muscles.contains(e.muscleGroup))
        ? e.muscleGroup
        : _muscles.first;
    _exerciseType = (e != null && _types.contains(e.exerciseType))
        ? e.exerciseType
        : _types.first;
    _equipment = (e != null && _equipments.contains(e.equipment))
        ? e.equipment
        : _equipments.first;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _imageController.dispose();
    _youtubeController.dispose();
    _durationController.dispose();
    _instructionsController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _isSaving = true;
      _error = null;
    });

    try {
      final auth = context.read<AuthProvider>();
      final duration = int.tryParse(_durationController.text.trim()) ?? 30;
      if (_isEditing && widget.existing!.dbId != null) {
        await auth.adminUpdateExercise(
          id: widget.existing!.dbId!,
          code: widget.existing!.id,
          name: _nameController.text.trim(),
          muscleGroup: _muscleGroup,
          exerciseType: _exerciseType,
          equipment: _equipment,
          imageUrl: _imageController.text.trim(),
          youtubeUrl: _youtubeController.text.trim(),
          instructions: _instructionsController.text.trim(),
          defaultDurationSec: duration,
        );
      } else {
        await auth.adminCreateExercise(
          name: _nameController.text.trim(),
          muscleGroup: _muscleGroup,
          exerciseType: _exerciseType,
          equipment: _equipment,
          imageUrl: _imageController.text.trim(),
          youtubeUrl: _youtubeController.text.trim(),
          instructions: _instructionsController.text.trim(),
          defaultDurationSec: duration,
        );
      }
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (mounted) {
        setState(() {
          _isSaving = false;
          _error = e.toString();
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(_isEditing ? 'Edit Exercise (Admin)' : 'Create Exercise (Admin)'),
      content: SingleChildScrollView(
        child: SizedBox(
          width: 440,
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (_error != null) ...[
                  Text(
                    _error!,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                      fontSize: 12,
                    ),
                  ),
                  const SizedBox(height: 10),
                ],
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: SizedBox(
                    height: 110,
                    width: double.infinity,
                    child: ExerciseImageView(
                      assetPath: _imageController.text.trim(),
                      exerciseName: _nameController.text.trim(),
                      muscleGroup: _muscleGroup,
                      fit: BoxFit.contain,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _nameController,
                  decoration: const InputDecoration(
                    labelText: 'Exercise Name',
                    border: OutlineInputBorder(),
                  ),
                  validator: (v) =>
                      (v == null || v.trim().isEmpty) ? AppStrings.requiredField : null,
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: _muscleGroup,
                  decoration: const InputDecoration(
                    labelText: 'Muscle Group',
                    border: OutlineInputBorder(),
                  ),
                  items: _muscles
                      .map((m) => DropdownMenuItem(value: m, child: Text(m)))
                      .toList(),
                  onChanged: (v) {
                    if (v != null) setState(() => _muscleGroup = v);
                  },
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        initialValue: _exerciseType,
                        decoration: const InputDecoration(
                          labelText: 'Type',
                          border: OutlineInputBorder(),
                        ),
                        items: _types
                            .map((t) => DropdownMenuItem(value: t, child: Text(t)))
                            .toList(),
                        onChanged: (v) {
                          if (v != null) setState(() => _exerciseType = v);
                        },
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        initialValue: _equipment,
                        decoration: const InputDecoration(
                          labelText: 'Equipment',
                          border: OutlineInputBorder(),
                        ),
                        items: _equipments
                            .map((eq) => DropdownMenuItem(value: eq, child: Text(eq)))
                            .toList(),
                        onChanged: (v) {
                          if (v != null) setState(() => _equipment = v);
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _imageController,
                  decoration: const InputDecoration(
                    labelText: 'Image URL / Local Machine Path',
                    helperText:
                        'Supports Windows path (D:\\...\\pic.gif), assets/gifs/..., or http(s)://...',
                    helperMaxLines: 2,
                    border: OutlineInputBorder(),
                  ),
                  onChanged: (_) => setState(() {}),
                  validator: (v) =>
                      (v == null || v.trim().isEmpty) ? AppStrings.requiredField : null,
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      flex: 2,
                      child: TextFormField(
                        controller: _youtubeController,
                        decoration: const InputDecoration(
                          labelText: 'YouTube URL (optional)',
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextFormField(
                        controller: _durationController,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Timer (sec)',
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _instructionsController,
                  decoration: const InputDecoration(
                    labelText: 'Instructions',
                    border: OutlineInputBorder(),
                  ),
                  maxLines: 3,
                  validator: (v) =>
                      (v == null || v.trim().isEmpty) ? AppStrings.requiredField : null,
                ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _isSaving ? null : () => Navigator.pop(context, false),
          child: const Text(AppStrings.cancel),
        ),
        FilledButton(
          onPressed: _isSaving ? null : _save,
          child: Text(_isSaving ? 'Saving...' : 'Save'),
        ),
      ],
    );
  }
}
