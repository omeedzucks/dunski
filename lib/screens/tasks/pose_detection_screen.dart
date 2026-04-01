import 'package:flutter/material.dart';
import '../../models/task_model.dart';

const Color kPrimary = Color(0xFFF5956A);

/// Placeholder — live pose detection coming soon.
class PoseDetectionScreen extends StatelessWidget {
  final TaskModel task;
  const PoseDetectionScreen({super.key, required this.task});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        leading: IconButton(
          icon: const Icon(Icons.close, color: Colors.white),
          onPressed: () => Navigator.of(context).pop(false),
        ),
      ),
      body: const Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.fitness_center_rounded, color: kPrimary, size: 64),
            SizedBox(height: 16),
            Text(
              'Live Rep Counting\nComing Soon',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Colors.white,
                fontSize: 22,
                fontWeight: FontWeight.bold,
              ),
            ),
            SizedBox(height: 8),
            Text(
              'Take a regular photo for now.',
              style: TextStyle(color: Colors.grey, fontSize: 14),
            ),
          ],
        ),
      ),
    );
  }
}
