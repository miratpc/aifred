import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../components/photo_analysis.dart';

class StatsPage extends StatelessWidget {
  final int userId;

  const StatsPage({super.key, required this.userId});

  // Upload image bölümü
  Widget _buildUploadImageSection() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Text(
          'Upload a Photo',
          style: TextStyle(color: Colors.white, fontSize: 18),
        ),
        const SizedBox(height: 10),
        Builder(
          // <--- burada context tanımlanır
          builder: (context) => ElevatedButton(
            onPressed: () => uploadAndPredict(context),
            child: const Text("Upload Photo"),
          ),
        ),
      ],
    );
  }

  Future<void> uploadAndPredict(BuildContext context) async {
    final picker = ImagePicker();
    final pickedFile = await picker.pickImage(source: ImageSource.gallery);

    if (pickedFile == null) return;

    if (!context.mounted) return;
    await showPhotoAnalysis(context, userId, pickedFile.path);
  }

  Widget _buildWeight() {
    return _buildStatSection('Weight', 'Weight chart (time/weight) goes here');
  }

  // Kcal Intake Section
  Widget _buildKcalIntake() {
    return _buildStatSection(
        'Kcal Intake', 'Kcal intake data (box chart day/kcal) goes here');
  }

  // Exercise Time Section
  Widget _buildExerciseTime() {
    return _buildStatSection(
        'Exercise Time', 'Exercise data (time/day chart) goes here');
  }

  // Calories Burned Section
  Widget _buildCaloriesBurned() {
    return _buildStatSection('Calories Burned',
        'Calories burned data (box chart day/calories) goes here');
  }

  // Step Count Section
  Widget _buildStepCount() {
    return _buildStatSection(
        'Step Count', 'Step count data (steps/day) goes here');
  }

  // Sleep Time Section
  Widget _buildSleepTime() {
    return _buildStatSection(
        'Sleep Time', 'Sleep duration data (hours/night) goes here');
  }

  // Reusable Stat Section Widget
  Widget _buildStatSection(String title, String description) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
              color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 10),
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: Colors.grey[800],
            borderRadius: BorderRadius.circular(8),
          ),
          child: Text(
            description,
            style: const TextStyle(color: Colors.white),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        title: const Text('My Stats', style: TextStyle(color: Colors.white)),
        backgroundColor: Colors.black,
        leading: const Icon(null),
      ),
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Stats Page',
                style: TextStyle(
                  fontSize: 28,
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 20),

              Center(child: _buildUploadImageSection()),
              const SizedBox(height: 40),

              // Stats Sections
              _buildWeight(),
              const SizedBox(height: 30),
              _buildKcalIntake(),
              const SizedBox(height: 30),
              _buildExerciseTime(),
              const SizedBox(height: 30),
              _buildCaloriesBurned(),
              const SizedBox(height: 30),
              _buildStepCount(),
              const SizedBox(height: 30),
              _buildSleepTime(),
            ],
          ),
        ),
      ),
    );
  }
}
