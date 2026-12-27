import 'package:flutter/material.dart';
import '../api_service.dart';
import 'package:image_picker/image_picker.dart';
import '../components/headers.dart';
import '../components/metric_summary.dart';
import '../components/photo_analysis.dart';

class HomePage extends StatefulWidget {
  final int userId;
  const HomePage({super.key, required this.userId});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  String weight = "0";
  String muscle = "0";
  String bmi = "0";
  int streak = 0;
  bool loading = true;
  late Future<Map<String, String>> suggestionsFuture;

  @override
  void initState() {
    super.initState();
    fetchMetrics();
  }

  Future<void> fetchMetrics() async {
    final metrics = await ApiService.getUserStats(widget.userId);

    setState(() {
      weight = metrics['weight'] ?? "0";
      muscle = metrics['muscleMass'] ?? "0";
      bmi = metrics['bmi'] ?? "0";
      streak = metrics['streak'] ?? 0;
      loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Home"), leading: const Icon(null)),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : Padding(
              padding: const EdgeInsets.all(12.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  MetricSummaryRow(
                    weight: weight,
                    muscle: muscle,
                    bmi: bmi,
                    streak: streak,
                  ),
                  const SizedBox(height: 16),
                  FutureBuilder<Map<String, String>>(
                    future: ApiService.getUserSuggestions(widget.userId),
                    builder: (context, snapshot) {
                      if (snapshot.connectionState == ConnectionState.waiting) {
                        return const Center(child: CircularProgressIndicator());
                      } else if (snapshot.hasError || !snapshot.hasData) {
                        return const Text("Could not load suggestions.");
                      }

                      final s = snapshot.data!;
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Header1("Workout Suggestions"),
                          const SizedBox(height: 8),
                          Text(
                            "1. ${s['workout1']}\n"
                            "2. ${s['workout2']}\n"
                            "3. ${s['workout3']}\n"
                            "4. ${s['workout4']}",
                            style: const TextStyle(fontSize: 12),
                          ),
                          const SizedBox(height: 16),
                          const Header1("Nutrition Suggestions"),
                          const SizedBox(height: 8),
                          Text(
                            "1. ${s['nutrition1']}\n"
                            "2. ${s['nutrition2']}\n"
                            "3. ${s['nutrition3']}\n"
                            "4. ${s['nutrition4']}",
                            style: const TextStyle(fontSize: 12),
                          ),
                        ],
                      );
                    },
                  ),
                ],
              ),
            ),
      floatingActionButton: Column(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          FloatingActionButton(
            heroTag: 'uploadBtn',
            onPressed: () {
              showDialog(
                context: context,
                builder: (context) {
                  return AlertDialog(
                    title: const Text("Upload Image"),
                    content: const Text("Choose an image to upload."),
                    actions: [
                      TextButton(
                        onPressed: () async {
                          final picker = ImagePicker();
                          final pickedFile = await picker.pickImage(
                            source: ImageSource.gallery,
                          );
                          if (pickedFile != null && context.mounted) {
                            await showPhotoAnalysis(
                              context,
                              widget.userId,
                              pickedFile.path,
                            );
                          }
                          if (!context.mounted) return;
                          Navigator.of(context).pop();
                        },
                        child: const Text("Select from Gallery"),
                      ),
                      TextButton(
                        onPressed: () {
                          Navigator.of(context).pop();
                        },
                        child: const Text("Cancel"),
                      ),
                    ],
                  );
                },
              );
            },
            tooltip: 'Upload Image',
            child: const Icon(Icons.image),
          ),
          const SizedBox(height: 12),
          FloatingActionButton(
            heroTag: 'addMetricBtn',
            tooltip: 'Add Metric',
            onPressed: () {
              showDialog(
                context: context,
                builder: (context) {
                  String selectedMetric = "weight";
                  String enteredValue = "0";
                  return AlertDialog(
                    title: const Text("Add Metric"),
                    content: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        DropdownButtonFormField<String>(
                          value: selectedMetric,
                          items: const [
                            DropdownMenuItem(
                                value: "weight", child: Text("Weight (kg)")),
                            DropdownMenuItem(
                                value: "bicepCircumference",
                                child: Text("Bicep (cm)")),
                            DropdownMenuItem(
                                value: "waistCircumference",
                                child: Text("Waist (cm)")),
                            DropdownMenuItem(
                                value: "hipCircumference",
                                child: Text("Hip (cm)")),
                            DropdownMenuItem(
                                value: "thighCircumference",
                                child: Text("Thigh (cm)")),
                            DropdownMenuItem(
                                value: "bodyWaterPercentage",
                                child: Text("Body Water (%)")),
                            DropdownMenuItem(
                                value: "muscleMass",
                                child: Text("Muscle Mass (kg)")),
                            DropdownMenuItem(
                                value: "boneMass",
                                child: Text("Bone Mass (kg)")),
                            DropdownMenuItem(
                                value: "visceralFat",
                                child: Text("Visceral Fat (kg)")),
                            DropdownMenuItem(
                                value: "burnedCalories",
                                child: Text("Burned Calories (kcal)")),
                            DropdownMenuItem(
                                value: "bodyFatPercentage",
                                child: Text("Body Fat (%)")),
                            DropdownMenuItem(
                                value: "vision_health",
                                child: Text("Vision Health (%)")),
                            DropdownMenuItem(
                                value: "vision_fat",
                                child: Text("Vision Fat (%)")),
                            DropdownMenuItem(
                                value: "vision_muscle",
                                child: Text("Vision Muscle (%)")),
                          ],
                          onChanged: (value) {
                            selectedMetric = value!;
                          },
                          decoration:
                              const InputDecoration(labelText: "Metric Type"),
                        ),
                        TextField(
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(labelText: "Value"),
                          onChanged: (value) {
                            enteredValue = value;
                          },
                        ),
                      ],
                    ),
                    actions: [
                      TextButton(
                        onPressed: () async {
                          await ApiService.createUserMetricLogByType(
                            widget.userId,
                            selectedMetric,
                            enteredValue,
                          );
                          fetchMetrics();
                          if (!context.mounted) return;
                          Navigator.of(context).pop();
                        },
                        child: const Text("Add"),
                      ),
                    ],
                  );
                },
              );
            },
            child: const Icon(Icons.add),
          ),
          const SizedBox(height: 12),
        ],
      ),
    );
  }
}
