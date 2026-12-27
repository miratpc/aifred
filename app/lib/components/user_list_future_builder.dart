import 'package:flutter/material.dart';
import '../api_service.dart';
import '../pages/profile.dart';
import 'user_avatar.dart';
import 'username_bar.dart';

class UserCardList extends StatefulWidget {
  final Future<List<dynamic>> future;

  const UserCardList({super.key, required this.future});

  @override
  State<UserCardList> createState() => _UserCardListState();
}

class _UserCardListState extends State<UserCardList> {
  late Future<List<dynamic>> _usersFuture;
  late List<dynamic> users = [];

  @override
  void initState() {
    super.initState();
    _usersFuture = Future.wait([
      widget.future,
      ApiService.getFollowing(ApiService.currentUserId!),
    ]);
  }

  @override
  void didUpdateWidget(covariant UserCardList oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.future != widget.future) {
      _usersFuture = Future.wait([
        widget.future,
        ApiService.getFollowing(ApiService.currentUserId!),
      ]);
    }
  }

  void _refreshData() {
    _usersFuture = Future.wait([
      widget.future,
      ApiService.getFollowing(ApiService.currentUserId!),
    ]);
  }

  void _followUser(int userId) async {
    final success =
        await ApiService.followUser(ApiService.currentUserId!, userId);
    if (!mounted) return;
    if (success) {
      setState(() {
        _refreshData(); // refetch to refresh follow status
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Followed successfully!")),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Failed to follow user.")),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<dynamic>>(
      future: _usersFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        } else if (snapshot.hasError) {
          return Center(
            child: Text("Error: ${snapshot.error}",
                style: const TextStyle(color: Colors.red)),
          );
        }

        users = snapshot.data![0];
        final myFollows = snapshot.data![1];

        for (var user in users) {
          user["isFollowing"] = user["id"] == ApiService.currentUserId ||
              myFollows.any((f) => f["id"] == user["id"]);
        }

        return ListView.builder(
          itemCount: users.length,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemBuilder: (context, index) {
            final user = users[index];
            return Card(
              // is the user is me, use a different color
              color: user["id"] == ApiService.currentUserId
                  ? Colors.blue[900]
                  : Colors.grey[800],
              // color: Colors.grey[900],
              margin: const EdgeInsets.symmetric(vertical: 4, horizontal: 8),
              child: ListTile(
                leading: UserAvatar(picture: user["profilePicturePath"]),
                title: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      "${user["firstName"]} ${user["lastName"]}",
                      style: const TextStyle(color: Colors.white),
                    ),
                    const SizedBox(height: 4),
                    UsernameRow(user: user),
                  ],
                ),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      user["streak"].toString(),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Icon(
                      Icons.local_fire_department,
                      color: user["activeToday"] == true
                          ? Colors.red
                          : Colors.grey,
                    ),
                    const SizedBox(width: 8),
                    if (!(user["isFollowing"] ?? true))
                      TextButton(
                        onPressed: () => _followUser(user["id"]),
                        child: const Text("Follow"),
                      ),
                  ],
                ),
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => ProfilePage(
                        userId: user["id"],
                        card: user,
                      ),
                    ),
                  );
                },
              ),
            );
          },
        );
      },
    );
  }
}
