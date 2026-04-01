import 'dart:io';

/// Stub ML service — AI verification coming soon.
class MlService {
  static Future<({List<String> labels, bool autoVerified})> analyzePhoto(
    File imageFile, {
    required String taskTitle,
    String? taskCategory,
  }) async {
    return (labels: <String>[], autoVerified: false);
  }
}
