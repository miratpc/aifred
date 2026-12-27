import 'package:flutter/material.dart';
import '../components/user_list_future_builder.dart';
import '../api_service.dart';

class LeaderboardPage extends StatefulWidget {
  const LeaderboardPage({super.key});

  @override
  State<LeaderboardPage> createState() => _LeaderboardPageState();
}

class _LeaderboardPageState extends State<LeaderboardPage> {
  late Future<List<dynamic>> leaderboardFuture;

  @override
  void initState() {
    super.initState();
    _refreshLeaderboard();
  }

  void _refreshLeaderboard() {
    setState(() {
      leaderboardFuture = ApiService.fetchLeaderboard();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        title: const Text("Leaderboard"),
        backgroundColor: Colors.black,
        leading: const Icon(null),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _refreshLeaderboard,
          ),
        ],
      ),
      body: UserCardList(future: leaderboardFuture),
    );
  }
}
