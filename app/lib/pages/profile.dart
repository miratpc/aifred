import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';

import '../api_service.dart';
import '../components/user_avatar.dart';
import '../components/username_bar.dart';
import '../components/headers.dart';
import 'edit_profile.dart';
import 'user_list.dart';

class ProfilePage extends StatefulWidget {
  final int userId;

  /// Public details of another user, from a user list. Their full profile and
  /// metrics are private, so the backend only returns those to the owner.
  final Map<String, dynamic>? card;

  const ProfilePage({super.key, required this.userId, this.card});

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  late Future<Map<String, dynamic>> userFuture;
  late Future<List<dynamic>> metricsFuture;
  late Future<Map<String, dynamic>> followersFollowingStatsFuture;

  @override
  void initState() {
    super.initState();
    _refreshData();
  }

  bool? isFollowing;

  bool get isOwnProfile => widget.userId == ApiService.currentUserId;

  void _refreshData() {
    userFuture = isOwnProfile
        ? ApiService.getUser(widget.userId)
        : Future.value(widget.card ?? <String, dynamic>{});
    metricsFuture = isOwnProfile
        ? ApiService.getUserMetrics(widget.userId)
        : Future.value(<dynamic>[]);
    followersFollowingStatsFuture =
        ApiService.getFollowersFollowingStats(widget.userId);

    // Only check if this is not my own profile
    if (!isOwnProfile) {
      ApiService.isFollowing(ApiService.currentUserId!, widget.userId)
          .then((value) => setState(() => isFollowing = value));
    }
  }

  Widget _buildMetricCard(
      String type, List<dynamic> logs, String unit, String emoji) {
    logs.sort((a, b) => DateTime.parse(a['timestamp'])
        .compareTo(DateTime.parse(b['timestamp'])));

    if (logs.isEmpty) return const SizedBox.shrink();

    final List<FlSpot> spots = [];
    final List<String> labels = [];
    for (int i = 0; i < logs.length; i++) {
      final log = logs[i];
      spots.add(FlSpot(i.toDouble(), (log['value'] as num).toDouble()));
      labels.add(log['timestamp'].substring(5, 10)); // e.g., MM-DD
    }

    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Text(
                  "📈",
                  style: TextStyle(fontSize: 24),
                ),
                const SizedBox(width: 8),
                Text(
                  "$type ($unit)",
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ],
            ),
            const SizedBox(height: 12),
            SizedBox(
              height: 200,
              child: LineChart(
                LineChartData(
                  gridData: const FlGridData(show: true),
                  titlesData: FlTitlesData(
                    bottomTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        getTitlesWidget: (value, meta) {
                          final index = value.toInt();
                          if (index >= 0 && index < labels.length) {
                            return Text(labels[index],
                                style: const TextStyle(fontSize: 10));
                          }
                          return const SizedBox.shrink();
                        },
                        interval: 1,
                      ),
                    ),
                    leftTitles: const AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: false,
                        interval: 40,
                        minIncluded: true,
                        maxIncluded: true,
                      ),
                    ),
                    rightTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false),
                    ),
                    topTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false),
                    ),
                  ),
                  borderData: FlBorderData(show: true),
                  lineBarsData: [
                    LineChartBarData(
                      spots: spots,
                      isCurved: true,
                      barWidth: 2,
                      color: Colors.blue,
                      dotData: const FlDotData(show: true),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Profile"),
        leading: Navigator.canPop(context) ? null : const Icon(null),
      ),
      body: FutureBuilder(
        future: Future.wait(
            [userFuture, metricsFuture, followersFollowingStatsFuture]),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          } else if (snapshot.hasError || !snapshot.hasData) {
            return const Center(child: Text("Error loading data"));
          }

          final user = snapshot.data![0] as Map<String, dynamic>;
          final metrics = snapshot.data![1] as List<dynamic>;
          final followersFollowingStats =
              snapshot.data![2] as Map<String, dynamic>;

          return Padding(
            padding: const EdgeInsets.all(16.0),
            child: ListView(
              children: [
                if (isOwnProfile)
                  Align(
                    alignment: Alignment.topRight,
                    child: IconButton(
                      icon: const Icon(Icons.edit),
                      onPressed: () async {
                        await Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => EditProfilePage(
                              userId: widget.userId,
                              user: user,
                            ),
                          ),
                        );
                        setState(() => _refreshData());
                      },
                    ),
                  ),
                if (user['profilePicturePath'] != null)
                  UserAvatar(
                    picture: user['profilePicturePath'],
                    radius: 100,
                  ),
                const SizedBox(height: 16),
                Header1("${user['firstName']} ${user['lastName']}"),
                Row(
                  children: [
                    UsernameRow(user: user),
                    const SizedBox(width: 8),
                    TextButton(
                      onPressed: !isOwnProfile ? null : () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => UserListPage(
                              title: 'Followers',
                              future: ApiService.getFollowers(widget.userId),
                            ),
                          ),
                        );
                      },
                      child: Text(
                        "${followersFollowingStats["followers"] ?? 0} followers",
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                    ),
                    const SizedBox(width: 8),
                    TextButton(
                      onPressed: !isOwnProfile ? null : () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => UserListPage(
                              title: 'Following',
                              future: ApiService.getFollowing(widget.userId),
                            ),
                          ),
                        );
                      },
                      child: Text(
                        "${followersFollowingStats["following"] ?? 0} following",
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                    ),
                    const SizedBox(width: 8),
                    if (!isOwnProfile && isFollowing != null)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 8.0),
                        child: ElevatedButton(
                          onPressed: () async {
                            final success = isFollowing!
                                ? await ApiService.unfollowUser(
                                    ApiService.currentUserId!, widget.userId)
                                : await ApiService.followUser(
                                    ApiService.currentUserId!, widget.userId);
                            if (!context.mounted) return;

                            if (success) {
                              setState(() {
                                isFollowing = !isFollowing!;
                                _refreshData(); // Optional: update follower count
                              });
                            } else {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(isFollowing!
                                      ? "Failed to unfollow"
                                      : "Failed to follow"),
                                ),
                              );
                            }
                          },
                          child: Text(isFollowing! ? "Unfollow" : "Follow"),
                        ),
                      ),
                  ],
                ),
                if (user['bio'] != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 8.0),
                    child: Text(user['bio']),
                  ),
                const Divider(height: 32),
                if (isOwnProfile) const Header2("Metrics"),
                const SizedBox(height: 16),
                ...metrics.map((m) => _buildMetricCard(
                      m['metric_type'],
                      m['logs'],
                      m['unit'],
                      m['emoji'] ?? '📈',
                    )),
              ],
            ),
          );
        },
      ),
    );
  }
}
