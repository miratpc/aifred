import 'package:flutter/material.dart';

class MetricCard extends StatelessWidget {
  final String title;
  final String value;

  const MetricCard({super.key, required this.title, required this.value});

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 2,
      margin: const EdgeInsets.symmetric(horizontal: 4.0),
      child: Padding(
        padding: const EdgeInsets.all(12.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(title,
                style:
                    const TextStyle(fontSize: 16, fontWeight: FontWeight.w500)),
            Text(value,
                style:
                    const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
          ],
        ),
      ),
    );
  }
}

class MetricSummaryRow extends StatelessWidget {
  final String weight, muscle, bmi;
  final int streak;
  const MetricSummaryRow(
      {super.key,
      required this.weight,
      required this.muscle,
      required this.bmi,
      required this.streak});

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          MetricCard(title: 'Weight', value: '$weight kg'),
          MetricCard(title: 'Muscle', value: '$muscle kg'),
          MetricCard(title: 'bmi', value: '$bmi kg/m²'),
          MetricCard(title: 'Streak', value: '$streak days'),
        ],
      ),
    );
  }
}
