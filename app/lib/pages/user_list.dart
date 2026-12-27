import 'package:flutter/material.dart';
import '../components/user_list_future_builder.dart';

class UserListPage extends StatelessWidget {
  final String title;
  final Future<List<dynamic>> future;

  const UserListPage({
    super.key,
    required this.title,
    required this.future,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        title: Text(title),
        backgroundColor: Colors.black,
      ),
      body: UserCardList(future: future),
    );
  }
}
