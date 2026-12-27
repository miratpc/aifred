import 'package:flutter/material.dart';
import '../api_service.dart';
import '../components/user_avatar.dart';
import '../components/user_list_future_builder.dart';

class SocialPage extends StatefulWidget {
  final int userId;
  const SocialPage({super.key, required this.userId});

  @override
  SocialPageState createState() => SocialPageState();
}

class SocialPageState extends State<SocialPage> {
  @override
  void initState() {
    super.initState();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Explore"),
        leading: const Icon(null),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: ListView(
          children: [
            Text("Following", style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 12),
            FutureBuilder(
              future: ApiService.getFollowing(widget.userId),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                } else if (snapshot.hasError) {
                  return const Text("Error loading following");
                }
                final users = snapshot.data!;
                return SizedBox(
                  height: 80,
                  child: ListView.builder(
                    scrollDirection: Axis.horizontal,
                    itemCount: users.length,
                    itemBuilder: (context, index) {
                      final user = users[index];
                      return Padding(
                        padding: const EdgeInsets.only(right: 12),
                        child: Column(
                          children: [
                            UserAvatar(picture: user["profilePicturePath"]),
                            const SizedBox(height: 4),
                            Text(user['username'],
                                style: const TextStyle(fontSize: 12)),
                          ],
                        ),
                      );
                    },
                  ),
                );
              },
            ),
            const SizedBox(height: 4),
            UserCardList(
              future: ApiService.getSuggested(widget.userId),
            ),
            const SizedBox(height: 24),
            Text("Global Feed", style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 8),
            // ...List.generate(5, (index) => FeedCard(index: index)),
          ],
        ),
      ),
    );
  }
}
