enum ExerciseType { pushup, squat, situp, jumpingJack, plank, unknown }

class ExerciseInfo {
  final ExerciseType type;
  final String name;
  final String instruction;
  final int targetReps;

  const ExerciseInfo({
    required this.type,
    required this.name,
    required this.instruction,
    required this.targetReps,
  });
}

class PoseService {
  static const _keywords = <String, ExerciseType>{
    'push-up': ExerciseType.pushup,
    'push up': ExerciseType.pushup,
    'pushup': ExerciseType.pushup,
    'press up': ExerciseType.pushup,
    'squat': ExerciseType.squat,
    'sit-up': ExerciseType.situp,
    'sit up': ExerciseType.situp,
    'situp': ExerciseType.situp,
    'crunch': ExerciseType.situp,
    'ab': ExerciseType.situp,
    'jumping jack': ExerciseType.jumpingJack,
    'jumping jacks': ExerciseType.jumpingJack,
    'plank': ExerciseType.plank,
  };

  static ExerciseInfo resolveExercise(String taskTitle, String? taskCategory) {
    final lower = taskTitle.toLowerCase();
    final repCount = _parseRepCount(taskTitle);
    for (final entry in _keywords.entries) {
      if (lower.contains(entry.key)) {
        return _infoFor(entry.value, repCount);
      }
    }
    return _infoFor(ExerciseType.pushup, repCount);
  }

  static int? _parseRepCount(String title) {
    final match = RegExp(r'\b(\d+)\b').firstMatch(title);
    if (match == null) return null;
    final n = int.tryParse(match.group(1)!);
    if (n == null || n <= 0 || n > 500) return null;
    return n;
  }

  static ExerciseInfo _infoFor(ExerciseType t, int? reps) => switch (t) {
        ExerciseType.pushup => ExerciseInfo(
            type: ExerciseType.pushup,
            name: 'Push-ups',
            instruction: 'Face the camera from the side in push-up position',
            targetReps: reps ?? 10,
          ),
        ExerciseType.squat => ExerciseInfo(
            type: ExerciseType.squat,
            name: 'Squats',
            instruction: 'Stand sideways to the camera',
            targetReps: reps ?? 15,
          ),
        ExerciseType.situp => ExerciseInfo(
            type: ExerciseType.situp,
            name: 'Sit-ups',
            instruction: 'Lie sideways to the camera, feet anchored',
            targetReps: reps ?? 15,
          ),
        ExerciseType.jumpingJack => ExerciseInfo(
            type: ExerciseType.jumpingJack,
            name: 'Jumping Jacks',
            instruction: 'Stand facing the camera, arms at your sides',
            targetReps: reps ?? 20,
          ),
        ExerciseType.plank => ExerciseInfo(
            type: ExerciseType.plank,
            name: 'Plank',
            instruction: 'Hold plank position facing camera from the side',
            targetReps: 0,
          ),
        ExerciseType.unknown => ExerciseInfo(
            type: ExerciseType.unknown,
            name: 'Exercise',
            instruction: 'Get in position and start moving',
            targetReps: reps ?? 10,
          ),
      };
}
