import 'package:flutter/material.dart';
import '../api_service.dart';

/// A profile picture. The backend only serves pictures to logged-in users.
class UserAvatar extends StatelessWidget {
  final String? picture;
  final double radius;

  const UserAvatar({super.key, required this.picture, this.radius = 20});

  @override
  Widget build(BuildContext context) {
    if (picture == null) {
      return CircleAvatar(
        radius: radius,
        child: Icon(Icons.person, size: radius),
      );
    }
    return CircleAvatar(
      radius: radius,
      backgroundImage: NetworkImage(
        '${ApiService.baseUrl}/profile_pictures/$picture',
        headers: ApiService.authHeaders,
      ),
    );
  }
}
