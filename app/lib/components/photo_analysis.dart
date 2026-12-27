import 'package:flutter/material.dart';
import '../api_service.dart';

/// Sends a photo to the backend and shows the scores, or why it failed.
Future<void> showPhotoAnalysis(
    BuildContext context, int userId, String imagePath) async {
  String title = "Prediction Result";
  String message;
  try {
    final scores = await ApiService.predictImage(userId, imagePath);
    message = scores.entries.map((e) => "${e.key}: ${e.value}").join("\n");
  } catch (e) {
    title = "Prediction failed";
    message = e.toString().replaceFirst("Exception: ", "");
  }
  if (!context.mounted) return;

  await showDialog<void>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(title),
      content: Text(message),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text("OK"),
        ),
      ],
    ),
  );
}
