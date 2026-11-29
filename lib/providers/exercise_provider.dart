import 'package:flutter/foundation.dart';
import '../data/models/exercise.dart';
import '../data/seed/exercises.dart';
import '../providers/auth_provider.dart';

class ExerciseProvider extends ChangeNotifier {
  final AuthProvider _authProvider;

  List<Exercise> _exercises = [];
  bool _isLoading = false;
  bool _isOfflineFallback = false;
  String? _errorMessage;

  ExerciseProvider(this._authProvider);

  List<Exercise> get exercises => _exercises;
  bool get isLoading => _isLoading;
  bool get isOfflineFallback => _isOfflineFallback;
  String? get errorMessage => _errorMessage;

  Future<void> loadExercises() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final fetched = await _authProvider.apiService.fetchExercises();
      _exercises = fetched;
      _isOfflineFallback = false;
      _isLoading = false;
      notifyListeners();
    } catch (e) {
      if (_exercises.isEmpty) {
        _exercises = List<Exercise>.from(seedExercises);
        _isOfflineFallback = true;
      }
      _errorMessage = e.toString();
      _isLoading = false;
      notifyListeners();
    }
  }
}
