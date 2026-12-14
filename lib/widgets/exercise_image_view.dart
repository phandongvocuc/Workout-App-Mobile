import 'dart:io';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../data/repositories/prefs_repository.dart';
import '../providers/auth_provider.dart';

class ExerciseImageView extends StatelessWidget {
  final String assetPath;
  final String exerciseName;
  final String muscleGroup;
  final double? height;
  final double? width;
  final BoxFit fit;
  final String? baseUrlOverride;

  const ExerciseImageView({
    super.key,
    required this.assetPath,
    required this.exerciseName,
    required this.muscleGroup,
    this.height,
    this.width,
    this.fit = BoxFit.cover,
    this.baseUrlOverride,
  });

  IconData _getMuscleIcon(String muscle) {
    switch (muscle.toLowerCase()) {
      case 'chest':
        return Icons.fitness_center;
      case 'back':
        return Icons.accessibility_new;
      case 'legs':
        return Icons.directions_walk;
      case 'shoulders':
        return Icons.accessibility;
      case 'arms':
        return Icons.sports_mma;
      case 'core':
        return Icons.sports_gymnastics;
      default:
        return Icons.bolt;
    }
  }

  String _resolveBaseUrl(BuildContext context) {
    if (baseUrlOverride != null && baseUrlOverride!.isNotEmpty) {
      return baseUrlOverride!;
    }
    try {
      return context.read<AuthProvider>().apiBaseUrl;
    } catch (_) {
      return PrefsRepository.defaultApiBaseUrl;
    }
  }

  bool _isRemoteHttpUrl(String path) {
    final lower = path.trim().toLowerCase();
    return lower.startsWith('http://') || lower.startsWith('https://');
  }

  bool _isBackendRelativeUrl(String path) {
    return path.trim().startsWith('/api/');
  }

  bool _isLocalMachinePath(String path) {
    final trimmed = path.trim();
    if (trimmed.startsWith('file://')) return true;
    // Windows drive path e.g. D:\... or C:/...
    if (RegExp(r'^[a-zA-Z]:[\\/]').hasMatch(trimmed)) return true;
    // Unix absolute path not starting with /api/
    if (trimmed.startsWith('/') && !trimmed.startsWith('/api/')) return true;
    return false;
  }

  Widget _buildPlaceholder(ColorScheme colorScheme) {
    return Container(
      height: height,
      width: width,
      color: colorScheme.surfaceContainerHighest.withValues(alpha: 0.4),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            _getMuscleIcon(muscleGroup),
            size: (height != null && height! < 120) ? 36 : 48,
            color: colorScheme.primary.withValues(alpha: 0.8),
          ),
          const SizedBox(height: 6),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              color: colorScheme.primary.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(6),
            ),
            child: Text(
              muscleGroup.toUpperCase(),
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w700,
                color: colorScheme.primary,
                letterSpacing: 0.5,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNetworkImage(String url, ColorScheme colorScheme) {
    return Image.network(
      url,
      height: height,
      width: width,
      fit: fit,
      loadingBuilder: (context, child, loadingProgress) {
        if (loadingProgress == null) return child;
        return Container(
          height: height,
          width: width,
          color: colorScheme.surfaceContainerHighest.withValues(alpha: 0.25),
          child: const Center(
            child: SizedBox(
              width: 22,
              height: 22,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
          ),
        );
      },
      errorBuilder: (context, error, stackTrace) => _buildPlaceholder(colorScheme),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final trimmed = assetPath.trim();

    if (trimmed.isEmpty) {
      return _buildPlaceholder(colorScheme);
    }

    if (_isRemoteHttpUrl(trimmed)) {
      return _buildNetworkImage(trimmed, colorScheme);
    }

    if (_isBackendRelativeUrl(trimmed)) {
      final baseUrl = _resolveBaseUrl(context);
      return _buildNetworkImage('$baseUrl$trimmed', colorScheme);
    }

    if (_isLocalMachinePath(trimmed)) {
      final filePath = trimmed.startsWith('file://')
          ? Uri.parse(trimmed).toFilePath()
          : trimmed;
      final file = File(filePath);
      if (file.existsSync()) {
        return Image.file(
          file,
          height: height,
          width: width,
          fit: fit,
          errorBuilder: (_, __, ___) => _buildPlaceholder(colorScheme),
        );
      }
      return _buildPlaceholder(colorScheme);
    }

    // Bundled asset inside APK; fall back gracefully to muscle icon card if missing
    return Image.asset(
      trimmed,
      height: height,
      width: width,
      fit: fit,
      errorBuilder: (context, error, stackTrace) => _buildPlaceholder(colorScheme),
    );
  }
}
