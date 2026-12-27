import 'package:flutter/material.dart';

class UsernameRow extends StatelessWidget {
  final dynamic user;

  const UsernameRow({super.key, required this.user});

  @override
  Widget build(BuildContext context) {
    if (user["role"] != "user") {
      return Row(
        children: [
          Text(
            user["username"],
            style: const TextStyle(color: Colors.grey, fontSize: 14),
          ),
          const SizedBox(width: 6),
          const Text(
            "•",
            style: TextStyle(color: Colors.grey, fontSize: 14),
          ),
          const SizedBox(width: 6),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
            decoration: BoxDecoration(
              border: Border.all(color: Colors.blueAccent, width: 1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              user["role"].toString().toUpperCase(),
              style: const TextStyle(
                color: Colors.blueAccent,
                fontSize: 12,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      );
    } else {
      return Text(
        user["username"],
        style: const TextStyle(color: Colors.grey, fontSize: 14),
      );
    }
  }
}
